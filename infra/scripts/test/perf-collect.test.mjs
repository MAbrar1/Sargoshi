// @summary Tests for tools/perf-collect.mjs: parsers, frame workload, battery granularity, baseline updates and CLI flags.
// SG:PRF-01
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import {
  parseAdbDevices,
  parseColdStartTotalTime,
  parseMemTotalPssKb,
  parseBatteryLevel,
  parseBatteryState,
  parseGfxInfo95th,
  parseGfxInfo,
  parseScreenSize,
  median,
  round2,
  apkSizeMb,
  parseArgs,
  applyBaseline,
  collectFromDevice,
  MIN_IDLE_BATTERY_SECONDS,
  MIN_FRAME_COUNT,
} from '../../../tools/perf-collect.mjs';
import { loadBudgets, evaluateSummary } from '../../../tools/perf-gate.mjs';

const tempDir = () => fs.mkdtempSync(path.join(os.tmpdir(), 'sg-perf-'));
const makeApk = (dir) => {
  const apk = path.join(dir, 'app-arm64-v8a-release.apk');
  fs.writeFileSync(apk, Buffer.alloc(2048));
  return apk;
};

test('parses connected adb devices and ignores offline or unauthorized phones', () => {
  const out = [
    'List of devices attached',
    'R58N123456A\tdevice',
    'emulator-5554\toffline',
    'ZX1G22\tunauthorized',
    '',
  ].join('\n');
  assert.deepEqual(parseAdbDevices(out), ['R58N123456A']);
});

test('parses cold start total time, memory PSS, gfxinfo p95, screen size and battery state', () => {
  const cold = 'Starting: Intent { cmp=app.sargoshi/.MainActivity }\nStatus: ok\nLaunchState: COLD\nTotalTime: 842\nWaitTime: 901\n';
  assert.equal(parseColdStartTotalTime(cold), 842);

  const memModern = '** MEMINFO in pid 4321 [app.sargoshi] **\n  TOTAL PSS:  184320  TOTAL RSS: 240000\n';
  assert.equal(parseMemTotalPssKb(memModern), 184320);
  const memLegacy = '                   Pss  Private\n                   ---- -------\n          TOTAL   165888   120000\n';
  assert.equal(parseMemTotalPssKb(memLegacy), 165888);

  const gfx = 'Total frames rendered: 120\nJanky frames: 0 (0.00%)\n90th percentile: 9ms\n95th percentile: 12ms\n99th percentile: 15ms\n';
  assert.equal(parseGfxInfo95th(gfx), 12);
  assert.deepEqual(parseGfxInfo(gfx, { minFrames: 30 }), { frames: 120, p95Ms: 12 });
  assert.throws(() => parseGfxInfo95th('Total frames rendered: 0\n95th percentile: 0ms'), /zero rendered frames/);
  assert.throws(() => parseGfxInfo95th('Total frames rendered: 20\n'), /no 95th percentile/);

  assert.deepEqual(parseScreenSize('Physical size: 1080x2400\nOverride size: 720x1600\n'), { width: 1080, height: 2400 });
  assert.throws(() => parseScreenSize('Override size: 720x1600\n'), /no "Physical size/);

  assert.equal(parseBatteryLevel('Current Battery Service state:\n  AC powered: false\n  level: 87\n  scale: 100\n'), 87);
  assert.deepEqual(
    parseBatteryState('Current Battery Service state:\n  USB powered: true\n  Charge counter: 3000000\n  level: 87\n  scale: 100\n'),
    { level: 87, powered: true, chargeCounterUah: 3000000 },
  );
});

test('a short or non-scrolling gfxinfo workload is rejected instead of producing a false frame p95', () => {
  const lowFrames = `Total frames rendered: ${MIN_FRAME_COUNT - 1}\n95th percentile: 12ms\n`;
  assert.match(
    (() => { try { parseGfxInfo(lowFrames, { minFrames: MIN_FRAME_COUNT }); return ''; } catch (err) { return err.message; } })(),
    /need at least 30\. The current screen must have scrollable content/,
  );
});

test('median and rounding match the summary format', () => {
  assert.equal(median([1200, 800, 1000]), 1000);
  assert.equal(median([900, 1000]), 950);
  assert.equal(round2(184320 / 1024), 180);
});

test('collector only accepts the arm64 release split APK for install size', () => {
  assert.throws(() => apkSizeMb('build/app/outputs/flutter-apk/app-debug.apk'), /arm64 release split APK/);
  assert.throws(() => apkSizeMb('build/app/outputs/flutter-apk/app-arm64-v8a-release.apk'), /ENOENT|APK/);
});

test('a collected summary passes or fails through tools/perf-gate.mjs', () => {
  const budgets = loadBudgets();
  const passSummary = {
    device: 't1',
    metrics: { coldStartMs: 980, frameP95Ms: 12.1, memoryMb: 180, installSizeMb: 42, idleBatteryPctPerHour: 0.4 },
  };
  assert.deepEqual(evaluateSummary(passSummary, budgets), []);

  const regressed = {
    device: 't1',
    metrics: passSummary.metrics,
    previous: { ...passSummary.metrics, coldStartMs: 800 },
  };
  assert.match(evaluateSummary(regressed, budgets).join('\n'), /coldStartMs regressed/);
});

function fakePhone({ frames = 120, startLevel = 87, endLevel = 86, powered = false, gfxP95 = 14 } = {}) {
  const calls = [];
  const waits = [];
  let batteryReads = 0;
  const run = (_adb, _serial, args) => {
    const line = args.join(' ');
    calls.push(line);
    if (line === 'devices') return 'List of devices attached\nR58N123456A\tdevice\n';
    if (args[0] === 'install') return 'Success\n';
    if (line === 'shell am force-stop app.sargoshi') return '';
    if (line === 'shell am start -W -S -n app.sargoshi/.MainActivity') return 'Status: ok\nTotalTime: 900\n';
    if (line === 'shell dumpsys gfxinfo app.sargoshi reset') return '';
    if (line === 'shell wm size') return 'Physical size: 1080x2400\n';
    if (line.startsWith('shell input swipe ')) return '';
    if (line === 'shell dumpsys gfxinfo app.sargoshi') return `Total frames rendered: ${frames}\n95th percentile: ${gfxP95}ms\n`;
    if (line === 'shell dumpsys meminfo app.sargoshi') return '  TOTAL PSS:  204800\n';
    if (line === 'shell input keyevent KEYCODE_HOME') return '';
    if (line === 'shell dumpsys battery') {
      const level = batteryReads++ === 0 ? startLevel : endLevel;
      return `  AC powered: false\n  USB powered: ${powered}\n  level: ${level}\n  scale: 100\n`;
    }
    throw new Error(`unexpected adb call: ${line}`);
  };
  return { run, waits, calls };
}

test('collector resets gfxinfo after cold starts, swipes a real workload, waits the full 2 h battery window and keeps the baseline in memory', () => {
  const dir = tempDir();
  const apk = makeApk(dir);
  const baselineFile = path.join(dir, 't1.json');
  const phone = fakePhone();
  const result = collectFromDevice({
    device: 't1',
    apk,
    baselineFile,
    batterySeconds: MIN_IDLE_BATTERY_SECONDS,
    frameSwipes: 2,
    run: phone.run,
    wait: (s) => phone.waits.push(s),
  });

  assert.equal(result.summary.device, 't1');
  assert.equal(result.summary.metrics.coldStartMs, 900);
  assert.equal(result.summary.metrics.frameP95Ms, 14);
  assert.equal(result.frameCount, 120);
  assert.equal(result.summary.metrics.memoryMb, 200);
  assert.equal(result.summary.metrics.idleBatteryPctPerHour, 0.5);
  assert.equal(fs.existsSync(baselineFile), false, 'collectFromDevice must not write the baseline');

  const resetIndex = phone.calls.lastIndexOf('shell dumpsys gfxinfo app.sargoshi reset');
  const lastStartIndex = phone.calls.lastIndexOf('shell am start -W -S -n app.sargoshi/.MainActivity');
  const swipes = phone.calls.filter((c) => c.startsWith('shell input swipe '));
  const gfxReadIndex = phone.calls.indexOf('shell dumpsys gfxinfo app.sargoshi');
  assert.ok(resetIndex > lastStartIndex, 'gfxinfo reset happens after the cold start launches');
  assert.equal(swipes.length, 2);
  assert.ok(swipes.every((c) => c === 'shell input swipe 540 1800 540 600 250'));
  assert.ok(resetIndex < phone.calls.indexOf(swipes[0]) && phone.calls.indexOf(swipes[1]) < gfxReadIndex);
  assert.deepEqual(phone.waits.filter((s) => s > 1), [MIN_IDLE_BATTERY_SECONDS]);
});

test('collector fails on a non-scrollable shell before memory or battery work', () => {
  const dir = tempDir();
  const apk = makeApk(dir);
  const phone = fakePhone({ frames: 12 });
  assert.throws(
    () => collectFromDevice({ device: 't1', apk, baselineFile: path.join(dir, 't1.json'), run: phone.run, wait: (s) => phone.waits.push(s) }),
    /need at least 30/,
  );
  assert.equal(phone.calls.some((c) => c.includes('meminfo')), false);
  assert.equal(phone.waits.some((s) => s > 1), false);
});

test('collector rejects short battery windows and charging phones before the idle run', () => {
  const dir = tempDir();
  const apk = makeApk(dir);
  let called = false;
  assert.throws(
    () => collectFromDevice({ device: 't1', apk, baselineFile: path.join(dir, 't1.json'), batterySeconds: 3600, run: () => { called = true; return ''; }, wait: () => {} }),
    /battery-seconds must be at least 7200/,
  );
  assert.equal(called, false, 'short window is rejected before adb is called');

  const phone = fakePhone({ powered: true });
  assert.throws(
    () => collectFromDevice({ device: 't1', apk, baselineFile: path.join(dir, 't1.json'), run: phone.run, wait: (s) => phone.waits.push(s) }),
    /phone is charging/,
  );
  assert.equal(phone.waits.some((s) => s > 1), false, 'charging phone is rejected before waiting');
});

test('baseline writing creates on first pass, keeps on normal pass, updates only with --update-baseline and never writes on failure', () => {
  const dir = tempDir();
  const file = path.join(dir, 't1.json');
  const summary = { device: 't1', metrics: { coldStartMs: 900 } };

  const created = applyBaseline({ baselineFile: file, device: 't1', summary, problems: [] });
  assert.equal(created.stored, true);
  assert.equal(created.reason, 'created');
  assert.deepEqual(JSON.parse(fs.readFileSync(file, 'utf8')), { device: 't1', metrics: { coldStartMs: 900 } });

  const kept = applyBaseline({ baselineFile: file, device: 't1', summary: { device: 't1', metrics: { coldStartMs: 700 } }, problems: [] });
  assert.equal(kept.stored, false);
  assert.equal(kept.reason, 'baseline-exists');
  assert.equal(JSON.parse(fs.readFileSync(file, 'utf8')).metrics.coldStartMs, 900);

  const failed = applyBaseline({ baselineFile: file, device: 't1', summary: { device: 't1', metrics: { coldStartMs: 50 } }, problems: ['budget exceeded'], updateBaseline: true });
  assert.equal(failed.stored, false);
  assert.equal(failed.reason, 'failed-gate');
  assert.equal(JSON.parse(fs.readFileSync(file, 'utf8')).metrics.coldStartMs, 900);

  const updated = applyBaseline({ baselineFile: file, device: 't1', summary: { device: 't1', metrics: { coldStartMs: 800 } }, problems: [], updateBaseline: true });
  assert.equal(updated.stored, true);
  assert.equal(updated.reason, 'updated');
  assert.equal(JSON.parse(fs.readFileSync(file, 'utf8')).metrics.coldStartMs, 800);

  assert.throws(
    () => applyBaseline({ baselineFile: file, device: 't2', summary: { device: 't2', metrics: { coldStartMs: 800 } }, problems: [], updateBaseline: true }),
    /is for device t1, not t2/,
  );

  fs.writeFileSync(file, '{broken');
  assert.throws(
    () => applyBaseline({ baselineFile: file, device: 't1', summary, problems: [] }),
    /is not valid JSON/,
  );
});

test('CLI parsing rejects unknown options, missing values and unexpected positionals', () => {
  assert.deepEqual(parseArgs(['--device', 't1', '--update-baseline', '--battery-seconds', '7200']), {
    updateBaseline: true,
    device: 't1',
    batterySeconds: '7200',
  });
  assert.throws(() => parseArgs(['--device', 't1', '--update-baslines']), /unknown option --update-baslines/);
  assert.throws(() => parseArgs(['--device']), /--device needs a value/);
  assert.throws(() => parseArgs(['extra']), /unexpected argument extra/);
});
