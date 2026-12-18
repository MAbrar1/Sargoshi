#!/usr/bin/env node
// Proves the prompt pack is complete: every ledger row is owned by exactly one slice, every slice file exists and lists the same ids.
import fs from 'node:fs';
import path from 'node:path';
import { PROMPTS, specItems, readSequence, phaseIndex } from './lib.mjs';

const problems = []; const seq = readSequence();
if (!seq.length) { console.error('prompts/SEQUENCE.csv missing'); process.exit(1); }
const owner = new Map(); const names = new Set(); let last = -1;
for (const s of seq) {
  if (names.has(s.slice)) problems.push(`duplicate slice ${s.slice}`); names.add(s.slice);
  if (phaseIndex(s.phase) < last) problems.push(`${s.slice}: phase order goes backwards`); last = Math.max(last, phaseIndex(s.phase));
  const f = path.join(PROMPTS, s.folder, s.file);
  if (!fs.existsSync(f)) { problems.push(`${s.slice}: file missing ${s.folder}/${s.file}`); continue; }
  const txt = fs.readFileSync(f, 'utf8');
  const m = txt.match(/^ids: (.*)$/m); const inFile = m ? m[1].split(' ').filter(Boolean) : [];
  if (inFile.join(' ') !== s.ids.join(' ')) problems.push(`${s.slice}: ids in file differ from SEQUENCE.csv`);
  if (txt.length > 9000) problems.push(`${s.slice}: prompt is ${txt.length} bytes, split it (max 9000)`);
  for (const id of s.ids) { if (owner.has(id)) problems.push(`${id} owned twice: ${owner.get(id)} and ${s.slice}`); owner.set(id, s.slice); }
  for (const d of (s.depends || '').split(' ').filter(Boolean)) if (!names.has(d)) problems.push(`${s.slice}: depends on unknown or later slice ${d}`);
}
for (const it of specItems()) if (!owner.has(it.id)) problems.push(`${it.id} (${it.kind}) is owned by no slice`);
for (const id of owner.keys()) if (!specItems().some((x) => x.id === id)) problems.push(`${id} in a slice but not in spec-data`);
if (problems.length) { console.error(`check-prompts: ${problems.length} problem(s)\n` + problems.slice(0, 50).join('\n')); process.exit(1); }
console.log(`check-prompts: OK (${seq.length} slices own ${owner.size} ledger rows, each exactly once)`);
