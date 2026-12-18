// @summary Tests for tools/perf-collect.mjs metric parsers and the end-to-end perf gate check.
// SG:PRF-01
import test from 'node:test';
import assert from 'node:assert/strict';
import {
  parseAdbDevices,
  parseColdStartTotalTime,
  parseMemTotalPssKb,
  parseBatteryLevel,
  parseGfxInfo95th,
  median,
  round2,
  apkSizeMb,
} from '../../../tools/perf-collect.mjs';
import { loadBudgets, evaluateSummary } from '../../../tools/perf-gate.mjs';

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

test('parses cold start total time, memory PSS, gfxinfo p95 and battery level', () => {
  const cold = 'Starting: Intent { cmp=app.sargoshi/.MainActivity }\nStatus: ok\nLaunchState: COLD\nTotalTime: 842\nWaitTime: 901\n';
  assert.equal(parseColdStartTotalTime(cold), 842);

  const memModern = '** MEMINFO in pid 4321 [app.sargoshi] **\n  TOTAL PSS:  184320  TOTAL RSS: 240000\n';
  assert.equal(parseMemTotalPssKb(memModern), 184320);
  const memLegacy = '                   Pss  Private\n                   ---- -------\n          TOTAL   165888   120000\n';
  assert.equal(parseMemTotalPssKb(memLegacy), 165888);

  const gfx = 'Total frames rendered: 120\nJanky frames: 0 (0.00%)\n90th percentile: 9ms\n95th percentile: 12ms\n99th percentile: 15ms\n';
  assert.equal(parseGfxInfo95th(gfx), 12);
  assert.throws(() => parseGfxInfo95th('Total frames rendered: 0\n95th percentile: 0ms'), /zero rendered frames/);
  assert.throws(() => parseGfxInfo95th('Total frames rendered: 20\n'), /no 95th percentile/);

  assert.equal(parseBatteryLevel('Current Battery Service state:\n  level: 87\n  scale: 100\n'), 87);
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
