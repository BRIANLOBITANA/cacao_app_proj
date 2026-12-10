import { test } from 'node:test';
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { randomUUID } from 'node:crypto';

const base = 'http://127.0.0.1:8080/v1/projects/demo-cacao-req/databases/(default)/documents';
const headers = { Authorization: 'Bearer owner' };

test('demo seed is idempotent and marks every document', async () => {
  const run = () => execFileSync(process.execPath, ['scripts/seed_inventory.mjs'], {
    cwd: process.cwd(), encoding: 'utf8',
  });
  assert.match(run(), /Seeded 24 demo documents; 0 already existed/);
  assert.match(run(), /Seeded 0 demo documents; 24 already existed/);
  for (const [collection, expected] of [
    ['inventoryItems', 6], ['fermentationBatches', 4],
    ['stockMovements', 9], ['stockCounts', 2],
    ['productionRuns', 1], ['dryingRuns', 2],
  ]) {
    const response = await fetch(`${base}/${collection}`, { headers });
    assert.equal(response.status, 200);
    const body = await response.json();
    const demo = body.documents.filter((doc) => doc.name.split('/').at(-1).startsWith('demo_'));
    assert.equal(demo.length, expected);
    assert.ok(demo.every((doc) => doc.fields.isDemo.booleanValue === true));
  }

  const email = `demo-admin-${randomUUID()}@example.test`;
  const signed = await fetch('http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo', {
    method: 'POST', headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email, password: 'test-password', returnSecureToken: true }),
  });
  assert.equal(signed.status, 200);
  const { idToken, localId } = await signed.json();
  const profile = await fetch(`${base}:commit`, { method: 'POST', headers: {
    ...headers, 'Content-Type': 'application/json',
  }, body: JSON.stringify({ writes: [{ update: {
    name: `projects/demo-cacao-req/databases/(default)/documents/users/${localId}`,
    fields: {
      name: { stringValue: 'Demo Admin' }, username: { stringValue: localId },
      email: { stringValue: email }, role: { stringValue: 'admin' },
      createdAt: { timestampValue: '2026-12-10T01:00:00Z' },
    },
  }}] }) });
  assert.equal(profile.status, 200);
  const demoDelete = await fetch(`${base}/inventoryItems/demo_dried_beans_ok`, {
    method: 'DELETE', headers: { Authorization: `Bearer ${idToken}` },
  });
  assert.equal(demoDelete.status, 200, await demoDelete.text());
  const nonDemo = await fetch(`${base}/inventoryItems/demo_dried_beans`, {
    method: 'PATCH', headers, body: JSON.stringify({ fields: {
      name: { stringValue: 'Protected' }, category: { stringValue: 'bean' },
      variant: { stringValue: 'dried' }, unit: { stringValue: 'g' },
      quantityOnHand: { integerValue: '1' }, reorderLevel: { integerValue: '1' },
    } }),
  });
  assert.equal(nonDemo.status, 200);
  const blockedDelete = await fetch(`${base}/inventoryItems/demo_dried_beans`, {
    method: 'DELETE', headers: { Authorization: `Bearer ${idToken}` },
  });
  assert.equal(blockedDelete.status, 403);
});

test('default seed refuses a nonlocal emulator host', () => {
  assert.throws(() => execFileSync(process.execPath, ['scripts/seed_inventory.mjs'], {
    cwd: process.cwd(), encoding: 'utf8', stdio: 'pipe',
    env: { ...process.env, FIRESTORE_EMULATOR_HOST: 'firestore.googleapis.com:443' },
  }), /Command failed/);
});
