#!/usr/bin/env node
// @summary Checks the cargo-fuzz crate layout, targets and corpus, then compiles all fuzz targets with cargo check (SG:ENG-16).
import fs from 'node:fs';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { ROOT } from './lib.mjs';

export const FUZZ_TARGETS = [
  { name: 'bundle_decode', parser: 'bundle_decode(' },
  { name: 'initial_message_split', parser: 'initial_message_split(' },
  { name: 'envelope_decode', parser: 'envelope_decode(' },
  { name: 'safety_qr_decode', parser: 'safety_qr_decode(' },
  { name: 'vault_blob_decode', parser: 'VaultKdfBlob::decode(' },
  { name: 'ratchet_state_decode', parser: 'RatchetState::deserialize(' },
];

export const FUZZ_ROOT = 'core/fuzz';

function readText(file) {
  try { return fs.readFileSync(file, 'utf8'); } catch { return null; }
}

function parseBins(manifest) {
  const bins = [];
  const sections = manifest.split(/^\[\[bin\]\]\s*$/m).slice(1);
  for (const section of sections) {
    const body = section.split(/^\[/m)[0];
    const name = body.match(/^\s*name\s*=\s*"([^"]+)"/m)?.[1];
    const binPath = body.match(/^\s*path\s*=\s*"([^"]+)"/m)?.[1];
    if (name && binPath) bins.push({ name, path: binPath });
  }
  return bins;
}

export function inspectFuzzTree(root = ROOT) {
  const problems = [];
  const dir = path.join(root, FUZZ_ROOT);
  const manifest = readText(path.join(dir, 'Cargo.toml'));
  if (manifest === null) return [`missing ${FUZZ_ROOT}/Cargo.toml`];
  if (!/^\s*name\s*=\s*"sg-proto-fuzz"/m.test(manifest)) problems.push(`${FUZZ_ROOT}/Cargo.toml: package name must be sg-proto-fuzz`);
  if (!/^\s*\[workspace\]\s*$/m.test(manifest)) problems.push(`${FUZZ_ROOT}/Cargo.toml: must declare its own empty [workspace]`);
  if (!/libfuzzer-sys\s*=\s*"=0\.4\.13"/.test(manifest)) problems.push(`${FUZZ_ROOT}/Cargo.toml: libfuzzer-sys must be pinned to =0.4.13`);
  const bins = parseBins(manifest);
  const expectedNames = FUZZ_TARGETS.map((t) => t.name).sort();
  const actualNames = bins.map((b) => b.name).sort();
  if (JSON.stringify(actualNames) !== JSON.stringify(expectedNames)) {
    problems.push(`${FUZZ_ROOT}/Cargo.toml: [[bin]] names ${JSON.stringify(actualNames)} do not match ${JSON.stringify(expectedNames)}`);
  }
  for (const target of FUZZ_TARGETS) {
    const bin = bins.find((b) => b.name === target.name);
    if (!bin) {
      problems.push(`${FUZZ_ROOT}/Cargo.toml: missing [[bin]] ${target.name}`);
      continue;
    }
    const expectedPath = `fuzz_targets/${target.name}.rs`;
    if (bin.path !== expectedPath) problems.push(`${FUZZ_ROOT}/Cargo.toml: ${target.name} path must be ${expectedPath}`);
    const source = readText(path.join(dir, bin.path));
    if (source === null) {
      problems.push(`missing fuzz target ${FUZZ_ROOT}/${bin.path}`);
    } else {
      if (!source.includes('libfuzzer_sys::fuzz_target')) problems.push(`${FUZZ_ROOT}/${bin.path}: must use libfuzzer_sys::fuzz_target`);
      if (!source.includes(target.parser)) problems.push(`${FUZZ_ROOT}/${bin.path}: must call ${target.parser}`);
    }
    const corpus = path.join(dir, 'corpus', target.name);
    let entries = [];
    try { entries = fs.readdirSync(corpus).filter((n) => fs.statSync(path.join(corpus, n)).isFile() && fs.statSync(path.join(corpus, n)).size > 0); } catch { entries = []; }
    if (entries.length === 0) problems.push(`missing or empty seed corpus ${FUZZ_ROOT}/corpus/${target.name}`);
  }
  return problems;
}

export function runFuzzCargoCheck(root = ROOT) {
  const result = spawnSync(
    'cargo',
    ['check', '--manifest-path', path.join(FUZZ_ROOT, 'Cargo.toml'), '--locked', '--bins'],
    {
      cwd: root,
      stdio: 'inherit',
      env: { ...process.env, CARGO_TARGET_DIR: path.join(root, 'target', 'fuzz-check') },
      shell: process.platform === 'win32',
    },
  );
  if (result.error) return { ok: false, message: result.error.message };
  return { ok: result.status === 0, message: result.status === 0 ? '' : `cargo check exited with ${result.status}` };
}

export function checkFuzz(root = ROOT) {
  const problems = inspectFuzzTree(root);
  if (problems.length > 0) return { ok: false, problems };
  const cargo = runFuzzCargoCheck(root);
  if (!cargo.ok) problems.push(`fuzz targets: ${cargo.message}`);
  return { ok: problems.length === 0, problems };
}

const invokedDirectly = process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url);
if (invokedDirectly) {
  const result = checkFuzz(ROOT);
  if (!result.ok) {
    console.error('check-fuzz: FAIL');
    for (const problem of result.problems) console.error(`  ${problem}`);
    process.exit(1);
  }
  console.log(`check-fuzz: OK (${FUZZ_TARGETS.length} targets compile with locked dependencies)`);
}
