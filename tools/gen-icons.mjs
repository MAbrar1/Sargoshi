#!/usr/bin/env node
// @summary Generates the Dart SgIcon table from docs/spec-data/icons.csv and the pinned Phosphor codepoint map, and checks drift.
// SG:ENG-05 — every icon in the spec table resolves through generated Phosphor icon data in all styles.
//   node tools/gen-icons.mjs           write the generated Dart file
//   node tools/gen-icons.mjs --check   exit 1 when the generated file is stale or the table is invalid
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { ROOT, flag, parseCSV } from './lib.mjs';

const SOURCE = path.join(ROOT, 'docs', 'spec-data', 'icons.csv');
const GLYPHS = path.join(ROOT, 'tools', 'phosphor-codepoints.json');
const OUTPUT = path.join(ROOT, 'apps', 'mobile', 'lib', 'shared', 'generated', 'sargoshi_icons.g.dart');
// Blueprint 6.4: directional icons mirror in RTL; clocks, play, checks, media controls and the logo do not.
// This list holds the mirrored icons that exist in the 96-entry spec table.
export const MIRRORED_ICONS = ['paper-plane-tilt', 'arrow-bend-up-left', 'arrow-bend-up-right', 'export'];

const fail = (message) => { throw new Error(message); };
const quote = (value) => `'${String(value).replace(/\\/g, '\\\\').replace(/'/g, "\\'")}'`;
const hex = (value) => `0x${Number(value).toString(16).padStart(4, '0')}`;

export function loadGlyphs(file = GLYPHS) {
  const doc = JSON.parse(fs.readFileSync(file, 'utf8'));
  if (!doc || typeof doc.glyphs !== 'object' || Array.isArray(doc.glyphs)) fail('phosphor-codepoints.json has no glyphs map');
  return doc.glyphs;
}

export function validateRows(rows, glyphs = loadGlyphs()) {
  if (!Array.isArray(rows) || rows.length === 0) fail('icons.csv has no rows');
  const functions = new Set();
  const names = new Set();
  for (const [index, row] of rows.entries()) {
    if (typeof row.function !== 'string' || !row.function.trim()) fail(`icons.csv row ${index + 2} has no function`);
    if (typeof row.phosphor_icon !== 'string' || !/^[a-z0-9]+(-[a-z0-9]+)*$/.test(row.phosphor_icon)) {
      fail(`icons.csv row ${index + 2} has an invalid phosphor_icon: ${JSON.stringify(row.phosphor_icon)}`);
    }
    if (functions.has(row.function)) fail(`icons.csv has duplicate function: ${row.function}`);
    if (names.has(row.phosphor_icon)) fail(`icons.csv has duplicate phosphor_icon: ${row.phosphor_icon}`);
    const glyph = glyphs[row.phosphor_icon];
    if (!glyph) fail(`phosphor-codepoints.json has no glyph for ${row.phosphor_icon}`);
    for (const key of ['regular', 'fill', 'duotone', 'duotoneSecondary']) {
      if (!Number.isInteger(glyph[key]) || glyph[key] <= 0) fail(`glyph ${row.phosphor_icon}.${key} must be a positive codepoint`);
    }
    functions.add(row.function);
    names.add(row.phosphor_icon);
  }
  for (const name of MIRRORED_ICONS) {
    if (!names.has(name)) fail(`mirrored icon ${name} is not in icons.csv`);
  }
  return rows;
}

export function parseIconTable(text, glyphs = loadGlyphs()) {
  const rows = parseCSV(text).filter((r) => r.length > 1 || (r[0] ?? '') !== '');
  const head = rows[0] || [];
  if (head.length !== 2 || head[0] !== 'function' || head[1] !== 'phosphor_icon') {
    fail('icons.csv header must be: function,phosphor_icon');
  }
  const icons = rows.slice(1).map((r) => ({ function: (r[0] ?? '').trim(), phosphor_icon: (r[1] ?? '').trim() }));
  return validateRows(icons, glyphs);
}

export function generate(rows, glyphs = loadGlyphs()) {
  const icons = validateRows(rows, glyphs);
  const l = [];
  l.push('// @summary Generated Sargoshi icon table from docs/spec-data/icons.csv; do not edit by hand.');
  l.push('// GENERATED CODE - DO NOT MODIFY BY HAND.');
  l.push(`// Source: docs/spec-data/icons.csv (${icons.length} icons); codepoints from tools/phosphor-codepoints.json.`);
  l.push('// Regenerate with: node tools/gen-icons.mjs');
  l.push('// SG:ENG-05');
  l.push("import 'package:flutter/widgets.dart';");
  l.push('');
  l.push('class SgIconEntry {');
  l.push('  const SgIconEntry({');
  l.push('    required this.function,');
  l.push('    required this.phosphorName,');
  l.push('    required this.regular,');
  l.push('    required this.fill,');
  l.push('    required this.duotone,');
  l.push('    required this.duotoneSecondary,');
  l.push('  });');
  l.push('');
  l.push('  final String function;');
  l.push('  final String phosphorName;');
  l.push('  final IconData regular;');
  l.push('  final IconData fill;');
  l.push('  final IconData duotone;');
  l.push('  final IconData duotoneSecondary;');
  l.push('}');
  l.push('');
  l.push('abstract final class SgIcons {');
  l.push(`  static const int count = ${icons.length};`);
  l.push('  static const Map<String, SgIconEntry> byName = <String, SgIconEntry>{');
  for (const row of icons) {
    const glyph = glyphs[row.phosphor_icon];
    l.push(`    ${quote(row.phosphor_icon)}: SgIconEntry(`);
    l.push(`      function: ${quote(row.function)},`);
    l.push(`      phosphorName: ${quote(row.phosphor_icon)},`);
    l.push(`      regular: IconData(${hex(glyph.regular)}, fontFamily: 'PhosphorRegular'),`);
    l.push(`      fill: IconData(${hex(glyph.fill)}, fontFamily: 'PhosphorFill'),`);
    l.push(`      duotone: IconData(${hex(glyph.duotone)}, fontFamily: 'PhosphorDuotone'),`);
    l.push(`      duotoneSecondary: IconData(${hex(glyph.duotoneSecondary)}, fontFamily: 'PhosphorDuotone'),`);
    l.push('    ),');
  }
  l.push('  };');
  l.push('');
  l.push('  static const Set<String> mirrored = <String>{');
  for (const name of MIRRORED_ICONS) l.push(`    ${quote(name)},`);
  l.push('  };');
  l.push('');
  l.push('  static SgIconEntry? lookup(String name) => byName[name];');
  l.push('}');
  l.push('');
  return l.join('\n');
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try {
    const rows = parseIconTable(fs.readFileSync(SOURCE, 'utf8'));
    const generated = generate(rows);
    if (flag('check')) {
      const current = fs.existsSync(OUTPUT) ? fs.readFileSync(OUTPUT, 'utf8') : '';
      if (current !== generated) {
        console.error('gen-icons: stale generated icon table. Run: node tools/gen-icons.mjs');
        process.exit(1);
      }
      console.log('gen-icons: OK');
    } else {
      fs.mkdirSync(path.dirname(OUTPUT), { recursive: true });
      fs.writeFileSync(OUTPUT, generated);
      console.log(`gen-icons: wrote ${path.relative(ROOT, OUTPUT)}`);
    }
  } catch (err) {
    console.error(`gen-icons: ${err.message}`);
    process.exit(1);
  }
}
