// @summary Real tests for the developer handover pack viewer (ADM-13, SCR-253).
// SG:ADM-13 SG:SCR-253
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { readHandover, formatHandover, DEFAULT_ROOT } from '../handover-viewer.mjs';

const viewerPath = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', 'handover-viewer.mjs');

test('reads the live repository handover pack', () => {
  const data = readHandover();
  assert.equal(data.phase, 'P00');
  assert.ok(data.ledger.total > 0, 'ledger must have rows');
  assert.equal(data.ledger.total, data.ledger.terminal + data.ledger.open);
  assert.ok(data.ledger.statuses.NOT_STARTED >= 0);
  assert.match(data.nextSlice, /P\d{2}-S\d{2}/);
  assert.ok(data.codemap.files >= 0);
  assert.ok(Array.isArray(data.lastVerification));
  assert.ok(data.lastVerification.length > 0, 'verification log must have entries');
});

test('formats a complete report for a new session', () => {
  const report = formatHandover(readHandover());
  assert.match(report, /^Handover pack: /m);
  assert.match(report, /^Current phase: P00$/m);
  assert.match(report, /^Next slice: P\d{2}-S\d{2}/m);
  assert.match(report, /^Ledger: \d+ rows, \d+ terminal, \d+ open/m);
  assert.match(report, /^Codemap: \d+ files/m);
  assert.match(report, /^Blockers: \d+ open of \d+ rows/m);
  assert.match(report, /^Verification entries/m);
});

test('fails clearly when a required handover file is missing', () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'sargoshi-handover-'));
  try {
    assert.throws(() => readHandover(dir), /STATUS\.md/);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
});

test('CLI prints JSON when given --json', () => {
  const out = execFileSync(process.execPath, [viewerPath, '--json'], { cwd: DEFAULT_ROOT, encoding: 'utf8' });
  const data = JSON.parse(out);
  assert.equal(data.phase, 'P00');
  assert.equal(data.ledger.total, data.ledger.terminal + data.ledger.open);
});
