// @summary Tests for the UI-isolate lint: the real app tree passes and a deliberate blocking call fails.
// SG:ENG-30 — the lint blocks sync IO, FFI, sqlite, isolates and print calls on the UI isolate.
// SG:PRF-02 — a deliberate blocking call is rejected by the lint.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';

const ROOT = path.resolve(import.meta.dirname, '..', '..', '..');
const LINT = path.join(ROOT, 'tools', 'check-ui-isolate.mjs');

function run(lib) {
  return spawnSync(process.execPath, [LINT, '--lib', lib], { cwd: ROOT, encoding: 'utf8' });
}

function fixture(files) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'sg-ui-lint-'));
  for (const [name, content] of Object.entries(files)) {
    const p = path.join(dir, name);
    fs.mkdirSync(path.dirname(p), { recursive: true });
    fs.writeFileSync(p, content);
  }
  return dir;
}

test('the mobile app tree passes the UI-isolate lint', () => {
  const r = run(path.join(ROOT, 'apps', 'mobile', 'lib'));
  assert.equal(r.status, 0, r.stderr + r.stdout);
  assert.match(r.stdout, /check-ui-isolate: OK/);
});

test('a deliberate blocking call in a widget fails the lint', () => {
  const dir = fixture({
    'features/chat/chat_screen.dart': "import 'dart:io';\nvoid load() { File('x').readAsStringSync(); }\n",
  });
  try {
    const r = run(dir);
    assert.equal(r.status, 1);
    assert.match(r.stderr, /\[sync-io\]/);
    assert.match(r.stderr, /\[dart-io\]/);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
});

test('FFI, sqlite, isolate and print calls outside their layers fail', () => {
  const dir = fixture({
    'shared/widget.dart': "import 'dart:ffi';\nvoid f() { print('x'); }\n",
    'core/state.dart': "void f() { NativeDatabase.createInBackground(null); }\n",
    'features/page.dart': "void f() { Isolate.run(() => 1); }\n",
  });
  try {
    const r = run(dir);
    assert.equal(r.status, 1);
    assert.match(r.stderr, /\[ffi\]/);
    assert.match(r.stderr, /\[print\]/);
    assert.match(r.stderr, /\[sqlite\]/);
    assert.match(r.stderr, /\[isolate\]/);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
});

test('data and platform layers may use dart:io and isolates', () => {
  const dir = fixture({
    'data/worker.dart': "import 'dart:io';\nvoid f() { File('x').existsSync(); Isolate.run(() => 1); }\n",
    'core/logging/sg_log.dart': "void f() { developer.log('ok'); }\n",
  });
  try {
    const r = run(dir);
    assert.equal(r.status, 0, r.stderr);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
});
