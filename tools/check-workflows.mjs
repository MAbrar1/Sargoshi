#!/usr/bin/env node
// @summary Validates GitHub Actions workflow YAML structure, action references, working directories, bash syntax and local command paths.
// No external dependencies: parses the strict YAML subset used by .github/workflows/*.yml and fails on anything it does not understand.
import fs from 'node:fs';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { ROOT, rel } from './lib.mjs';

const fail = (message) => { throw new Error(message); };

function unquote(value) {
  const s = value.trim();
  if ((s.startsWith("'") && s.endsWith("'")) || (s.startsWith('"') && s.endsWith('"'))) return s.slice(1, -1);
  return s;
}

function parseScalar(raw) {
  const s = raw.trim();
  if (s === '') return '';
  if (s.startsWith('[') && s.endsWith(']')) {
    const inner = s.slice(1, -1).trim();
    if (!inner) return [];
    const items = [];
    let current = '';
    let quote = null;
    for (const ch of inner) {
      if (quote) {
        if (ch === quote) quote = null;
        else current += ch;
      } else if (ch === "'" || ch === '"') {
        quote = ch;
      } else if (ch === ',') {
        items.push(parseScalar(current));
        current = '';
      } else {
        current += ch;
      }
    }
    if (quote) fail(`unterminated quote in inline list: ${raw}`);
    items.push(parseScalar(current));
    return items;
  }
  if (s === 'true') return true;
  if (s === 'false') return false;
  if (s === 'null' || s === '~') return null;
  if (/^-?\d+(\.\d+)?$/.test(s)) return Number(s);
  return unquote(s);
}

function splitKey(content, lineNo) {
  let quote = null;
  for (let i = 0; i < content.length; i++) {
    const ch = content[i];
    if (quote) {
      if (ch === quote) quote = null;
    } else if (ch === "'" || ch === '"') {
      quote = ch;
    } else if (ch === ':' && (i === content.length - 1 || /\s/.test(content[i + 1]))) {
      const key = unquote(content.slice(0, i));
      if (!key) fail(`line ${lineNo}: empty mapping key`);
      return { key, rest: content.slice(i + 1).trim() };
    }
  }
  return null;
}

export function parseYaml(text) {
  if (text.includes('\t')) {
    const lineNo = text.split('\n').findIndex((l) => l.includes('\t')) + 1;
    fail(`line ${lineNo}: tabs are not allowed in workflow YAML`);
  }
  const raw = text.split(/\r?\n/);
  const lines = raw.map((content, index) => ({ content, indent: content.match(/^ */)[0].length, lineNo: index + 1 }));
  let pos = 0;
  const skip = () => {
    while (pos < lines.length && (lines[pos].content.trim() === '' || lines[pos].content.trim().startsWith('#'))) pos++;
  };
  const nextIndent = () => { skip(); return pos < lines.length ? lines[pos].indent : -1; };
  const expectIndent = (min, lineNo) => {
    const ind = nextIndent();
    if (ind < min) fail(`line ${lineNo}: expected an indented block`);
    return ind;
  };

  function readBlockScalar(parentIndent, style) {
    const collected = [];
    let blockIndent = -1;
    while (pos < lines.length) {
      const line = lines[pos];
      if (line.content.trim() === '') { collected.push(''); pos++; continue; }
      if (line.indent <= parentIndent) break;
      if (blockIndent === -1) blockIndent = line.indent;
      collected.push(line.content.slice(Math.min(blockIndent, line.indent)));
      pos++;
    }
    while (collected.length && collected[collected.length - 1] === '') collected.pop();
    if (style.startsWith('>')) return collected.join(' ').replace(/ +/g, ' ').trim();
    return collected.join('\n') + (style.endsWith('-') ? '' : '\n');
  }

  function parseBlock(minIndent) {
    const ind = nextIndent();
    if (ind < minIndent) fail(`line ${lines[pos]?.lineNo ?? lines.length}: expected a value`);
    const content = lines[pos].content.trim();
    if (content === '-' || content.startsWith('- ')) return parseSequence(ind);
    return parseMapping(ind);
  }

  function parseSequence(indent) {
    const out = [];
    while (true) {
      skip();
      if (pos >= lines.length) break;
      const line = lines[pos];
      if (line.indent !== indent) {
        if (line.indent < indent) break;
        fail(`line ${line.lineNo}: unexpected indentation in sequence`);
      }
      const trimmed = line.content.trim();
      if (!(trimmed === '-' || trimmed.startsWith('- '))) break;
      const rest = trimmed.slice(1).trim();
      pos++;
      if (rest === '') {
        out.push(parseBlock(indent + 1));
        continue;
      }
      if (rest.startsWith('|') || rest.startsWith('>')) {
        out.push(readBlockScalar(indent, rest));
        continue;
      }
      const pair = splitKey(rest, line.lineNo);
      if (!pair) {
        out.push(parseScalar(rest));
        continue;
      }
      const obj = {};
      if (pair.rest === '') {
        obj[pair.key] = parseBlock(indent + 1);
      } else if (pair.rest.startsWith('|') || pair.rest.startsWith('>')) {
        obj[pair.key] = readBlockScalar(indent, pair.rest);
      } else {
        obj[pair.key] = parseScalar(pair.rest);
      }
      const childIndent = nextIndent();
      if (childIndent > indent) {
        const more = parseMapping(childIndent);
        for (const [k, v] of Object.entries(more)) {
          if (k in obj) fail(`line ${line.lineNo}: duplicate key "${k}" in sequence item`);
          obj[k] = v;
        }
      }
      out.push(obj);
    }
    return out;
  }

  function parseMapping(indent) {
    const out = {};
    while (true) {
      skip();
      if (pos >= lines.length) break;
      const line = lines[pos];
      if (line.indent < indent) break;
      if (line.indent > indent) fail(`line ${line.lineNo}: unexpected indentation`);
      const trimmed = line.content.trim();
      if (trimmed === '-' || trimmed.startsWith('- ')) break;
      const pair = splitKey(trimmed, line.lineNo);
      if (!pair) fail(`line ${line.lineNo}: expected "key: value"`);
      if (pair.key in out) fail(`line ${line.lineNo}: duplicate key "${pair.key}"`);
      pos++;
      if (pair.rest === '') {
        if (nextIndent() > indent) out[pair.key] = parseBlock(indent + 1);
        else out[pair.key] = null;
      } else if (pair.rest.startsWith('|') || pair.rest.startsWith('>')) {
        out[pair.key] = readBlockScalar(indent, pair.rest);
      } else {
        out[pair.key] = parseScalar(pair.rest);
      }
    }
    return out;
  }

  skip();
  if (pos >= lines.length) fail('workflow is empty');
  if (lines[pos].indent !== 0) fail(`line ${lines[pos].lineNo}: top-level keys must not be indented`);
  const doc = parseMapping(0);
  skip();
  if (pos < lines.length) fail(`line ${lines[pos].lineNo}: could not parse the rest of the workflow`);
  return doc;
}

function checkCommandPath(arg, root, problems, where, line) {
  if (/[*?]/.test(arg)) {
    const dir = path.resolve(root, path.dirname(arg));
    const pattern = new RegExp('^' + path.basename(arg).replace(/[.+^${}()|[\]\\]/g, '\\$&').replace(/\*/g, '.*').replace(/\?/g, '.') + '$');
    if (!fs.existsSync(dir) || !fs.readdirSync(dir).some((name) => pattern.test(name))) {
      problems.push(`${where}: no files match ${arg}`);
    }
    return;
  }
  if (arg.startsWith('-') || arg.includes('${') || arg.includes('$(')) return;
  const full = path.resolve(root, arg);
  if (!fs.existsSync(full)) problems.push(`${where}: missing path ${arg}${line ? ` (${line.trim().slice(0, 100)})` : ''}`);
}

export function validateWorkflow(text, { root = ROOT, file = '.github/workflows/gate.yml' } = {}) {
  const problems = [];
  let doc;
  try {
    doc = parseYaml(text);
  } catch (err) {
    return [`${file}: ${err.message}`];
  }
  if (!doc || typeof doc !== 'object' || Array.isArray(doc)) return [`${file}: workflow must be a mapping`];
  if (typeof doc.name !== 'string' || !doc.name.trim()) problems.push(`${file}: missing workflow name`);
  if (!('on' in doc)) problems.push(`${file}: missing "on" trigger`);
  if (!doc.jobs || typeof doc.jobs !== 'object' || Array.isArray(doc.jobs) || Object.keys(doc.jobs).length === 0) {
    problems.push(`${file}: jobs must be a non-empty mapping`);
    return problems;
  }
  for (const [jobName, job] of Object.entries(doc.jobs)) {
    const where = `${file} job "${jobName}"`;
    if (!job || typeof job !== 'object' || Array.isArray(job)) { problems.push(`${where}: job must be a mapping`); continue; }
    if (typeof job['runs-on'] !== 'string' || !job['runs-on']) problems.push(`${where}: missing runs-on`);
    if (!Array.isArray(job.steps) || job.steps.length === 0) { problems.push(`${where}: steps must be a non-empty list`); continue; }
    job.steps.forEach((step, index) => {
      const sw = `${where} step ${index + 1}`;
      if (!step || typeof step !== 'object' || Array.isArray(step)) { problems.push(`${sw}: step must be a mapping`); return; }
      const hasUses = typeof step.uses === 'string' && step.uses.trim() !== '';
      const hasRun = typeof step.run === 'string' && step.run.trim() !== '';
      if (hasUses === hasRun) problems.push(`${sw}: step needs exactly one of "uses" or "run"`);
      if (step.uses !== undefined && !hasUses) problems.push(`${sw}: uses must be a non-empty string`);
      if (step.run !== undefined && !hasRun) problems.push(`${sw}: run must be a non-empty string`);
      if (hasUses) {
        const ref = step.uses;
        if (ref.startsWith('./')) {
          if (!fs.existsSync(path.resolve(root, ref))) problems.push(`${sw}: local action ${ref} does not exist`);
        } else {
          if (!/^[\w.-]+\/[\w.-]+@[^/\s]+$/.test(ref)) problems.push(`${sw}: action reference "${ref}" must be owner/repo@ref`);
          if (/@(main|master|HEAD)$/.test(ref)) problems.push(`${sw}: action "${ref}" must pin a release tag or SHA, not a moving branch`);
        }
      }
      if (step.with !== undefined && (typeof step.with !== 'object' || step.with === null || Array.isArray(step.with))) {
        problems.push(`${sw}: with must be a mapping`);
      }
      if (step['working-directory'] !== undefined) {
        const wd = step['working-directory'];
        if (typeof wd !== 'string' || !fs.existsSync(path.resolve(root, wd))) {
          problems.push(`${sw}: working-directory "${wd}" does not exist`);
        }
      }
      if (hasRun) {
        const bash = spawnSync('bash', ['-n'], { input: step.run, encoding: 'utf8' });
        if (bash.status !== 0) problems.push(`${sw}: run block has a bash syntax error: ${(bash.stderr || '').trim().split('\n')[0]}`);
        for (const line of step.run.split('\n')) {
          for (const m of line.matchAll(/\bnode\s+([^\s;|&]+)/g)) {
            const arg = m[1].replace(/^['"]|['"]$/g, '');
            if (arg === '--test') {
              const testArg = line.slice((m.index ?? 0) + m[0].length).trim().split(/\s+/)[0];
              if (testArg) checkCommandPath(testArg, root, problems, sw, line);
            } else {
              checkCommandPath(arg, root, problems, sw, line);
            }
          }
        }
      }
    });
  }
  return problems;
}

export function checkWorkflowFile(file, root = ROOT) {
  const full = path.resolve(root, file);
  const text = fs.readFileSync(full, 'utf8');
  return validateWorkflow(text, { root, file: rel(full) });
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try {
    const dir = path.join(ROOT, '.github', 'workflows');
    const files = fs.existsSync(dir) ? fs.readdirSync(dir).filter((n) => /\.ya?ml$/.test(n)) : [];
    if (!files.length) fail('no workflow files in .github/workflows');
    const problems = files.flatMap((name) => checkWorkflowFile(path.join('.github', 'workflows', name)));
    if (problems.length) {
      console.error(`check-workflows: ${problems.length} problem(s)\n` + problems.join('\n'));
      process.exit(1);
    }
    console.log(`check-workflows: OK (${files.length} workflow file(s))`);
  } catch (err) {
    console.error(`check-workflows: ERROR ${err.message}`);
    process.exit(1);
  }
}
