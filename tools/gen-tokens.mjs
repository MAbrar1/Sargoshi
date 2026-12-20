#!/usr/bin/env node
// @summary Generates Dart design tokens from docs/blueprint/design-tokens.json and checks drift.
// SG:ENG-03 — design tokens generated from design-tokens.json; gate runs this with --check.
//   node tools/gen-tokens.mjs           write the generated Dart file
//   node tools/gen-tokens.mjs --check   exit 1 when the generated file is stale or tokens are invalid
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { ROOT, flag } from './lib.mjs';

const SOURCE = path.join(ROOT, 'docs', 'blueprint', 'design-tokens.json');
const OUTPUT = path.join(ROOT, 'apps', 'mobile', 'lib', 'core', 'theme', 'generated', 'sargoshi_tokens.g.dart');
const THEME_KEYS = ['bg', 's1', 's2', 's3', 'line', 'outline', 'text', 'text2', 'bubbleIn', 'onBubbleIn', 'scrim', 'success', 'warning', 'danger', 'info', 'vault', 'vaultInk', 'onVault'];

const fail = (message) => { throw new Error(message); };
const quote = (value) => `'${String(value).replace(/\\/g, '\\\\').replace(/'/g, "\\'")}'`;
const num = (value, where) => {
  if (typeof value !== 'number' || !Number.isFinite(value)) fail(`${where} must be a finite number`);
  return Number.isInteger(value) ? `${value}.0` : String(value);
};
const hex = (value, where) => {
  if (typeof value !== 'string' || !/^#[0-9A-Fa-f]{6}$/.test(value)) fail(`${where} must be a #RRGGBB colour, got ${JSON.stringify(value)}`);
  return `Color(0xFF${value.slice(1).toUpperCase()})`;
};

export function validate(tokens) {
  const themeIds = Object.keys(tokens.themes || {});
  if (themeIds.length === 0) fail('design-tokens.json has no themes');
  for (const id of themeIds) {
    const theme = tokens.themes[id];
    if (typeof theme.name !== 'string' || !theme.name.trim()) fail(`theme "${id}" must have a name`);
    if (theme.scheme !== 'dark' && theme.scheme !== 'light') fail(`theme "${id}".scheme must be dark or light`);
    const missing = THEME_KEYS.filter((k) => !(k in theme));
    if (missing.length) fail(`theme "${id}" is missing tokens: ${missing.join(', ')}`);
    for (const key of THEME_KEYS) hex(theme[key], `themes.${id}.${key}`);
  }
  const accentIds = Object.keys(tokens.accents || {});
  if (accentIds.length === 0) fail('design-tokens.json has no accents');
  for (const id of accentIds) {
    const accent = tokens.accents[id];
    if (typeof accent.name !== 'string' || !accent.name.trim()) fail(`accent "${id}" must have a name`);
    hex(accent.fill, `accents.${id}.fill`);
    const missing = themeIds.filter((t) => !(t in accent));
    if (missing.length) fail(`accent "${id}" is missing theme colours: ${missing.join(', ')}`);
    for (const t of themeIds) hex(accent[t], `accents.${id}.${t}`);
  }
  if (!tokens.brand) fail('design-tokens.json has no brand tokens');
  for (const key of ['ember', 'rose', 'orchid']) hex(tokens.brand[key], `brand.${key}`);
  for (const key of ['dawn', 'vault']) {
    const gradient = tokens.brand.gradient?.[key];
    if (!Array.isArray(gradient) || gradient.length === 0) fail(`brand.gradient.${key} must be a non-empty colour list`);
    gradient.forEach((c, i) => hex(c, `brand.gradient.${key}[${i}]`));
  }
  if (!Array.isArray(tokens.space) || tokens.space.length === 0) fail('design-tokens.json has no space tokens');
  tokens.space.forEach((v, i) => num(v, `space[${i}]`));
  const radius = Object.entries(tokens.radius || {});
  if (radius.length === 0) fail('design-tokens.json has no radius tokens');
  for (const [id, value] of radius) num(value, `radius.${id}`);
  const elevation = Object.entries(tokens.elevation || {});
  if (elevation.length === 0) fail('design-tokens.json has no elevation tokens');
  for (const [id, value] of elevation) {
    if (typeof value !== 'string') fail(`elevation.${id} must be a string`);
  }
  for (const key of ['micro', 'standard', 'screen', 'emphasis']) num(tokens.motion?.[key], `motion.${key}`);
  num(tokens.motion?.springSheet?.stiffness, 'motion.springSheet.stiffness');
  num(tokens.motion?.springSheet?.damping, 'motion.springSheet.damping');
  if (typeof tokens.motion?.reduce !== 'string') fail('motion.reduce must be a string');
  const typeEntries = Object.entries(tokens.type || {});
  if (typeEntries.length === 0) fail('design-tokens.json has no type roles');
  for (const [role, value] of typeEntries) {
    if (!Array.isArray(value) || value.length !== 4) fail(`type.${role} must be [family, weight, size, lineHeight]`);
    if (typeof value[0] !== 'string') fail(`type.${role}[0] must be a font family`);
    num(value[1], `type.${role}[1]`);
    if (value[1] < 100 || value[1] > 900 || value[1] % 100 !== 0) fail(`type.${role}[1] must be a 100..900 font weight`);
    num(value[2], `type.${role}[2]`);
    num(value[3], `type.${role}[3]`);
  }
  const windowClasses = Object.entries(tokens.windowClasses || {});
  if (windowClasses.length === 0) fail('design-tokens.json has no window classes');
  for (const [id, value] of windowClasses) num(value, `windowClasses.${id}`);
  num(tokens.target?.min, 'target.min');
  num(tokens.target?.comfortable, 'target.comfortable');
  num(tokens.fontScale?.min, 'fontScale.min');
  num(tokens.fontScale?.max, 'fontScale.max');
  const componentEntries = Object.entries(tokens.component || {});
  if (componentEntries.length === 0) fail('design-tokens.json has no component tokens');
  for (const [id, value] of componentEntries) {
    if (Array.isArray(value)) {
      if (value.length === 0) fail(`component.${id} must not be empty`);
      value.forEach((v, i) => num(v, `component.${id}[${i}]`));
    } else {
      num(value, `component.${id}`);
    }
  }
  const opacityEntries = Object.entries(tokens.opacity || {});
  if (opacityEntries.length === 0) fail('design-tokens.json has no opacity tokens');
  for (const [id, value] of opacityEntries) {
    num(value, `opacity.${id}`);
    if (value < 0 || value > 1) fail(`opacity.${id} must be between 0 and 1`);
  }
  return { themeIds, accentIds, typeEntries, componentEntries, opacityEntries };
}

export function generate(tokens) {
  const { themeIds, accentIds, typeEntries, componentEntries, opacityEntries } = validate(tokens);
  const l = [];
  l.push('// @summary Generated Sargoshi design tokens from docs/blueprint/design-tokens.json; do not edit by hand.');
  l.push('// GENERATED CODE - DO NOT MODIFY BY HAND.');
  l.push(`// Source: docs/blueprint/design-tokens.json (version ${quote(tokens.version ?? '')}).`);
  l.push('// Regenerate with: node tools/gen-tokens.mjs');
  l.push('// SG:ENG-03');
  l.push("import 'dart:ui';");
  l.push('');
  l.push('class SgThemeTokens {');
  l.push('  const SgThemeTokens({');
  l.push('    required this.id,');
  l.push('    required this.name,');
  l.push('    required this.scheme,');
  for (const key of THEME_KEYS) l.push(`    required this.${key},`);
  l.push('  });');
  l.push('');
  l.push('  final String id;');
  l.push('  final String name;');
  l.push('  final String scheme;');
  for (const key of THEME_KEYS) l.push(`  final Color ${key};`);
  l.push('}');
  l.push('');
  l.push('class SgAccentTokens {');
  l.push('  const SgAccentTokens({required this.id, required this.name, required this.fill, required this.byTheme});');
  l.push('  final String id;');
  l.push('  final String name;');
  l.push('  final Color fill;');
  l.push('  final Map<String, Color> byTheme;');
  l.push('}');
  l.push('');
  l.push('class SgBrandTokens {');
  l.push('  const SgBrandTokens({required this.ember, required this.rose, required this.orchid, required this.dawnGradient, required this.vaultGradient});');
  l.push('  final Color ember;');
  l.push('  final Color rose;');
  l.push('  final Color orchid;');
  l.push('  final List<Color> dawnGradient;');
  l.push('  final List<Color> vaultGradient;');
  l.push('}');
  l.push('');
  l.push('class SgTypeTokens {');
  l.push('  const SgTypeTokens({required this.fontFamily, required this.fontWeight, required this.fontSize, required this.lineHeight});');
  l.push('  final String fontFamily;');
  l.push('  final int fontWeight;');
  l.push('  final double fontSize;');
  l.push('  final double lineHeight;');
  l.push('}');
  l.push('');
  l.push('class SgMotionTokens {');
  l.push('  const SgMotionTokens({required this.micro, required this.standard, required this.screen, required this.emphasis, required this.springStiffness, required this.springDamping, required this.reduceGuidance});');
  l.push('  final Duration micro;');
  l.push('  final Duration standard;');
  l.push('  final Duration screen;');
  l.push('  final Duration emphasis;');
  l.push('  final double springStiffness;');
  l.push('  final double springDamping;');
  l.push('  final String reduceGuidance;');
  l.push('}');
  l.push('');
  l.push('class SgTargetTokens {');
  l.push('  const SgTargetTokens({required this.min, required this.comfortable});');
  l.push('  final double min;');
  l.push('  final double comfortable;');
  l.push('}');
  l.push('');
  l.push('class SgFontScaleTokens {');
  l.push('  const SgFontScaleTokens({required this.min, required this.max});');
  l.push('  final double min;');
  l.push('  final double max;');
  l.push('}');
  l.push('');
  l.push('class SgComponentTokens {');
  l.push('  const SgComponentTokens({');
  for (const [id] of componentEntries) l.push(`    required this.${id},`);
  l.push('  });');
  l.push('');
  for (const [id, value] of componentEntries) {
    l.push(Array.isArray(value) ? `  final List<double> ${id};` : `  final double ${id};`);
  }
  l.push('}');
  l.push('');
  l.push('class SgOpacityTokens {');
  l.push('  const SgOpacityTokens({');
  for (const [id] of opacityEntries) l.push(`    required this.${id},`);
  l.push('  });');
  l.push('');
  for (const [id] of opacityEntries) l.push(`  final double ${id};`);
  l.push('}');
  l.push('');
  l.push('abstract final class SgTokens {');
  l.push(`  static const String version = ${quote(tokens.version ?? '')};`);
  l.push('  static const SgBrandTokens brand = SgBrandTokens(');
  l.push(`    ember: ${hex(tokens.brand.ember, 'brand.ember')},`);
  l.push(`    rose: ${hex(tokens.brand.rose, 'brand.rose')},`);
  l.push(`    orchid: ${hex(tokens.brand.orchid, 'brand.orchid')},`);
  l.push(`    dawnGradient: <Color>[${tokens.brand.gradient.dawn.map((c, i) => hex(c, `brand.gradient.dawn[${i}]`)).join(', ')}],`);
  l.push(`    vaultGradient: <Color>[${tokens.brand.gradient.vault.map((c, i) => hex(c, `brand.gradient.vault[${i}]`)).join(', ')}],`);
  l.push('  );');
  l.push('');
  l.push('  static const Map<String, SgThemeTokens> themes = <String, SgThemeTokens>{');
  for (const id of themeIds) {
    const t = tokens.themes[id];
    l.push(`    ${quote(id)}: SgThemeTokens(`);
    l.push(`      id: ${quote(id)},`);
    l.push(`      name: ${quote(t.name)},`);
    l.push(`      scheme: ${quote(t.scheme)},`);
    for (const key of THEME_KEYS) l.push(`      ${key}: ${hex(t[key], `themes.${id}.${key}`)},`);
    l.push('    ),');
  }
  l.push('  };');
  l.push('');
  l.push('  static const Map<String, SgAccentTokens> accents = <String, SgAccentTokens>{');
  for (const id of accentIds) {
    const a = tokens.accents[id];
    l.push(`    ${quote(id)}: SgAccentTokens(`);
    l.push(`      id: ${quote(id)},`);
    l.push(`      name: ${quote(a.name)},`);
    l.push(`      fill: ${hex(a.fill, `accents.${id}.fill`)},`);
    l.push('      byTheme: <String, Color>{');
    for (const t of themeIds) l.push(`        ${quote(t)}: ${hex(a[t], `accents.${id}.${t}`)},`);
    l.push('      },');
    l.push('    ),');
  }
  l.push('  };');
  l.push('');
  l.push(`  static const List<double> space = <double>[${tokens.space.map((v, i) => num(v, `space[${i}]`)).join(', ')}];`);
  l.push('');
  l.push('  static const Map<String, double> radius = <String, double>{');
  for (const [id, value] of Object.entries(tokens.radius)) l.push(`    ${quote(id)}: ${num(value, `radius.${id}`)},`);
  l.push('  };');
  l.push('');
  l.push('  static const Map<String, String> elevation = <String, String>{');
  for (const [id, value] of Object.entries(tokens.elevation)) l.push(`    ${quote(id)}: ${quote(value)},`);
  l.push('  };');
  l.push('');
  l.push('  static const SgMotionTokens motion = SgMotionTokens(');
  for (const key of ['micro', 'standard', 'screen', 'emphasis']) l.push(`    ${key}: Duration(milliseconds: ${Math.round(tokens.motion[key])}),`);
  l.push(`    springStiffness: ${num(tokens.motion.springSheet.stiffness, 'motion.springSheet.stiffness')},`);
  l.push(`    springDamping: ${num(tokens.motion.springSheet.damping, 'motion.springSheet.damping')},`);
  l.push(`    reduceGuidance: ${quote(tokens.motion.reduce)},`);
  l.push('  );');
  l.push('');
  l.push('  static const Map<String, SgTypeTokens> type = <String, SgTypeTokens>{');
  for (const [role, value] of typeEntries) {
    l.push(`    ${quote(role)}: SgTypeTokens(`);
    l.push(`      fontFamily: ${quote(value[0])},`);
    l.push(`      fontWeight: ${Math.round(value[1])},`);
    l.push(`      fontSize: ${num(value[2], `type.${role}[2]`)},`);
    l.push(`      lineHeight: ${num(value[3], `type.${role}[3]`)},`);
    l.push('    ),');
  }
  l.push('  };');
  l.push('');
  l.push('  static const Map<String, double> windowClasses = <String, double>{');
  for (const [id, value] of Object.entries(tokens.windowClasses)) l.push(`    ${quote(id)}: ${num(value, `windowClasses.${id}`)},`);
  l.push('  };');
  l.push('');
  l.push(`  static const SgTargetTokens target = SgTargetTokens(min: ${num(tokens.target.min, 'target.min')}, comfortable: ${num(tokens.target.comfortable, 'target.comfortable')});`);
  l.push(`  static const SgFontScaleTokens fontScale = SgFontScaleTokens(min: ${num(tokens.fontScale.min, 'fontScale.min')}, max: ${num(tokens.fontScale.max, 'fontScale.max')});`);
  l.push('');
  l.push('  static const SgComponentTokens component = SgComponentTokens(');
  for (const [id, value] of componentEntries) {
    const rendered = Array.isArray(value)
      ? `<double>[${value.map((v, i) => num(v, `component.${id}[${i}]`)).join(', ')}]`
      : num(value, `component.${id}`);
    l.push(`    ${id}: ${rendered},`);
  }
  l.push('  );');
  l.push('');
  l.push('  static const SgOpacityTokens opacity = SgOpacityTokens(');
  for (const [id, value] of opacityEntries) l.push(`    ${id}: ${num(value, `opacity.${id}`)},`);
  l.push('  );');
  l.push('}');
  l.push('');
  return l.join('\n');
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try {
    const tokens = JSON.parse(fs.readFileSync(SOURCE, 'utf8'));
    const generated = generate(tokens);
    if (flag('check')) {
      const current = fs.existsSync(OUTPUT) ? fs.readFileSync(OUTPUT, 'utf8') : '';
      if (current !== generated) {
        console.error('gen-tokens: stale generated tokens. Run: node tools/gen-tokens.mjs');
        process.exit(1);
      }
      console.log('gen-tokens: OK');
    } else {
      fs.mkdirSync(path.dirname(OUTPUT), { recursive: true });
      fs.writeFileSync(OUTPUT, generated);
      console.log(`gen-tokens: wrote ${path.relative(ROOT, OUTPUT)}`);
    }
  } catch (err) {
    console.error(`gen-tokens: ${err.message}`);
    process.exit(1);
  }
}
