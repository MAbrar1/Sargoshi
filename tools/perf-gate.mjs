#!/usr/bin/env node
// @summary Reads a perf trace summary JSON and fails on budget or >10% regression violations (PRF-01).
// SG:PRF-01
// Trace summary format:
//   {"device":"t1","metrics":{"coldStartMs":1050,"frameP95Ms":16.1,"memoryMb":190,"installSizeMb":46,"idleBatteryPctPerHour":0.6},"previous":{"coldStartMs":1000}}
// Usage: node tools/perf-gate.mjs <summary.json> [--budgets perf/budgets.json]
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { ROOT } from './lib.mjs';

export const BUDGETS_PATH = path.join(ROOT, 'perf', 'budgets.json');

export function loadBudgets(file = BUDGETS_PATH) {
  const budgets = JSON.parse(fs.readFileSync(file, 'utf8'));
  if (!Array.isArray(budgets.devices) || budgets.devices.length === 0) throw new Error('budgets: devices must be a non-empty list');
  if (typeof budgets.maxRegressionPct !== 'number' || budgets.maxRegressionPct < 0) throw new Error('budgets: maxRegressionPct must be a number >= 0');
  if (!budgets.metrics || typeof budgets.metrics !== 'object' || Object.keys(budgets.metrics).length === 0) throw new Error('budgets: metrics must be a non-empty object');
  for (const [name, spec] of Object.entries(budgets.metrics)) {
    if (!spec || typeof spec.budget !== 'object') throw new Error(`budgets: metric ${name} has no budget table`);
    for (const device of budgets.devices) {
      if (typeof spec.budget[device] !== 'number' || !Number.isFinite(spec.budget[device])) throw new Error(`budgets: metric ${name} has no numeric budget for ${device}`);
    }
  }
  return budgets;
}

export function evaluateSummary(summary, budgets) {
  const problems = [];
  if (!summary || typeof summary !== 'object') return ['summary must be a JSON object'];
  const device = summary.device;
  if (!budgets.devices.includes(device)) problems.push(`unknown device "${device}" (expected one of ${budgets.devices.join(', ')})`);
  const metrics = summary.metrics;
  if (!metrics || typeof metrics !== 'object' || Array.isArray(metrics)) return [...problems, 'summary.metrics must be an object'];
  for (const name of Object.keys(metrics)) {
    if (!(name in budgets.metrics)) problems.push(`unknown metric "${name}" is not in perf/budgets.json`);
  }
  for (const [name, spec] of Object.entries(budgets.metrics)) {
    const value = metrics[name];
    if (typeof value !== 'number' || !Number.isFinite(value)) {
      problems.push(`missing or invalid metric "${name}"`);
      continue;
    }
    if (value < 0) {
      problems.push(`metric "${name}" must not be negative`);
      continue;
    }
    const limit = spec.budget[device];
    if (typeof limit === 'number' && value > limit) {
      problems.push(`${name} ${value}${spec.unit} exceeds ${device} budget ${limit}${spec.unit}`);
    }
    const previous = summary.previous && typeof summary.previous === 'object' ? summary.previous[name] : undefined;
    if (typeof previous === 'number' && Number.isFinite(previous) && previous > 0) {
      const ceiling = previous * (1 + budgets.maxRegressionPct / 100);
      if (value > ceiling) {
        problems.push(`${name} regressed to ${value}${spec.unit} from ${previous}${spec.unit} (>${budgets.maxRegressionPct}%)`);
      }
    }
  }
  return problems;
}

export function checkSummary(summaryFile, budgetsFile = BUDGETS_PATH) {
  const summary = JSON.parse(fs.readFileSync(path.resolve(summaryFile), 'utf8'));
  const budgets = loadBudgets(budgetsFile);
  return { summary, problems: evaluateSummary(summary, budgets) };
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const args = process.argv.slice(2);
  const budgetsIndex = args.indexOf('--budgets');
  const summaryFile = args.find((a, i) => !a.startsWith('--') && (i === 0 || args[i - 1] !== '--budgets'));
  if (!summaryFile) {
    console.error('usage: node tools/perf-gate.mjs <summary.json> [--budgets perf/budgets.json]');
    process.exit(2);
  }
  try {
    const budgetsFile = budgetsIndex >= 0 && args[budgetsIndex + 1] ? args[budgetsIndex + 1] : BUDGETS_PATH;
    const { summary, problems } = checkSummary(summaryFile, budgetsFile);
    if (problems.length) {
      console.error(`perf-gate: FAIL (${summary.device ?? 'unknown device'})`);
      for (const problem of problems) console.error(`  - ${problem}`);
      process.exit(1);
    }
    console.log(`perf-gate: PASS (${summary.device})`);
  } catch (err) {
    console.error(`perf-gate: ERROR ${err.message}`);
    process.exit(1);
  }
}
