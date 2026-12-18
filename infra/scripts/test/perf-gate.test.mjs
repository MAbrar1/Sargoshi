// @summary Tests for tools/perf-gate.mjs budgets and regression gate (PRF-01).
// SG:PRF-01
import test from 'node:test';
import assert from 'node:assert/strict';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';
import { loadBudgets } from '../../../tools/perf-gate.mjs';

const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, '..', '..', '..');
const fixture = (name) => path.join(root, 'tools', 'test', 'fixtures', 'perf', name);
const runGate = (name) => spawnSync(process.execPath, [path.join(root, 'tools', 'perf-gate.mjs'), fixture(name)], { cwd: root, encoding: 'utf8' });

test('budgets carry the PERFORMANCE.md values for all three reference phones', () => {
  const budgets = loadBudgets();
  assert.deepEqual(budgets.devices, ['t1', 't2', 't3']);
  assert.equal(budgets.maxRegressionPct, 10);
  assert.equal(budgets.metrics.coldStartMs.budget.t1, 1200);
  assert.equal(budgets.metrics.coldStartMs.budget.t3, 700);
  assert.equal(budgets.metrics.frameP95Ms.budget.t1, 16.67);
  assert.equal(budgets.metrics.memoryMb.budget.t1, 220);
  assert.equal(budgets.metrics.installSizeMb.budget.t1, 60);
  assert.equal(budgets.metrics.idleBatteryPctPerHour.budget.t1, 1.0);
});

test('passes a trace within budget and regression tolerance', () => {
  const result = runGate('trace-pass.json');
  assert.equal(result.status, 0, result.stderr);
  assert.match(result.stdout, /perf-gate: PASS \(t1\)/);
});

test('fails when metrics exceed the device budget', () => {
  const result = runGate('trace-budget-fail.json');
  assert.equal(result.status, 1);
  assert.match(result.stderr, /perf-gate: FAIL \(t1\)/);
  assert.match(result.stderr, /coldStartMs 1300ms exceeds t1 budget 1200ms/);
  assert.match(result.stderr, /memoryMb 260MB exceeds t1 budget 220MB/);
});

test('fails when a metric regresses more than 10% from the previous result', () => {
  const result = runGate('trace-regression.json');
  assert.equal(result.status, 1);
  assert.match(result.stderr, /coldStartMs regressed to 650ms from 500ms \(>10%\)/);
});

test('fails when a required metric is missing', () => {
  const result = runGate('trace-missing-metric.json');
  assert.equal(result.status, 1);
  assert.match(result.stderr, /missing or invalid metric "installSizeMb"/);
});
