#!/usr/bin/env node
// Supply-chain check (Prompt B hard rule 7): every crates.io package in every Cargo.lock must
// have been published at least N days ago (default 14). Needs network access to crates.io.
//   node tools/check-dep-age.mjs [--days 14]
//   node tools/check-dep-age.mjs --fix     downgrade too-new crates to the newest compatible
//                                          release that is old enough (runs `cargo update --precise`)
import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import { ROOT, arg } from './lib.mjs';

const days = Number(arg('days') ?? 14);
const fix = process.argv.includes('--fix');
const UA = { 'User-Agent': 'sargoshi-build (supply-chain verification)' };
// The root workspace lockfile and the separate lockfile of the cargo-fuzz crate.
const LOCKS = [
  { lock: 'Cargo.lock', manifest: 'Cargo.toml' },
  { lock: 'core/fuzz/Cargo.lock', manifest: 'core/fuzz/Cargo.toml' },
].filter((l) => fs.existsSync(path.join(ROOT, l.lock)));
if (LOCKS.length === 0) { console.log('check-dep-age: no Cargo.lock yet, nothing to check'); process.exit(0); }

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const ageDays = (iso) => (Date.now() - Date.parse(iso)) / 86_400_000;
const parts = (v) => (v.match(/^(\d+)\.(\d+)\.(\d+)/) ?? []).slice(1, 4).map(Number);
const cmp = (a, b) => { const x = parts(a), y = parts(b); for (let i = 0; i < 3; i++) if (x[i] !== y[i]) return x[i] - y[i]; return 0; };
const compatible = (a, b) => { const x = parts(a), y = parts(b); return x[0] > 0 ? x[0] === y[0] : x[0] === y[0] && x[1] === y[1]; };

function readPackages(l) {
  const text = fs.readFileSync(path.join(ROOT, l.lock), 'utf8');
  return [...text.matchAll(/\[\[package\]\]\nname = "([^"]+)"\nversion = "([^"]+)"\n(?:source = "([^"]+)")?/g)]
    .filter((m) => m[3] && m[3].includes('crates.io')).map((m) => ({ name: m[1], version: m[2], l }));
}

const versionCache = new Map();
async function versionsOf(name) {
  if (!versionCache.has(name)) {
    const res = await fetch(`https://crates.io/api/v1/crates/${name}`, { headers: UA });
    versionCache.set(name, res.ok ? (await res.json()).versions : null);
    await sleep(200);
  }
  return versionCache.get(name);
}

async function scan() {
  const seen = new Set();
  const all = [];
  const bad = [];
  for (const l of LOCKS) {
    for (const p of readPackages(l)) {
      const key = `${p.name}@${p.version}`;
      if (!seen.has(key)) { seen.add(key); all.push(p); }
      const versions = await versionsOf(p.name);
      const found = versions?.find((v) => v.num === p.version);
      if (!found) { bad.push({ ...p, why: 'release date could not be verified' }); continue; }
      const age = ageDays(found.created_at);
      if (age < days) bad.push({ ...p, why: `published ${found.created_at.slice(0, 10)} (${age.toFixed(1)} days old, minimum ${days})` });
    }
  }
  return { count: all.length, bad };
}

let { count, bad } = await scan();
if (fix && bad.length) {
  for (let round = 1; round <= 8 && bad.length; round++) {
    for (const p of bad) {
      const versions = (await versionsOf(p.name)) ?? [];
      const candidates = versions
        .filter((v) => !v.yanked && !v.num.includes('-') && compatible(v.num, p.version) && cmp(v.num, p.version) < 0 && ageDays(v.created_at) >= days)
        .sort((a, b) => cmp(a.num, b.num));
      const target = candidates.at(-1)?.num;
      if (!target) { console.error(`check-dep-age: no older compatible release of ${p.name} ${p.version}`); continue; }
      try {
        execFileSync('cargo', ['update', '--manifest-path', path.join(ROOT, p.l.manifest), '-p', `${p.name}@${p.version}`, '--precise', target], { stdio: 'pipe' });
        console.log(`check-dep-age --fix: ${p.name} ${p.version} -> ${target} (${p.l.lock})`);
      } catch (e) {
        console.error(`check-dep-age --fix: cargo update failed for ${p.name} ${p.version}: ${String(e.stderr ?? e.message).trim().split('\n').pop()}`);
      }
    }
    ({ count, bad } = await scan());
  }
}
if (bad.length) {
  console.error(`check-dep-age: ${bad.length} problem(s)\n` + bad.map((b) => `${b.name} ${b.version}: ${b.why}`).join('\n') + '\nFix: node tools/check-dep-age.mjs --fix');
  process.exit(1);
}
console.log(`check-dep-age: OK (${count} crates, all at least ${days} days old)`);
