#!/usr/bin/env node
// UI-isolate lint for apps/mobile/lib. Blocks synchronous IO, FFI, sqlite and
// isolate calls from UI-layer code. Exit code 1 on any violation.
// Usage: node tools/check-ui-isolate.mjs [--lib <dir>] [--quiet]
import fs from 'node:fs';
import path from 'node:path';
import { ROOT, flag } from './lib.mjs';

const argLib = process.argv.indexOf('--lib');
const libDir = argLib !== -1 && process.argv[argLib + 1]
  ? path.resolve(process.argv[argLib + 1])
  : path.join(ROOT, 'apps', 'mobile', 'lib');

const RULES = [
  {
    id: 'sync-io',
    re: /\.(?:readAsBytesSync|readAsStringSync|writeAsBytesSync|writeAsStringSync|existsSync|deleteSync|createSync|listSync|copySync|renameSync|statSync|openSync)\s*\(|\bProcess\.runSync\s*\(|\bsleep\s*\(/,
    allow: (rel) => rel === 'main.dart' || rel.startsWith('data/') || rel.startsWith('platform/') || rel.startsWith('debug/'),
    msg: 'Synchronous IO on the UI isolate. Move it to a worker isolate or a data/platform file.',
  },
  {
    id: 'dart-io',
    re: /^\s*import\s+['"]dart:io['"]/,
    allow: (rel) => rel === 'main.dart' || rel.startsWith('data/') || rel.startsWith('platform/') || rel.startsWith('debug/'),
    msg: 'dart:io import in UI code. Only main, data, platform and debug may use dart:io.',
  },
  {
    id: 'ffi',
    re: /^\s*import\s+['"]dart:ffi['"]|dart:ffi\b|\bDynamicLibrary\.|\bNativeCallable\b/,
    allow: (rel) => rel === 'platform/sg_crypto_bridge.dart',
    msg: 'FFI call outside the crypto bridge worker. FFI must run off the UI isolate.',
  },
  {
    id: 'sqlite',
    re: /^\s*import\s+['"]package:sqlite3\/|^\s*import\s+['"]package:drift\/native\.dart['"]|\bNativeDatabase\./,
    allow: (rel) => rel.startsWith('data/') || rel.startsWith('platform/'),
    msg: 'SQLite or native Drift access outside the data layer.',
  },
  {
    id: 'isolate',
    re: /\bIsolate\.(?:spawn|run|spawnUri)\s*\(/,
    allow: (rel) => rel.startsWith('data/') || rel.startsWith('platform/') || rel.startsWith('core/util/'),
    msg: 'Isolate work belongs in the worker pool under lib/data.',
  },
  {
    id: 'print',
    re: /(^|[^\w.])(?:print|debugPrint)\s*\(|\bdeveloper\.log\s*\(/,
    allow: (rel) => rel === 'core/logging/sg_log.dart',
    msg: 'Direct print or log call. Use the redacting logger SgLog.',
  },
];

function walk(dir, acc = []) {
  if (!fs.existsSync(dir)) return acc;
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, entry.name);
    if (entry.isDirectory()) walk(p, acc);
    else if (entry.name.endsWith('.dart') && !entry.name.endsWith('.g.dart')) acc.push(p);
  }
  return acc;
}

const problems = [];
for (const file of walk(libDir)) {
  const rel = path.relative(libDir, file).split(path.sep).join('/');
  const lines = fs.readFileSync(file, 'utf8').split('\n');
  lines.forEach((line, index) => {
    for (const rule of RULES) {
      if (rule.allow(rel)) continue;
      if (rule.re.test(line)) {
        problems.push(`${path.join(path.basename(libDir), rel)}:${index + 1} [${rule.id}] ${rule.msg}\n    ${line.trim().slice(0, 140)}`);
      }
    }
  });
}

if (problems.length) {
  console.error(`check-ui-isolate: ${problems.length} problem(s)\n` + problems.slice(0, 60).join('\n'));
  process.exit(1);
}
if (!flag('quiet')) console.log('check-ui-isolate: OK');
