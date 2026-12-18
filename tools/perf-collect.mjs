#!/usr/bin/env node
// @summary Collects real performance metrics from one connected Android phone over adb and checks them with the perf gate.
// SG:PRF-01
// Usage:
//   node tools/perf-collect.mjs --device t1 --apk build/app/outputs/flutter-apk/app-arm64-v8a-release.apk \
//     [--serial <adb-serial>] [--baseline perf/baselines/t1.json] [--out perf/traces/t1.json] \
//     [--battery-seconds 3600] [--update-baseline]
// The phone must be connected with USB debugging on and the arm64 release split APK built from apps/mobile.
import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { ROOT } from './lib.mjs';
import { loadBudgets, evaluateSummary } from './perf-gate.mjs';

export const APP_ID = 'app.sargoshi';
export const DEFAULT_ACTIVITY = `${APP_ID}/.MainActivity`;
export const DEFAULT_APK = path.join('build', 'app', 'outputs', 'flutter-apk', 'app-arm64-v8a-release.apk');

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

export function parseBatteryLevel(output) {
  const m = output.match(/^\s*level:\s*(\d+)/m);
  if (!m) fail('dumpsys battery output has no level');
  return Number(m[1]);
}

export function parseGfxInfo95th(output) {
  const frames = output.match(/Total frames rendered:\s*(\d+)/);
  if (!frames) fail('dumpsys gfxinfo output has no "Total frames rendered" line');
  if (Number(frames[1]) === 0) fail('dumpsys gfxinfo reports zero rendered frames; open the app and run the trace again');
  const p95 = output.match(/95th percentile:\s*(\d+(?:\.\d+)?)\s*ms/i);
  if (!p95) fail('dumpsys gfxinfo output has no 95th percentile frame time; Android 10+ is required');
  return Number(p95[1]);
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

export function collectFromDevice({
  adb = 'adb',
  serial,
  device,
  apk,
  baselineFile = path.join(ROOT, 'perf', 'baselines', `${device}.json`),
  batterySeconds = 3600,
  sampleCount = 3,
}) {
  if (!Number.isFinite(batterySeconds) || batterySeconds <= 0) fail('--battery-seconds must be a positive number');
  if (!Number.isInteger(sampleCount) || sampleCount < 1) fail('sampleCount must be a positive integer');
  if (!fs.existsSync(path.resolve(apk))) fail(`APK not found: ${apk}. Build it with: cd apps/mobile && flutter build apk --release --split-per-abi --target-platform android-arm64`);

  const devices = parseAdbDevices(runAdb(adb, null, ['devices']));
  if (!devices.length) fail('no Android device in "device" state; connect a phone with USB debugging on and check adb devices');
  let chosenSerial = serial;
  if (!chosenSerial) {
    if (devices.length > 1) fail(`more than one device connected (${devices.join(', ')}); pass --serial <serial>`);
    chosenSerial = devices[0];
  } else if (!devices.includes(chosenSerial)) {
    fail(`device ${chosenSerial} is not connected in "device" state (found: ${devices.join(', ') || 'none'})`);
  }

  const call = (args) => runAdb(adb, chosenSerial, args);

  // Install the exact arm64 release APK that the installSizeMb metric measures.
  call(['install', '-r', '-d', path.resolve(apk)]);

  // Cold start: three force-stopped launches, median TotalTime.
  call(['shell', 'dumpsys', 'gfxinfo', APP_ID, 'reset']);
  const coldStarts = [];
  for (let i = 0; i < sampleCount; i++) {
    call(['shell', 'am', 'force-stop', APP_ID]);
    const out = call(['shell', 'am', 'start', '-W', '-S', '-n', DEFAULT_ACTIVITY]);
    coldStarts.push(parseColdStartTotalTime(out));
  }
  const coldStartMs = round2(median(coldStarts));
  sleep(1);
  const gfx = call(['shell', 'dumpsys', 'gfxinfo', APP_ID]);
  const frameP95Ms = parseGfxInfo95th(gfx);

  // Memory of the running app (PSS in kB -> MB).
  const mem = call(['shell', 'dumpsys', 'meminfo', APP_ID]);
  const memoryMb = round2(parseMemTotalPssKb(mem) / 1024);

  // Install size of the arm64 release split APK.
  const installSizeMb = apkSizeMb(apk);

  // Idle battery in the background over the requested window.
  call(['shell', 'input', 'keyevent', 'KEYCODE_HOME']);
  const batteryStartOutput = call(['shell', 'dumpsys', 'battery']);
  const startLevel = parseBatteryLevel(batteryStartOutput);
  sleep(batterySeconds);
  const endLevel = parseBatteryLevel(call(['shell', 'dumpsys', 'battery']));
  if (endLevel > startLevel) fail('battery level increased during the idle run; keep the phone unplugged and run again');
  const idleBatteryPctPerHour = round2(((startLevel - endLevel) * 3600) / batterySeconds);

  const metrics = { coldStartMs, frameP95Ms, memoryMb, installSizeMb, idleBatteryPctPerHour };
  let previous;
  const resolvedBaseline = path.resolve(baselineFile);
  if (fs.existsSync(resolvedBaseline)) {
    const stored = JSON.parse(fs.readFileSync(resolvedBaseline, 'utf8'));
    if (stored.device !== device) fail(`baseline ${baselineFile} is for device ${stored.device}, not ${device}`);
    if (stored.metrics && typeof stored.metrics === 'object') previous = stored.metrics;
  }
  const summary = { device, metrics, ...(previous ? { previous } : {}) };
  return { summary, baselineFile: resolvedBaseline, serial: chosenSerial, coldStarts };
}

export function main(argv = process.argv.slice(2)) {
  const value = (name, fallback) => {
    const i = argv.indexOf(`--${name}`);
    return i >= 0 && argv[i + 1] && !argv[i + 1].startsWith('--') ? argv[i + 1] : fallback;
  };
  const device = value('device');
  if (!device) fail('usage: node tools/perf-collect.mjs --device t1|t2|t3 --apk <arm64 release split apk> [--serial id] [--battery-seconds 3600] [--update-baseline]');
  const budgets = loadBudgets();
  if (!budgets.devices.includes(device)) fail(`unknown device "${device}" (expected one of ${budgets.devices.join(', ')})`);
  const apk = path.resolve(ROOT, 'apps', 'mobile', value('apk', DEFAULT_APK));
  const baselineFile = value('baseline', path.join(ROOT, 'perf', 'baselines', `${device}.json`));
  const outFile = path.resolve(ROOT, value('out', path.join('perf', 'traces', `${device}.json`)));
  const batterySeconds = Number(value('battery-seconds', '3600'));
  const serial = value('serial', process.env.ANDROID_SERIAL || undefined);
  const result = collectFromDevice({
    adb: value('adb', process.env.ADB || 'adb'),
    serial,
    device,
    apk,
    baselineFile,
    batterySeconds,
  });
  fs.mkdirSync(path.dirname(outFile), { recursive: true });
  fs.writeFileSync(outFile, JSON.stringify(result.summary, null, 2) + '\n');
  const problems = evaluateSummary(result.summary, budgets);
  console.log(`perf-collect: device ${result.serial}, cold starts ${result.coldStarts.join(', ')} ms`);
  console.log(`perf-collect: wrote ${path.relative(ROOT, outFile)}`);
  if (problems.length) {
    console.error(`perf-collect: FAIL for ${device}`);
    for (const problem of problems) console.error(`  - ${problem}`);
    process.exitCode = 1;
    return;
  }
  if (argv.includes('--update-baseline') || !fs.existsSync(result.baselineFile)) {
    fs.mkdirSync(path.dirname(result.baselineFile), { recursive: true });
    fs.writeFileSync(result.baselineFile, JSON.stringify({ device, metrics: result.summary.metrics }, null, 2) + '\n');
    console.log(`perf-collect: stored baseline ${path.relative(ROOT, result.baselineFile)}`);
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
