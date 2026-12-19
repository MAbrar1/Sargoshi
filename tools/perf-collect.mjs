#!/usr/bin/env node
// @summary Collects real performance metrics from one connected Android phone over adb and checks them with the perf gate.
// SG:PRF-01
// Usage:
//   node tools/perf-collect.mjs --device t1 --apk build/app/outputs/flutter-apk/app-arm64-v8a-release.apk \
//     [--serial <adb-serial>] [--baseline perf/baselines/t1.json] [--out perf/traces/t1.json] \
//     [--battery-seconds 7200] [--frame-swipes 4] [--update-baseline]
// The phone must be connected with USB debugging on and the arm64 release split APK built from apps/mobile.
// Frame p95 comes from a real scroll workload after a gfxinfo reset, not from launch frames. The run fails if the
// screen renders fewer than MIN_FRAME_COUNT frames, so a non-scrollable shell cannot produce a false pass.
// Battery level is reported in whole percent (1% granularity); the idle run needs at least 7200 s so the rate has 0.5%/h resolution.
import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { ROOT } from './lib.mjs';
import { loadBudgets, evaluateSummary } from './perf-gate.mjs';

export const APP_ID = 'app.sargoshi';
export const DEFAULT_ACTIVITY = `${APP_ID}/.MainActivity`;
export const DEFAULT_APK = path.join('build', 'app', 'outputs', 'flutter-apk', 'app-arm64-v8a-release.apk');
export const MIN_IDLE_BATTERY_SECONDS = 7200;
export const DEFAULT_IDLE_BATTERY_SECONDS = 7200;
export const DEFAULT_FRAME_SWIPES = 4;
export const MIN_FRAME_COUNT = 30;

const fail = (message) => { throw new Error(message); };

export function parseAdbDevices(output) {
  return output
    .split('\n')
    .map((line) => line.trim())
    .filter((line) => line && !line.startsWith('List of devices') && !line.startsWith('*'))
    .map((line) => line.split(/\s+/))
    .filter((parts) => parts[1] === 'device')
    .map((parts) => parts[0]);
}

export function parseColdStartTotalTime(output) {
  const m = output.match(/TotalTime:\s*(\d+)/);
  if (!m) fail(`adb am start output has no TotalTime: ${output.trim().slice(0, 180)}`);
  return Number(m[1]);
}

export function parseMemTotalPssKb(output) {
  const modern = output.match(/TOTAL PSS:\s*(\d+)/);
  if (modern) return Number(modern[1]);
  const legacy = output.match(/^\s*TOTAL\s+(\d+)/m);
  if (legacy) return Number(legacy[1]);
  fail('dumpsys meminfo output has no TOTAL PSS (or TOTAL) line');
}

export function parseBatteryState(output) {
  const m = output.match(/^\s*level:\s*(\d+)/m);
  if (!m) fail('dumpsys battery output has no level');
  const level = Number(m[1]);
  if (level < 0 || level > 100) fail(`dumpsys battery level ${level} is outside 0..100`);
  const powered = /^\s*(?:AC|USB|Wireless|Dock) powered:\s*true\s*$/im.test(output);
  const counter = output.match(/^\s*Charge counter:\s*(\d+)/m);
  return { level, powered, chargeCounterUah: counter ? Number(counter[1]) : null };
}

export function parseBatteryLevel(output) {
  return parseBatteryState(output).level;
}

export function parseGfxInfo(output, { minFrames = 1 } = {}) {
  const frames = output.match(/Total frames rendered:\s*(\d+)/);
  if (!frames) fail('dumpsys gfxinfo output has no "Total frames rendered" line');
  const count = Number(frames[1]);
  if (count === 0) fail('dumpsys gfxinfo reports zero rendered frames; open the app and run the trace again');
  if (count < minFrames) {
    fail(`dumpsys gfxinfo reports ${count} rendered frames after the scroll workload; need at least ${minFrames}. The current screen must have scrollable content for a valid frame p95 measurement.`);
  }
  const p95 = output.match(/95th percentile:\s*(\d+(?:\.\d+)?)\s*ms/i);
  if (!p95) fail('dumpsys gfxinfo output has no 95th percentile frame time; Android 10+ is required');
  return { frames: count, p95Ms: Number(p95[1]) };
}

export function parseGfxInfo95th(output, options) {
  return parseGfxInfo(output, options).p95Ms;
}

export function parseScreenSize(output) {
  const m = output.match(/Physical size:\s*(\d+)x(\d+)/);
  if (!m) fail(`adb wm size output has no "Physical size: WxH" line: ${output.trim().slice(0, 120)}`);
  const width = Number(m[1]);
  const height = Number(m[2]);
  if (width <= 0 || height <= 0) fail(`adb wm size returned an invalid size ${width}x${height}`);
  return { width, height };
}

export function median(values) {
  if (!values.length) fail('median needs at least one value');
  const sorted = [...values].sort((a, b) => a - b);
  const mid = Math.floor(sorted.length / 2);
  return sorted.length % 2 ? sorted[mid] : (sorted[mid - 1] + sorted[mid]) / 2;
}

export function round2(value) {
  return Math.round(value * 100) / 100;
}

export function apkSizeMb(apkPath) {
  if (!/arm64-v8a/.test(path.basename(apkPath)) || !/release/.test(path.basename(apkPath))) {
    fail('--apk must be the arm64 release split APK (build/app/outputs/flutter-apk/app-arm64-v8a-release.apk)');
  }
  const stat = fs.statSync(path.resolve(apkPath));
  if (!stat.isFile() || stat.size <= 0) fail(`APK is missing or empty: ${apkPath}`);
  return round2(stat.size / (1024 * 1024));
}

function runAdb(adb, serial, args, { timeout = 120000 } = {}) {
  const full = [...(serial ? ['-s', serial] : []), ...args];
  return execFileSync(adb, full, { encoding: 'utf8', timeout, maxBuffer: 16 << 20 });
}

function sleep(seconds) {
  Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, Math.round(seconds * 1000));
}

export function readBaselineMetrics(file, device) {
  if (!fs.existsSync(file)) return null;
  let stored;
  try {
    stored = JSON.parse(fs.readFileSync(file, 'utf8'));
  } catch (err) {
    fail(`baseline ${file} is not valid JSON: ${err.message}`);
  }
  if (!stored || typeof stored !== 'object' || Array.isArray(stored)) fail(`baseline ${file} must be a JSON object`);
  if (stored.device !== device) fail(`baseline ${file} is for device ${stored.device}, not ${device}`);
  if (!stored.metrics || typeof stored.metrics !== 'object' || Array.isArray(stored.metrics)) {
    fail(`baseline ${file} has no metrics object`);
  }
  return stored.metrics;
}

function writeFileAtomic(file, text) {
  fs.mkdirSync(path.dirname(file), { recursive: true });
  const temp = `${file}.tmp-${process.pid}`;
  try {
    fs.writeFileSync(temp, text);
    fs.renameSync(temp, file);
  } finally {
    if (fs.existsSync(temp)) fs.rmSync(temp, { force: true });
  }
}

export function applyBaseline({ baselineFile, device, summary, problems = [], updateBaseline = false }) {
  const resolved = path.resolve(baselineFile);
  const exists = fs.existsSync(resolved);
  if (problems.length) return { stored: false, reason: 'failed-gate', baselineFile: resolved };
  if (exists) {
    readBaselineMetrics(resolved, device);
    if (!updateBaseline) return { stored: false, reason: 'baseline-exists', baselineFile: resolved };
  }
  writeFileAtomic(resolved, JSON.stringify({ device, metrics: summary.metrics }, null, 2) + '\n');
  return { stored: true, reason: exists ? 'updated' : 'created', baselineFile: resolved };
}

export const FLAGS_WITH_VALUE = new Set(['device', 'apk', 'baseline', 'out', 'battery-seconds', 'frame-swipes', 'serial', 'adb']);
export const BOOLEAN_FLAGS = new Set(['update-baseline']);

export function parseArgs(argv) {
  const opts = { updateBaseline: false };
  for (let i = 0; i < argv.length; i++) {
    const raw = argv[i];
    if (!raw.startsWith('--')) fail(`unexpected argument ${raw}`);
    const name = raw.slice(2);
    if (BOOLEAN_FLAGS.has(name)) {
      opts.updateBaseline = true;
      continue;
    }
    if (!FLAGS_WITH_VALUE.has(name)) fail(`unknown option --${name}`);
    const value = argv[i + 1];
    if (value === undefined || value === '' || value.startsWith('--')) fail(`--${name} needs a value`);
    opts[name.replace(/-([a-z])/g, (_, ch) => ch.toUpperCase())] = value;
    i++;
  }
  return opts;
}

export function collectFromDevice({
  adb = 'adb',
  serial,
  device,
  apk,
  baselineFile = path.join(ROOT, 'perf', 'baselines', `${device}.json`),
  batterySeconds = DEFAULT_IDLE_BATTERY_SECONDS,
  sampleCount = 3,
  frameSwipes = DEFAULT_FRAME_SWIPES,
  run = runAdb,
  wait = sleep,
}) {
  if (!Number.isFinite(batterySeconds) || batterySeconds < MIN_IDLE_BATTERY_SECONDS) {
    fail(`--battery-seconds must be at least ${MIN_IDLE_BATTERY_SECONDS}: battery level has 1% granularity, so shorter runs cannot prove an under 1%/h budget`);
  }
  if (!Number.isInteger(sampleCount) || sampleCount < 1) fail('sampleCount must be a positive integer');
  if (!Number.isInteger(frameSwipes) || frameSwipes < 1) fail('frameSwipes must be a positive integer');
  if (!fs.existsSync(path.resolve(apk))) {
    fail(`APK not found: ${apk}. Build it with: cd apps/mobile && flutter build apk --release --split-per-abi --target-platform android-arm64`);
  }
  // Validate the APK name and size before installing or spending time on the phone.
  const installSizeMb = apkSizeMb(apk);
  const resolvedBaseline = path.resolve(baselineFile);
  const previous = readBaselineMetrics(resolvedBaseline, device);

  const devices = parseAdbDevices(run(adb, null, ['devices']));
  if (!devices.length) fail('no Android device in "device" state; connect a phone with USB debugging on and check adb devices');
  let chosenSerial = serial;
  if (!chosenSerial) {
    if (devices.length > 1) fail(`more than one device connected (${devices.join(', ')}); pass --serial <serial>`);
    chosenSerial = devices[0];
  } else if (!devices.includes(chosenSerial)) {
    fail(`device ${chosenSerial} is not connected in "device" state (found: ${devices.join(', ') || 'none'})`);
  }

  const call = (args) => run(adb, chosenSerial, args);

  // Install the exact arm64 release APK that the installSizeMb metric measures.
  call(['install', '-r', '-d', path.resolve(apk)]);

  // Cold start: three force-stopped launches, median TotalTime.
  const coldStarts = [];
  for (let i = 0; i < sampleCount; i++) {
    call(['shell', 'am', 'force-stop', APP_ID]);
    const out = call(['shell', 'am', 'start', '-W', '-S', '-n', DEFAULT_ACTIVITY]);
    coldStarts.push(parseColdStartTotalTime(out));
  }
  const coldStartMs = round2(median(coldStarts));

  // Frame p95: reset after launch, drive real scroll gestures, then read the frame stats for that workload.
  call(['shell', 'dumpsys', 'gfxinfo', APP_ID, 'reset']);
  const screen = parseScreenSize(call(['shell', 'wm', 'size']));
  const x = Math.round(screen.width / 2);
  const yStart = Math.round(screen.height * 0.75);
  const yEnd = Math.round(screen.height * 0.25);
  for (let i = 0; i < frameSwipes; i++) {
    call(['shell', 'input', 'swipe', String(x), String(yStart), String(x), String(yEnd), '250']);
    wait(0.25);
  }
  const frameStats = parseGfxInfo(call(['shell', 'dumpsys', 'gfxinfo', APP_ID]), { minFrames: MIN_FRAME_COUNT });
  const frameP95Ms = frameStats.p95Ms;

  // Memory of the running app after the scroll workload (PSS in kB -> MB).
  const memoryMb = round2(parseMemTotalPssKb(call(['shell', 'dumpsys', 'meminfo', APP_ID])) / 1024);

  // Idle battery in the background over the requested window.
  call(['shell', 'input', 'keyevent', 'KEYCODE_HOME']);
  const startBattery = parseBatteryState(call(['shell', 'dumpsys', 'battery']));
  if (startBattery.powered) fail('phone is charging; unplug it for the idle battery run');
  wait(batterySeconds);
  const endBattery = parseBatteryState(call(['shell', 'dumpsys', 'battery']));
  if (endBattery.powered) fail('phone was charging during the idle battery run; keep it unplugged and run again');
  if (endBattery.level > startBattery.level) fail('battery level increased during the idle run; keep the phone unplugged and run again');
  const idleBatteryPctPerHour = round2(((startBattery.level - endBattery.level) * 3600) / batterySeconds);

  const metrics = { coldStartMs, frameP95Ms, memoryMb, installSizeMb, idleBatteryPctPerHour };
  const summary = { device, metrics, ...(previous ? { previous } : {}) };
  return { summary, baselineFile: resolvedBaseline, serial: chosenSerial, coldStarts, frameCount: frameStats.frames };
}

export function main(argv = process.argv.slice(2)) {
  const opts = parseArgs(argv);
  const device = opts.device;
  if (!device) fail('usage: node tools/perf-collect.mjs --device t1|t2|t3 --apk <arm64 release split apk> [--serial id] [--battery-seconds 7200] [--frame-swipes 4] [--update-baseline]');
  const budgets = loadBudgets();
  if (!budgets.devices.includes(device)) fail(`unknown device "${device}" (expected one of ${budgets.devices.join(', ')})`);
  const apk = path.resolve(ROOT, 'apps', 'mobile', opts.apk ?? DEFAULT_APK);
  const baselineFile = opts.baseline ?? path.join(ROOT, 'perf', 'baselines', `${device}.json`);
  const outFile = path.resolve(ROOT, opts.out ?? path.join('perf', 'traces', `${device}.json`));
  const batterySeconds = Number(opts.batterySeconds ?? DEFAULT_IDLE_BATTERY_SECONDS);
  const frameSwipes = Number(opts.frameSwipes ?? DEFAULT_FRAME_SWIPES);
  const serial = opts.serial ?? process.env.ANDROID_SERIAL ?? undefined;
  const result = collectFromDevice({
    adb: opts.adb ?? process.env.ADB ?? 'adb',
    serial,
    device,
    apk,
    baselineFile,
    batterySeconds,
    frameSwipes,
  });
  fs.mkdirSync(path.dirname(outFile), { recursive: true });
  fs.writeFileSync(outFile, JSON.stringify(result.summary, null, 2) + '\n');
  const problems = evaluateSummary(result.summary, budgets);
  console.log(`perf-collect: device ${result.serial}, cold starts ${result.coldStarts.join(', ')} ms, frame p95 ${result.summary.metrics.frameP95Ms} ms over ${result.frameCount} frames`);
  console.log(`perf-collect: wrote ${path.relative(ROOT, outFile)}`);
  if (problems.length) {
    console.error(`perf-collect: FAIL for ${device}`);
    for (const problem of problems) console.error(`  - ${problem}`);
    process.exitCode = 1;
    return;
  }
  const outcome = applyBaseline({
    baselineFile: result.baselineFile,
    device,
    summary: result.summary,
    problems,
    updateBaseline: opts.updateBaseline,
  });
  if (outcome.stored) {
    console.log(`perf-collect: ${outcome.reason === 'updated' ? 'updated' : 'stored'} baseline ${path.relative(ROOT, outcome.baselineFile)}`);
  } else {
    console.log(`perf-collect: baseline ${path.relative(ROOT, outcome.baselineFile)} kept (pass --update-baseline to replace it)`);
  }
  console.log(`perf-collect: PASS for ${device}`);
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try {
    main();
  } catch (err) {
    console.error(`perf-collect: ERROR ${err.message}`);
    process.exit(1);
  }
}
