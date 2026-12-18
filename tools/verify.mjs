#!/usr/bin/env node
// Evidence log. Runs a command, records its real exit code and output tail in VERIFICATION.md.
//   node tools/verify.mjs run --slice P01-S02 -- node tools/gate.mjs
//   node tools/verify.mjs note --slice P01-S02 --text "Device run on Pixel 6a: vault leak vectors PASS"
//   node tools/verify.mjs check      every DONE slice needs a PASS entry that ran the gate
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { spawnSync } from 'node:child_process';
import { ROOT, arg, today, readSequence, readStatus, TERMINAL } from './lib.mjs';

const F = path.join(ROOT, 'VERIFICATION.md');
const MARK = '<!-- LOG -->';
const cmd = process.argv[2];
const read = () => (fs.existsSync(F) ? fs.readFileSync(F, 'utf8') : '');
const append = (row) => { const t = read(); fs.writeFileSync(F, t.includes(MARK) ? t.replace(MARK, MARK + '\n' + row) : t + '\n' + row + '\n'); };
const clean = (s) => String(s).replace(/\|/g, '/').replace(/\s+/g, ' ').trim();

if (cmd === 'run') {
  const slice = arg('slice'); const i = process.argv.indexOf('--');
  if (!slice || i < 0) { console.error('usage: verify.mjs run --slice ID -- <command...>'); process.exit(2); }
  const [c, ...a] = process.argv.slice(i + 1); const dashIdx = i;
  const r = spawnSync(c, a, { cwd: ROOT, encoding: 'utf8', shell: process.platform === 'win32', maxBuffer: 1 << 26 });
  const out = (r.stdout || '') + (r.stderr || ''); process.stdout.write(out);
  const tail = out.trim().split('\n').slice(-3).join(' / ');
  const hash = crypto.createHash('sha256').update(out).digest('hex').slice(0, 10);
  append(`| ${today()} | ${slice} | \`${clean(process.argv.slice(i + 1).join(' '))}\` | ${r.status === 0 ? 'PASS' : 'FAIL'} | ${arg('ids') ? 'ids: ' + clean(arg('ids')) + '. ' : ''}${clean(tail).slice(0, 140)} (out#${hash}) |`);
  process.exit(r.status ?? 1);
} else if (cmd === 'note') {
  append(`| ${today()} | ${arg('slice', '-')} | note | INFO | ${clean(arg('text', ''))} |`);
} else if (cmd === 'check') {
  const st = new Map(readStatus().map((r) => [r.id, r])); const log = read(); const bad = [];
  for (const s of readSequence()) {
    const rows = s.ids.map((x) => st.get(x)).filter(Boolean);
    if (rows.length && rows.every((r) => TERMINAL.has(r.status)) && !new RegExp(`\\| ${s.slice} \\|[^\\n]*gate\\.mjs[^\\n]*\\| PASS \\|`).test(log)) bad.push(`${s.slice}: all rows terminal but VERIFICATION.md has no PASS gate run for it`);
  }
  if (bad.length) { console.error('verify: ' + bad.length + ' problem(s)\n' + bad.slice(0, 40).join('\n')); process.exit(1); }
  console.log('verify: OK');
} else { console.error('usage: verify.mjs run|note|check'); process.exit(2); }
