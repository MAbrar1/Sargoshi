// @summary Tests the design-token generator: validation failures and no drift from the blueprint JSON.
// SG:ENG-03
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { generate, validate } from '../../../tools/gen-tokens.mjs';

const root = path.resolve(import.meta.dirname, '..', '..', '..');
const sourcePath = path.join(root, 'docs', 'blueprint', 'design-tokens.json');
const outputPath = path.join(root, 'apps', 'mobile', 'lib', 'core', 'theme', 'generated', 'sargoshi_tokens.g.dart');
const source = () => JSON.parse(fs.readFileSync(sourcePath, 'utf8'));

test('valid blueprint tokens generate the committed Dart file', () => {
  assert.equal(generate(source()), fs.readFileSync(outputPath, 'utf8'));
});

test('a theme missing one colour token is rejected with the token name', () => {
  const tokens = source();
  delete tokens.themes.dusk.onVault;
  assert.throws(() => validate(tokens), /theme "dusk" is missing tokens: onVault/);
});

test('an accent missing a theme colour is rejected with the theme name', () => {
  const tokens = source();
  delete tokens.accents.dawn.parchment;
  assert.throws(() => validate(tokens), /accent "dawn" is missing theme colours: parchment/);
});

test('invalid theme scheme and empty radii are rejected', () => {
  const badScheme = source();
  badScheme.themes.dusk.scheme = 'sepia';
  assert.throws(() => validate(badScheme), /themes? .*scheme must be dark or light|theme "dusk".scheme must be dark or light/);
  const noRadii = source();
  noRadii.radius = {};
  assert.throws(() => validate(noRadii), /no radius tokens/);
});

test('opacity tokens must be numbers between 0 and 1, and are required', () => {
  const noOpacity = source();
  delete noOpacity.opacity;
  assert.throws(() => validate(noOpacity), /no opacity tokens/);
  const badNumber = source();
  badNumber.opacity.pressed = 'light';
  assert.throws(() => validate(badNumber), /opacity\.pressed must be a finite number/);
  const outOfRange = source();
  outOfRange.opacity.pressed = 1.4;
  assert.throws(() => validate(outOfRange), /opacity\.pressed must be between 0 and 1/);
});

test('component tokens must be valid numbers or lists, and are required', () => {
  const noComponent = source();
  delete noComponent.component;
  assert.throws(() => validate(noComponent), /no component tokens/);
  const badNumber = source();
  badNumber.component.badgeHeight = 'tall';
  assert.throws(() => validate(badNumber), /component.badgeHeight must be a finite number/);
  const badList = source();
  badList.component.avatarSizes = [];
  assert.throws(() => validate(badList), /component.avatarSizes must not be empty/);
});
