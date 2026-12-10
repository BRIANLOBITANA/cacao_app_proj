import test from 'node:test';
import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {fileURLToPath} from 'node:url';
import {dirname, resolve} from 'node:path';

test('demo seed is complete and a retry does not increment stock again', () => {
  assert.ok(process.env.FIRESTORE_EMULATOR_HOST, 'Run inside the Firestore emulator.');
  const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
  const script = resolve(root, 'tool/seed_requisitions.mjs');
  const args = [script, '--project', 'demo-cacao-req', '--officer-uid', 'demo-officer', '--admin-uid', 'demo-admin'];
  const run = () => execFileSync(process.execPath, args, {cwd: root, encoding: 'utf8'});
  const first = run();
  assert.match(first, /Created 61 demo documents in one batch/);
  assert.match(first, /Reconciled demo assignment and incremented stock once/);
  assert.match(first, /All status queries, detail records, cash math and stock balances verified/);
  const second = run();
  assert.match(second, /leaving existing documents untouched/);
  assert.doesNotMatch(second, /incremented stock once/);
  assert.match(second, /All status queries, detail records, cash math and stock balances verified/);
});
