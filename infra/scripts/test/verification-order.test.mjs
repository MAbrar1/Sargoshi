// @summary Verifies VERIFICATION.md uses newest-first order consistently in verify, status and the handover viewer.
// SG:ADM-13
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { ROOT, verificationRows, insertVerificationRow } from '../../../tools/lib.mjs';
import { readHandover } from '../handover-viewer.mjs';

const statusPath = path.join(ROOT, 'STATUS.md');
const verificationPath = path.join(ROOT, 'VERIFICATION.md');

test('verify inserts a new row above older rows and newest-first reads agree', () => {
  const sample = [
    '# VERIFICATION',
    '| Date | Slice | Ids | Command | Result | Output tail |',
    '|---|--|--|--|--|--|',
    '<!-- LOG -->',
    '| 2026-12-17 | P00-S01 | `old` | PASS | ids: ENG-01. old row |',
  ].join('\n');
  const newer = '| 2026-12-18 | P01-S02 | `new` | PASS | ids: ENG-04. new row |';
  const updated = insertVerificationRow(sample, newer);
  assert.deepEqual(verificationRows(updated, 5), [newer, '| 2026-12-17 | P00-S01 | `old` | PASS | ids: ENG-01. old row |']);
  assert.ok(updated.indexOf(newer) < updated.indexOf('2026-12-17'));
});

test('status AUTO block and handover viewer both show the newest verification rows first', () => {
  const expected = verificationRows(fs.readFileSync(verificationPath, 'utf8'), 5);
  assert.ok(expected.length > 0);
  const status = fs.readFileSync(statusPath, 'utf8');
  const block = status.match(/### Last verification entries\n([\s\S]*?)\n<!-- AUTO:END -->/);
  assert.ok(block, 'STATUS.md has the Last verification entries block');
  assert.deepEqual(block[1].split('\n'), expected);
  assert.deepEqual(readHandover(ROOT).latestVerification, expected);
});
