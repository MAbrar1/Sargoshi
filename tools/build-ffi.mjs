#!/usr/bin/env node
// @summary Builds the sg-ffi C ABI library for the host (Dart tests) and the three Android ABIs, then copies libraries into place (SG:ENG-15).
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const args = new Set(process.argv.slice(2));
const buildHost = args.size === 0 || args.has('--host') || args.has('--all');
const buildAndroid = args.size === 0 || args.has('--android') || args.has('--all');
const release = !args.has('--debug');
const profile = release ? 'release' : 'debug';

const ANDROID_TARGETS = [
  { triple: 'aarch64-linux-android', abi: 'arm64-v8a', clang: 'aarch64-linux-android26-clang' },
  { triple: 'armv7-linux-androideabi', abi: 'armeabi-v7a', clang: 'armv7a-linux-androideabi26-clang' },
  { triple: 'x86_64-linux-android', abi: 'x86_64', clang: 'x86_64-linux-android26-clang' },
];

function fail(message) {
  console.error(`build-ffi: ${message}`);
  process.exit(1);
}

function run(command, commandArgs, options = {}) {
  const result = spawnSync(command, commandArgs, {
    cwd: ROOT,
    stdio: 'inherit',
    shell: process.platform === 'win32',
    ...options,
  });
  if (result.error) fail(result.error.message);
  if (result.status !== 0) fail(`${command} ${commandArgs.join(' ')} exited with ${result.status}`);
}

function findNdk() {
  const homes = [process.env.ANDROID_HOME, process.env.ANDROID_SDK_ROOT, path.join(os.homedir(), 'Android', 'Sdk')].filter(Boolean);
  for (const home of homes) {
    const ndk = path.join(home, 'ndk', '27.3.13750724');
    const prebuilt = path.join(ndk, 'toolchains', 'llvm', 'prebuilt');
    if (fs.existsSync(prebuilt)) {
      const hostDir = fs.readdirSync(prebuilt).find((name) => fs.existsSync(path.join(prebuilt, name, 'bin', ANDROID_TARGETS[0].clang)));
      if (hostDir) return path.join(prebuilt, hostDir, 'bin');
    }
  }
  fail('Android NDK 27.3.13750724 not found (set ANDROID_HOME or ANDROID_SDK_ROOT)');
}

function copyLibrary(from, to) {
  fs.mkdirSync(path.dirname(to), { recursive: true });
  fs.copyFileSync(from, to);
  console.log(`build-ffi: copied ${path.relative(ROOT, to)}`);
}

function cargoBuild(target) {
  const cargoArgs = ['build', '-p', 'sg-ffi', '--lib'];
  if (release) cargoArgs.push('--release');
  if (target) cargoArgs.push('--target', target);
  run('cargo', cargoArgs);
}

if (buildHost) {
  cargoBuild(null);
  const source = path.join(ROOT, 'target', profile, 'libsg_ffi.so');
  const destination = path.join(ROOT, 'apps', 'mobile', 'build', 'native', 'host', 'libsg_ffi.so');
  if (!fs.existsSync(source)) fail(`missing host library ${source}`);
  copyLibrary(source, destination);
}

if (buildAndroid) {
  const ndkBin = findNdk();
  for (const target of ANDROID_TARGETS) {
    const linker = path.join(ndkBin, target.clang);
    if (!fs.existsSync(linker)) fail(`missing NDK linker ${linker}`);
    const envName = `CARGO_TARGET_${target.triple.replace(/-/g, '_').toUpperCase()}_LINKER`;
    const ccName = `CC_${target.triple.replace(/-/g, '_')}`;
    const cxxName = `CXX_${target.triple.replace(/-/g, '_')}`;
    const arName = `AR_${target.triple.replace(/-/g, '_')}`;
    const ar = path.join(ndkBin, 'llvm-ar');
    const result = spawnSync('cargo', ['build', '-p', 'sg-ffi', '--lib', ...(release ? ['--release'] : []), '--target', target.triple], {
      cwd: ROOT,
      stdio: 'inherit',
      shell: process.platform === 'win32',
      env: { ...process.env, [envName]: linker, [ccName]: linker, [cxxName]: linker, [arName]: ar },
    });
    if (result.error) fail(result.error.message);
    if (result.status !== 0) fail(`cargo build for ${target.triple} exited with ${result.status}`);
    const source = path.join(ROOT, 'target', target.triple, profile, 'libsg_ffi.so');
    const destination = path.join(ROOT, 'apps', 'mobile', 'android', 'app', 'src', 'main', 'jniLibs', target.abi, 'libsg_ffi.so');
    if (!fs.existsSync(source)) fail(`missing target library ${source}`);
    copyLibrary(source, destination);
  }
}
