// @summary Tests the fuzz target checker: live tree passes and broken targets, bins or corpus are rejected (SG:ENG-16).
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { FUZZ_TARGETS, inspectFuzzTree } from '../../../tools/check-fuzz.mjs';

const root = path.resolve(import.meta.dirname, '..', '..', '..');

function makeTree() {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'sg-fuzz-'));
  const fuzz = path.join(dir, 'core', 'fuzz');
  fs.mkdirSync(path.join(fuzz, 'fuzz_targets'), { recursive: true });
  const bins = FUZZ_TARGETS.map((t) => {
    const source = `//! @summary test\n#![no_main]\nuse libfuzzer_sys::fuzz_target;\nfuzz_target!(|data: &[u8]| { let _ = ${t.parser}data); });\n`;
    fs.writeFileSync(path.join(fuzz, 'fuzz_targets', `${t.name}.rs`), source);
    fs.mkdirSync(path.join(fuzz, 'corpus', t.name), { recursive: true });
    fs.writeFileSync(path.join(fuzz, 'corpus', t.name, 'seed-0'), 'seed');
    return `[[bin]]\nname = "${t.name}"\npath = "fuzz_targets/${t.name}.rs"\ntest = false\ndoc = false\nbench = false\n`;
  }).join('\n');
  const manifest = `[package]\nname = "sg-proto-fuzz"\nversion = "0.1.0"\nedition = "2024"\npublish = false\n\n[workspace]\n\n[dependencies]\nlibfuzzer-sys = "=0.4.13"\nsg-proto = { path = "../crates/sg-proto" }\n\n${bins}`;
  fs.writeFileSync(path.join(fuzz, 'Cargo.toml'), manifest);
  return { dir, fuzz };
}

test('the live fuzz crate layout, targets and corpus pass inspection', () => {
  assert.deepEqual(inspectFuzzTree(root), []);
});

test('a missing target or parser call is rejected', () => {
  const { dir, fuzz } = makeTree();
  fs.rmSync(path.join(fuzz, 'fuzz_targets', 'envelope_decode.rs'));
  assert.match(inspectFuzzTree(dir).join('\n'), /missing fuzz target core\/fuzz\/fuzz_targets\/envelope_decode\.rs/);
  const { dir: dir2, fuzz: fuzz2 } = makeTree();
  fs.writeFileSync(path.join(fuzz2, 'fuzz_targets', 'bundle_decode.rs'), '#![no_main]\nuse libfuzzer_sys::fuzz_target;\nfuzz_target!(|data: &[u8]| { let _ = data; });\n');
  assert.match(inspectFuzzTree(dir2).join('\n'), /must call bundle_decode\(/);
});

test('an empty corpus or mismatched bin name is rejected', () => {
  const { dir, fuzz } = makeTree();
  fs.rmSync(path.join(fuzz, 'corpus', 'safety_qr_decode', 'seed-0'));
  assert.match(inspectFuzzTree(dir).join('\n'), /missing or empty seed corpus core\/fuzz\/corpus\/safety_qr_decode/);
  const { dir: dir2, fuzz: fuzz2 } = makeTree();
  const manifest = fs.readFileSync(path.join(fuzz2, 'Cargo.toml'), 'utf8').replace('name = "vault_blob_decode"', 'name = "vault_decode"');
  fs.writeFileSync(path.join(fuzz2, 'Cargo.toml'), manifest);
  assert.match(inspectFuzzTree(dir2).join('\n'), /\[\[bin\]\] names/);
});

test('missing workspace declaration or unpinned libfuzzer-sys is rejected', () => {
  const { dir, fuzz } = makeTree();
  fs.writeFileSync(path.join(fuzz, 'Cargo.toml'), fs.readFileSync(path.join(fuzz, 'Cargo.toml'), 'utf8').replace('[workspace]', '').replace('=0.4.13', '0.4.13'));
  const problems = inspectFuzzTree(dir).join('\n');
  assert.match(problems, /must declare its own empty \[workspace\]/);
  assert.match(problems, /libfuzzer-sys must be pinned to =0\.4\.13/);
});
