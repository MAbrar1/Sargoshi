// @summary Real tests for the developer handover pack viewer (ADM-13, SCR-253).
// SG:ADM-13 SG:SCR-253
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { readHandover, formatHandover } from '../handover-viewer.mjs';

const viewerPath = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', 'handover-viewer.mjs');

test('reads and formats the live repository handover pack', () => {
  const data = readHandover();
  assert.match(data.phase, /^P\d{2}[A-C]?$/);
  assert.equal(data.ledger.total, 1217);
  assert.equal(data.ledger.total, data.ledger.terminal + data.ledger.open);
  assert.match(data.nextSlice, /^(P\d{2}[A-C]?-S\d{2}|none)/);
  assert.ok(data.codemap.files > 0);
  assert.ok(data.latestVerification.length > 0 && data.latestVerification.length <= 5);

  const report = formatHandover(data);
  assert.match(report, /^Current phase: P\d{2}[A-C]?$/m);
  assert.match(report, /^Next slice: /m);
  assert.match(report, /^Ledger: 1217 rows, \d+ terminal, \d+ open/m);
  assert.match(report, /^Codemap: \d+ files, 0 without @summary$/m);
  assert.match(report, /^Blockers: \d+ open of \d+ rows$/m);
  assert.match(report, /^Latest verification rows \([1-5]\):/m);
});

test('fails clearly when a required handover file is missing', () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'sargoshi-handover-'));
  try {
    assert.throws(() => readHandover(dir), /STATUS\.md/);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
});

test('CLI prints JSON that matches readHandover', () => {
  const out = execFileSync(process.execPath, [viewerPath, '--json'], { encoding: 'utf8' });
  const data = JSON.parse(out);
  const live = readHandover();
  assert.equal(data.phase, live.phase);
  assert.equal(data.ledger.total, live.ledger.total);
  assert.equal(data.ledger.terminal, live.ledger.terminal);
});
