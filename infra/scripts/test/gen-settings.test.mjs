// @summary Tests for the gen-settings generator: CSV parsing, validation, deterministic rendering and generated file freshness.
// Tests for tools/gen-settings.mjs: CSV parser, validation, catalogue rendering and generated file freshness.
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { parseCsv, parseSettingsCsv, renderCatalog, generate } from '../../../tools/gen-settings.mjs';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..', '..');
const HEADER = 'id,group_letter,group,setting,options,default,scope,feature,new_v5,new_v6,blueprint_ref';
const row = (id, extra = {}) => [
  id, extra.letter ?? 'N', extra.group ?? 'Advanced and About', extra.setting ?? 'Safe mode',
  extra.options ?? '"Restart in Safe mode"', extra.def ?? 'n/a', extra.scope ?? 'G', extra.feature ?? 'PRF-07',
  '', '1', '13-settings.md',
].join(',');

test('parseCsv reads quoted commas, escaped quotes and newlines', () => {
  const rows = parseCsv('a,b,c\n"x, y","he said ""hi""","line1\nline2"\n');
  assert.deepEqual(rows, [['a', 'b', 'c'], ['x, y', 'he said "hi"', 'line1\nline2']]);
  assert.throws(() => parseCsv('a,"unclosed'), /Unclosed quoted field/);
});

test('parseSettingsCsv validates the real settings.csv and keeps every row', () => {
  const csv = fs.readFileSync(path.join(ROOT, 'docs', 'spec-data', 'settings.csv'), 'utf8');
  const items = parseSettingsCsv(csv);
  assert.equal(items.length, 276);
  assert.equal(new Set(items.map((i) => i.id)).size, 276);
  const stn14 = items.find((i) => i.id === 'STN-14');
  assert.deepEqual(stn14, {
    id: 'STN-14', groupLetter: 'N', group: 'Advanced and About', setting: 'Safe mode',
    optionsText: 'Restart in Safe mode', options: ['Restart in Safe mode'], defaultValue: 'n/a',
    scopeText: 'G', scopes: ['G'], feature: 'PRF-07', newV5: false, newV6: true, blueprintRef: '13-settings.md',
  });
  const multi = items.find((i) => i.scopeText === 'G default, C');
  assert.deepEqual(multi.scopes, ['G', 'C']);
});

test('parseSettingsCsv rejects duplicate ids, bad scopes and missing fields', () => {
  assert.throws(() => parseSettingsCsv(`${HEADER}\n${row('STN-01')}\n${row('STN-01')}\n`), /duplicate id STN-01/);
  assert.throws(() => parseSettingsCsv(`${HEADER}\n${row('STN-01', { scope: 'X' })}\n`), /bad scope/);
  assert.throws(() => parseSettingsCsv(`${HEADER}\n${row('STN-01', { def: '' })}\n`), /missing default/);
  assert.throws(() => parseSettingsCsv(`${HEADER}\nSTN-01,N\n`), /columns/);
  assert.throws(() => parseSettingsCsv(`${HEADER}\n${row('STZ-01', { letter: 'Z', group: 'Unknown' })}\n`), /unknown group letter/);
});

test('renderCatalog is deterministic and includes every setting', () => {
  const output = path.join(ROOT, 'apps', 'mobile', 'lib', 'data', 'generated', 'sg_settings_catalog.g.dart');
  const text = fs.readFileSync(output, 'utf8');
  assert.equal(generate(), text, 'generated catalogue is stale; run node tools/gen-settings.mjs');
  const items = parseSettingsCsv(fs.readFileSync(path.join(ROOT, 'docs', 'spec-data', 'settings.csv'), 'utf8'));
  for (const item of items) {
    assert.ok(text.includes(`id: '${item.id}'`), `missing ${item.id}`);
  }
  assert.equal(renderCatalog(items), text);
  const generated = text.slice(text.indexOf('const List<SgSettingDefinition>'));
  assert.ok(generated.includes("id: 'STN-14'"));
});
