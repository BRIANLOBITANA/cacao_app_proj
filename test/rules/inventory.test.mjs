// Run with firebase emulators:exec --only auth,firestore --project demo-cacao-req.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';

const project = 'demo-cacao-req';
const root = `projects/${project}/databases/(default)/documents/`;
const db = `http://127.0.0.1:8080/v1/${root.slice(0, -1)}`;
const auth = 'http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo';
const stamp = { timestampValue: '2026-12-10T01:00:00Z' };

function encode(value) {
  if (value === null) return { nullValue: 'NULL_VALUE' };
  if (value?.timestampValue) return value;
  if (Array.isArray(value)) return { arrayValue: { values: value.map(encode) } };
  if (typeof value === 'string') return { stringValue: value };
  if (typeof value === 'number') return { integerValue: String(value) };
  if (typeof value === 'boolean') return { booleanValue: value };
  throw new Error(`Unsupported value ${value}`);
}

function write(path, data) {
  return { update: { name: root + path,
    fields: Object.fromEntries(Object.entries(data).map(([key, val]) => [key, encode(val)])) } };
}

async function commit(token, writes) {
  return fetch(`${db}:commit`, { method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` },
    body: JSON.stringify({ writes }) });
}

test('catalog recognizes regular and fermented sticker targets', async () => {
  const email = `catalog-${randomUUID()}@example.test`;
  const signup = await fetch(auth, { method: 'POST', headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email, password: 'test-password', returnSecureToken: true }) });
  assert.equal(signup.status, 200);
  const { idToken, localId } = await signup.json();
  const profile = await commit('owner', [write(`users/${localId}`, {
    name: 'Catalog Admin', username: localId, email, role: 'admin', createdAt: stamp,
  })]);
  assert.equal(profile.status, 200, await profile.text());
  const sticker = { name: '75 g sticker', category: 'packaging', variant: 'sticker',
    unit: 'pcs', sizeG: 75, quantityOnHand: 0, reorderLevel: 1 };
  for (const [patch, expected] of [
    [{}, 200],
    [{ productVariant: 'regular_tablea' }, 200],
    [{ productVariant: 'fermented_tablea' }, 200],
    [{ productVariant: 'dried' }, 403],
    [{ variant: 'pouch', productVariant: 'regular_tablea' }, 403],
    [{ category: 'bean', productVariant: 'regular_tablea' }, 403],
  ]) {
    const response = await commit(idToken, [write(`inventoryItems/${randomUUID()}`, { ...sticker, ...patch })]);
    assert.equal(response.status, expected, await response.text());
  }
});

test('batch codes and demo marker are accepted; malformed labels and workflow writes are rejected', async () => {
  const name = `inventory-${randomUUID()}@example.test`;
  const signed = await fetch(auth, { method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email: name, password: 'test-password', returnSecureToken: true }) });
  assert.equal(signed.status, 200);
  const { idToken, localId } = await signed.json();
  const profile = await commit('owner', [write(`users/${localId}`, {
    name: 'Inventory Tester', username: localId, email: name,
    role: 'procurement_officer', createdAt: stamp,
  })]);
  assert.equal(profile.status, 200, await profile.text());

  const valid = {
    userId: localId, wetWeightG: 5000, startedAt: stamp,
    durationHours: 120, endsAt: stamp, status: 'fermenting',
    finalWeightG: null, stockMovementId: null,
    batchCode: 'FB-261210-A1', isDemo: true,
  };
  const accepted = await commit(idToken, [write(`fermentationBatches/${randomUUID()}`, valid)]);
  assert.equal(accepted.status, 200, await accepted.text());
  const malformed = await commit(idToken, [write(`fermentationBatches/${randomUUID()}`, {
    ...valid, batchCode: 'FB-wrong',
  })]);
  assert.equal(malformed.status, 403);
  const fakeLegacy = await commit(idToken, [write(`fermentationBatches/${randomUUID()}`, {
    ...valid, legacyReceiving: true,
  })]);
  assert.equal(fakeLegacy.status, 403);
  const forbidden = await commit(idToken, [write(`stockCounts/${randomUUID()}`, {
    itemId: 'beans', userId: localId, countedAt: stamp,
    systemQuantity: 5, countedQuantity: 4, difference: -1,
  })]);
  assert.equal(forbidden.status, 403);

  const itemId = `beans-${randomUUID()}`;
  const driedId = `dried-${randomUUID()}`;
  const batchId = `batch-${randomUUID()}`;
  const itemFields = {
    name: 'Fermented beans', category: 'bean', variant: 'fermented', unit: 'g',
    quantityOnHand: 0, reorderLevel: 1000,
  };
  const seeded = await commit('owner', [
    write(`inventoryItems/${itemId}`, itemFields),
    write(`inventoryItems/${driedId}`, {...itemFields, variant: 'dried'}),
    write(`fermentationBatches/${batchId}`, {
      ...valid, supplier: 'Example Farm', purchaseRef: 'OR-01', boxNumber: 'B-03',
      receiptPath: 'requisitions/purchased/assignments/order/receipts/line',
      purchaseWeightG: 5250, varianceG: -250, legacyReceiving: true,
    }),
  ]);
  assert.equal(seeded.status, 200, await seeded.text());
  // Legacy example records already in Firestore carry this code. New client
  // creates still require FB codes, but the officer must be able to finish one.
  valid.batchCode = 'EX-box2';
  const legacy = await commit('owner', [write(`fermentationBatches/${batchId}`, valid)]);
  assert.equal(legacy.status, 200, await legacy.text());

  const directStock = await commit(idToken, [{ update: {
    name: root + `fermentationBatches/${batchId}`,
    fields: {status: encode('done'), finalWeightG: encode(4000),
      completedAt: encode(stamp), stockMovementId: encode('bypass')},
  }, updateMask: {fieldPaths: ['status', 'finalWeightG', 'completedAt', 'stockMovementId']} }]);
  assert.equal(directStock.status, 403, await directStock.text());

  const runId = randomUUID();
  const move = await commit(idToken, [
    { update: { name: root + `fermentationBatches/${batchId}`,
      fields: {status: encode('done'), finalWeightG: encode(4000),
        completedAt: encode(stamp), dryingRunId: encode(runId)} },
      updateMask: {fieldPaths: ['status', 'finalWeightG', 'completedAt', 'dryingRunId']} },
    write(`dryingRuns/${runId}`, {userId: localId, status: 'drying',
      startedAt: stamp, dueAt: {timestampValue: '2026-12-17T01:00:00Z'},
      sourceBatchId: batchId, rackNumber: '1', wetWeightG: 5000,
      fermentedItemId: itemId, inputWeightG: 4000,
      movementIds: [], rainExtensionDays: 0}),
  ]);
  assert.equal(move.status, 200, await move.text());
  const before = await fetch(`${db}/inventoryItems/${itemId}`, {
    headers: { Authorization: `Bearer ${idToken}` },
  });
  assert.equal((await before.json()).fields.quantityOnHand.integerValue, '0');

  const extended = await commit(idToken, [{ update: {
    name: root + `dryingRuns/${runId}`,
    fields: {dueAt: encode({timestampValue: '2026-12-19T01:00:00Z'}),
      rainExtensionDays: encode(2), rainNote: encode('Two rainy days')},
  }, updateMask: {fieldPaths: ['dueAt', 'rainExtensionDays', 'rainNote']} }]);
  assert.equal(extended.status, 200, await extended.text());
  const backwards = await commit(idToken, [{ update: {
    name: root + `dryingRuns/${runId}`,
    fields: {dueAt: encode({timestampValue: '2026-12-18T01:00:00Z'}),
      rainExtensionDays: encode(1), rainNote: encode('Trying to shorten')},
  }, updateMask: {fieldPaths: ['dueAt', 'rainExtensionDays', 'rainNote']} }]);
  assert.equal(backwards.status, 403, await backwards.text());

  const movementId = `${runId}_output`;
  const finish = () => [
    { update: {name: root + `dryingRuns/${runId}`, fields: {
      status: encode('done'), completedAt: encode(stamp),
      outputWeightG: encode(3000), movementIds: encode([movementId]),
    }}, updateMask: {fieldPaths: ['status', 'completedAt', 'outputWeightG', 'movementIds']} },
    write(`stockMovements/${movementId}`, {itemId, itemName: 'Fermented beans',
      userId: localId, type: 'in', quantity: 3000,
      reason: `Drying run ${runId}`, dryingRunId: runId, createdAt: stamp}),
    { update: { name: root + `inventoryItems/${itemId}`,
      fields: {lastMovementId: encode(movementId)} },
      updateMask: {fieldPaths: ['lastMovementId']},
      updateTransforms: [{fieldPath: 'quantityOnHand', increment: encode(3000)}] },
  ];
  const finished = await commit(idToken, finish());
  assert.equal(finished.status, 200, await finished.text());
  const changedMovement = await commit(idToken, [{ update: {
    name: root + `stockMovements/${movementId}`,
    fields: { reason: encode('Edited after save') },
  }, updateMask: { fieldPaths: ['reason'] } }]);
  assert.equal(changedMovement.status, 403);
  const deletedMovement = await commit(idToken, [{ delete: root + `stockMovements/${movementId}` }]);
  assert.equal(deletedMovement.status, 403);
  const repeated = await commit(idToken, finish());
  assert.equal(repeated.status, 403);
  const item = await fetch(`${db}/inventoryItems/${itemId}`, {
    headers: { Authorization: `Bearer ${idToken}` },
  });
  assert.equal(item.status, 200);
  assert.equal((await item.json()).fields.quantityOnHand.integerValue, '3000');
});
