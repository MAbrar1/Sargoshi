// @summary Tests the workflow checker: live workflow passes and broken YAML or command blocks are rejected.
// SG:ENG-05
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { validateWorkflow, checkWorkflowFile } from '../../../tools/check-workflows.mjs';

const root = path.resolve(import.meta.dirname, '..', '..', '..');
const liveWorkflow = fs.readFileSync(path.join(root, '.github', 'workflows', 'gate.yml'), 'utf8');

test('the committed gate workflow passes structural, action, path and bash checks', () => {
  assert.deepEqual(checkWorkflowFile('.github/workflows/gate.yml', root), []);
  assert.match(liveWorkflow, /node tools\/gate\.mjs/);
  assert.match(liveWorkflow, /flutter analyze --fatal-infos/);
  assert.match(liveWorkflow, /flutter test/);
  assert.match(liveWorkflow, /flutter build apk --debug/);
  assert.match(liveWorkflow, /node tools\/perf-gate\.mjs/);
});

function tempRoot() {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'sg-workflow-'));
  fs.mkdirSync(path.join(dir, 'tools'), { recursive: true });
  fs.writeFileSync(path.join(dir, 'tools', 'ok.mjs'), '');
  return dir;
}

test('tab indentation, duplicate keys and missing uses/run are rejected', () => {
  const badTab = 'name: gate\non: [push]\njobs:\n\tgate:\n\t\truns-on: ubuntu-latest\n';
  assert.match(validateWorkflow(badTab).join('\n'), /tabs are not allowed/);

  const duplicate = 'name: gate\nname: other\non: [push]\njobs: {}\n';
  assert.match(validateWorkflow(duplicate).join('\n'), /duplicate key "name"/);

  const step = 'name: gate\non: [push]\njobs:\n  gate:\n    runs-on: ubuntu-latest\n    steps:\n      - name: empty\n';
  assert.match(validateWorkflow(step, { root }).join('\n'), /exactly one of "uses" or "run"/);
});

test('a bash syntax error in a run block is caught', () => {
  const workflow = 'name: gate\non: [push]\njobs:\n  gate:\n    runs-on: ubuntu-latest\n    steps:\n      - run: |\n          if [ -f x ]; then\n            echo open\n';
  assert.match(validateWorkflow(workflow, { root }).join('\n'), /bash syntax error/);
});

test('missing local script paths, test globs and working directories are caught', () => {
  const workflow = [
    'name: gate',
    'on: [push]',
    'jobs:',
    '  gate:',
    '    runs-on: ubuntu-latest',
    '    steps:',
    '      - working-directory: apps/missing',
    '        run: |',
    '          node tools/missing.mjs',
    '          node --test infra/scripts/test/*.test.mjs',
    '          bash -n <<< "ok"',
    '',
  ].join('\n');
  const problems = validateWorkflow(workflow, { root: tempRoot() }).join('\n');
  assert.match(problems, /working-directory "apps\/missing" does not exist/);
  assert.match(problems, /missing path tools\/missing\.mjs/);
  assert.match(problems, /no files match infra\/scripts\/test\/\*\.test\.mjs/);
});

test('moving branch refs and unknown step keys are rejected', () => {
  const workflow = [
    'name: gate',
    'on: [push]',
    'jobs:',
    '  gate:',
    '    runs-on: ubuntu-latest',
    '    steps:',
    '      - uses: actions/checkout@main',
    '      - uses: not-a-ref',
    '',
  ].join('\n');
  const problems = validateWorkflow(workflow, { root }).join('\n');
  assert.match(problems, /must pin a release tag or SHA/);
  assert.match(problems, /must be owner\/repo@ref/);
});
