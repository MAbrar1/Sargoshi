// @summary Tests the icon generator: table validation, mirrored list and no drift from docs/spec-data/icons.csv.
// SG:ENG-05
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { generate, loadGlyphs, parseIconTable, validateRows } from '../../../tools/gen-icons.mjs';

const root = path.resolve(import.meta.dirname, '..', '..', '..');
const sourcePath = path.join(root, 'docs', 'spec-data', 'icons.csv');
const outputPath = path.join(root, 'apps', 'mobile', 'lib', 'shared', 'generated', 'sargoshi_icons.g.dart');

test('valid spec icons generate the committed Dart table with 96 entries', () => {
  const table = parseIconTable(fs.readFileSync(sourcePath, 'utf8'));
  assert.equal(table.length, 96);
  assert.equal(generate(table), fs.readFileSync(outputPath, 'utf8'));
});

test('wrong header, duplicate names and bad icon names are rejected', () => {
  assert.throws(() => parseIconTable('name,icon\nChats,chat\n'), /header must be: function,phosphor_icon/);
  assert.throws(
    () => validateRows([{ function: 'A', phosphor_icon: 'gear' }, { function: 'A', phosphor_icon: 'bell' }]),
    /duplicate function: A/,
  );
  assert.throws(() => validateRows([{ function: 'A', phosphor_icon: 'Bad Name' }]), /invalid phosphor_icon/);
});

test('the mirrored list only contains spec icons', () => {
  const table = parseIconTable(fs.readFileSync(sourcePath, 'utf8'));
  assert.throws(
    () => generate(table.filter((row) => row.phosphor_icon !== 'export')),
    /mirrored icon export is not in icons.csv/,
  );
});

test('an icon missing from the pinned Phosphor codepoint map is rejected', () => {
  const glyphs = structuredClone(loadGlyphs());
  delete glyphs.gear;
  assert.throws(
    () => validateRows([{ function: 'Settings', phosphor_icon: 'gear' }], glyphs),
    /phosphor-codepoints.json has no glyph for gear/,
  );
});
