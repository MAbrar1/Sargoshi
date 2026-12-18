#!/usr/bin/env node
// Print one blueprint section without reading the whole file.
//   node tools/section.mjs 07 7.3        section file starting with "07", heading starting with "7.3"
//   node tools/section.mjs 06 6.2        design colour system
//   node tools/section.mjs 08            the whole file 08-*.md
//   node tools/section.mjs --list 07     list headings in a file
import fs from 'node:fs';
import path from 'node:path';
import { ROOT } from './lib.mjs';

const dir = path.join(ROOT, 'docs', 'blueprint', 'sections');
const args = process.argv.slice(2);
const list = args[0] === '--list'; if (list) args.shift();
let [prefix, head] = args;
let anchor = null;
if (prefix && prefix.includes('#')) { [prefix, anchor] = prefix.split('#'); }
if (prefix) prefix = prefix.replace(/\.md$/, '');
if (!prefix) { console.error('usage: section.mjs [--list] <file prefix e.g. 07> [heading prefix e.g. 7.3]'); process.exit(2); }
const file = fs.readdirSync(dir).find((n) => n.startsWith(prefix) && n.endsWith('.md'));
if (!file) { console.error('no section file starts with ' + prefix); process.exit(1); }
const lines = fs.readFileSync(path.join(dir, file), 'utf8').split('\n');
const heads = []; let fence = false;
lines.forEach((l, i) => { if (/^```/.test(l)) fence = !fence; const m = !fence && l.match(/^(#{2,4}) (.*)/); if (m) heads.push({ i, level: m[1].length, title: m[2] }); });
if (list) { heads.forEach((h) => console.log('  '.repeat(h.level - 2) + h.title)); process.exit(0); }
if (!head && anchor) { const a = anchor.toLowerCase(); const j = heads.findIndex((h) => h.title.toLowerCase().includes(a)); if (j >= 0) head = heads[j].title; }
if (!head) { console.log(lines.join('\n')); process.exit(0); }
const k = heads.findIndex((h) => h.title.startsWith(head));
if (k < 0) { console.error(`heading "${head}" not found in ${file}. Try: node tools/section.mjs --list ${prefix}`); process.exit(1); }
const end = heads.slice(k + 1).find((h) => h.level <= heads[k].level);
console.log(lines.slice(heads[k].i, end ? end.i : lines.length).join('\n'));
