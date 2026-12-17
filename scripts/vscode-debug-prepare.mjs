import { execFileSync, spawn } from 'node:child_process';
import { copyFileSync, existsSync, mkdirSync, statSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const rootDir = resolve(fileURLToPath(new URL('..', import.meta.url)));
const args = new Set(process.argv.slice(2));
const coldBoot = args.has('--cold-boot');
const resetDb = args.has('--reset-db');

function log(message) {
  process.stdout.write(`[debug-prepare] ${message}\n`);
}

function run(command, commandArgs, options = {}) {
  execFileSync(command, commandArgs, {
    cwd: rootDir,
    stdio: 'inherit',
    ...options,
  });
}

function runCapture(command, commandArgs) {
  try {
    return execFileSync(command, commandArgs, {
      cwd: rootDir,
      encoding: 'utf8',
      stdio: ['ignore', 'pipe', 'pipe'],
    }).trim();
  } catch {
    return '';
  }
}

function sleep(ms) {
  return new Promise((resolvePromise) => setTimeout(resolvePromise, ms));
}

function ensureBackendEnv() {
  const envPath = join(rootDir, 'backend', '.env');
  const examplePath = join(rootDir, 'backend', '.env.example');
  if (!existsSync(envPath) && existsSync(examplePath)) {
    copyFileSync(examplePath, envPath);
    log('Created backend/.env from backend/.env.example.');
  }
}

function ensureJavaSocketDir() {
  const gitPath = join(rootDir, '.git');
  if (existsSync(gitPath) && statSync(gitPath).isDirectory()) {
    mkdirSync(join(gitPath, 'java-sockets'), { recursive: true });
  }
}

function startBackendDocker() {
  const composeArgs = ['-f', 'docker-compose.yml', '-f', 'docker-compose.debug-mock.yml'];
  if (resetDb) {
    log('Resetting Docker mock database and media volumes...');
    run('docker', ['compose', ...composeArgs, 'down', '--volumes']);
  }
  log('Starting MongoDB + Go backend Docker stack with seeded mock users and catalog...');
  run('docker', ['compose', ...composeArgs, 'up', '-d', '--build', '--wait']);
  log('Backend API is healthy at http://localhost:8080/api/v1 (Android emulator: http://10.0.2.2:8080/api/v1).');
}

function findAndroidTool(subdir, name) {
  const ext = process.platform === 'win32' ? '.exe' : '';
  const candidates = [];
  for (const base of [
    process.env.ANDROID_HOME,
    process.env.ANDROID_SDK_ROOT,
    process.env.LOCALAPPDATA ? join(process.env.LOCALAPPDATA, 'Android', 'Sdk') : null,
  ]) {
    if (base) {
      candidates.push(join(base, subdir, `${name}${ext}`));
    }
  }
  for (const candidate of candidates) {
    if (existsSync(candidate)) return candidate;
  }
  return `${name}${ext}`;
}

function listRunningEmulators(adb) {
  const output = runCapture(adb, ['devices']);
  return output
    .split(/\r?\n/)
    .slice(1)
    .map((line) => line.trim().split(/\s+/))
    .filter(([serial, state]) => serial && serial.startsWith('emulator-') && state && state !== 'offline')
    .map(([serial]) => serial);
}

function runningAvdName(adb, serial) {
  const output = runCapture(adb, ['-s', serial, 'emu', 'avd', 'name']);
  const firstLine = output.split(/\r?\n/).map((line) => line.trim()).find((line) => line && line !== 'OK');
  return firstLine || '';
}

async function coldBootAndroidEmulator() {
  const adb = findAndroidTool('platform-tools', 'adb');
  const emulator = findAndroidTool('emulator', 'emulator');

  let avdName = '';
  const running = listRunningEmulators(adb);
  if (running.length > 0) {
    const serial = running[0];
    avdName = runningAvdName(adb, serial);
    log(`Stopping running emulator ${serial}${avdName ? ` (${avdName})` : ''} for cold boot...`);
    runCapture(adb, ['-s', serial, 'emu', 'kill']);
    const stopDeadline = Date.now() + 30_000;
    while (Date.now() < stopDeadline) {
      if (!listRunningEmulators(adb).includes(serial)) break;
      await sleep(1000);
    }
  }

  if (!avdName) {
    const avds = runCapture(emulator, ['-list-avds'])
      .split(/\r?\n/)
      .map((line) => line.trim())
      .filter(Boolean);
    if (avds.length === 0) {
      log('No Android AVD found; continuing with the currently selected VS Code device.');
      return;
    }
    avdName = avds[0];
  }

  log(`Cold-booting Android AVD "${avdName}" (-no-snapshot-load -memory 4096)...`);
  const child = spawn(emulator, ['-avd', avdName, '-no-snapshot-load', '-memory', '4096'], {
    cwd: rootDir,
    detached: true,
    stdio: 'ignore',
  });
  child.unref();

  const bootDeadline = Date.now() + 180_000;
  let bootedSerial = '';
  while (Date.now() < bootDeadline) {
    const current = listRunningEmulators(adb);
    if (current.length > 0) {
      bootedSerial = current[0];
      const completed = runCapture(adb, ['-s', bootedSerial, 'shell', 'getprop', 'sys.boot_completed']);
      if (completed === '1') {
        log(`Emulator ${bootedSerial} (${avdName}) finished cold boot.`);
        return;
      }
    }
    await sleep(2000);
  }
  throw new Error(`Timed out waiting for Android emulator "${avdName}" to finish cold boot.`);
}

async function main() {
  ensureBackendEnv();
  ensureJavaSocketDir();
  startBackendDocker();
  if (coldBoot) {
    await coldBootAndroidEmulator();
  }
}

main().catch((error) => {
  process.stderr.write(`[debug-prepare] ${error instanceof Error ? error.message : String(error)}\n`);
  process.exit(1);
});
