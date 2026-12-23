#!/usr/bin/env node
// Offline Ed25519 signer for the Sargoshi update manifest and bridge list.
// The private key stays on the signing machine; only JSON files and the public
// key are copied to the gateway host. Usage:
//   node tools/sign-updates.mjs keygen --out <seed.hex>
//   node tools/sign-updates.mjs public-key <seed.hex>
//   node tools/sign-updates.mjs sign-manifest <unsigned.json> <seed.hex> [out.json]
//   node tools/sign-updates.mjs sign-bridges <unsigned.json> <seed.hex> [out.json]
import crypto from 'node:crypto';
import fs from 'node:fs';

const DER_PREFIX = Buffer.from('302e020100300506032b657004220420', 'hex');

function fail(message) {
  console.error(`sign-updates: ${message}`);
  process.exit(1);
}

function loadPrivateKey(file) {
  let text;
  try {
    text = fs.readFileSync(file, 'utf8').trim();
  } catch {
    fail(`cannot read private key file ${file}`);
  }
  if (!/^[0-9a-fA-F]{64}$/.test(text)) fail('private key file must contain 64 hex characters');
  const seed = Buffer.from(text, 'hex');
  return crypto.createPrivateKey({
    key: Buffer.concat([DER_PREFIX, seed]),
    format: 'der',
    type: 'pkcs8',
  });
}

function publicKeyHex(privateKey) {
  const spki = crypto.createPublicKey(privateKey).export({ format: 'der', type: 'spki' });
  return spki.subarray(spki.length - 32).toString('hex');
}

function manifestBytes(manifest) {
  const fields = [
    manifest.version,
    manifest.apk_url,
    manifest.sha256,
    manifest.signing_cert_fingerprint,
    manifest.minimum_version,
    manifest.release_notes,
  ];
  for (const field of fields) {
    if (field === undefined || field === null) fail('manifest is missing a required field');
  }
  return Buffer.from(
    `sargoshi.update.manifest.v1\n${manifest.version}\n${manifest.apk_url}\n${manifest.sha256}\n${manifest.signing_cert_fingerprint}\n${manifest.minimum_version}\n${manifest.release_notes}`,
    'utf8',
  );
}

function bridgeBytes(list) {
  if (!Array.isArray(list.bridges)) fail('bridge list must contain a bridges array');
  let text = `sargoshi.bridge.list.v1\n${list.version}\n${list.updated_at}\n`;
  for (const bridge of list.bridges) {
    if (!bridge || typeof bridge.address !== 'string' || typeof bridge.fingerprint !== 'string') {
      fail('every bridge needs address and fingerprint');
    }
    text += `${bridge.address}\n${bridge.fingerprint}\n`;
  }
  return Buffer.from(text, 'utf8');
}

function readJson(file) {
  try {
    return JSON.parse(fs.readFileSync(file, 'utf8'));
  } catch {
    fail(`cannot read valid JSON from ${file}`);
  }
}

function writeJson(file, value) {
  const text = `${JSON.stringify(value, null, 2)}\n`;
  if (file) fs.writeFileSync(file, text, { mode: 0o644 });
  else process.stdout.write(text);
}

const [command, ...args] = process.argv.slice(2);
if (command === 'keygen') {
  const outIndex = args.indexOf('--out');
  if (outIndex < 0 || !args[outIndex + 1]) fail('keygen requires --out <seed.hex>');
  const privateKey = crypto.generateKeyPairSync('ed25519').privateKey;
  const seed = privateKey.export({ format: 'der', type: 'pkcs8' }).subarray(-32);
  fs.writeFileSync(args[outIndex + 1], `${seed.toString('hex')}\n`, { mode: 0o600 });
  console.log(`public_key=${publicKeyHex(privateKey)}`);
} else if (command === 'public-key') {
  if (!args[0]) fail('public-key requires <seed.hex>');
  console.log(publicKeyHex(loadPrivateKey(args[0])));
} else if (command === 'sign-manifest' || command === 'sign-bridges') {
  if (args.length < 2) fail(`${command} requires <unsigned.json> <seed.hex> [out.json]`);
  const input = readJson(args[0]);
  const privateKey = loadPrivateKey(args[1]);
  const bytes = command === 'sign-manifest' ? manifestBytes(input) : bridgeBytes(input);
  const signature = crypto.sign(null, bytes, privateKey);
  const signed = { ...input, signature: signature.toString('hex') };
  writeJson(args[2], signed);
} else {
  fail(
    'commands: keygen --out <seed.hex> | public-key <seed.hex> | sign-manifest <unsigned.json> <seed.hex> [out.json] | sign-bridges <unsigned.json> <seed.hex> [out.json]',
  );
}
