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

  function completion(destination = itemId) {
    const movementId = randomUUID();
    const batchPath = root + `fermentationBatches/${batchId}`;
    const itemPath = root + `inventoryItems/${destination}`;
    return [
      write(`stockMovements/${movementId}`, {
        itemId: destination, itemName: 'Fermented beans', userId: localId,
        type: 'in', quantity: 4000, reason: `Fermentation batch ${batchId}`,
        batchCode: valid.batchCode, fermentationBatchId: batchId, receiptPath: null, createdAt: stamp,
      }),
      { update: { name: itemPath, fields: { lastMovementId: encode(movementId) } },
        updateMask: { fieldPaths: ['lastMovementId'] },
        updateTransforms: [{ fieldPath: 'quantityOnHand', increment: encode(4000) }] },
      { update: { name: batchPath, fields: {
        status: encode('done'), finalWeightG: encode(4000), fermentedRack: encode('Rack F-01'),
        completedAt: encode(stamp), stockMovementId: encode(movementId),
      } }, updateMask: { fieldPaths: ['status', 'finalWeightG', 'completedAt', 'stockMovementId', 'fermentedRack'] } },
      write(`activityLogs/${randomUUID()}`, {
        userId: localId, action: 'complete', entityType: 'fermentationBatch',
        entityId: batchId, description: 'Completed fermentation batch', createdAt: stamp,
        oldValues: null, newValues: null,
      }),
      write(`alerts/${randomUUID()}`, {
        userId: localId, type: 'fermentation', title: 'Batch completed',
        message: 'Fermented beans updated', targetType: 'inventoryItem', targetId: destination,
        isRead: false, createdAt: stamp,
      }),
    ];
  }
  const wrongDestination = await commit(idToken, completion(driedId));
  assert.equal(wrongDestination.status, 403);
  const incomplete = completion();
  incomplete.splice(2, 1);
  const fakeCredit = await commit(idToken, incomplete);
  assert.equal(fakeCredit.status, 403);
  const first = await commit(idToken, completion());
  assert.equal(first.status, 200, await first.text());
  const repeated = await commit(idToken, completion());
  assert.equal(repeated.status, 403);
  const item = await fetch(`${db}/inventoryItems/${itemId}`, {
    headers: { Authorization: `Bearer ${idToken}` },
  });
  assert.equal(item.status, 200);
  assert.equal((await item.json()).fields.quantityOnHand.integerValue, '4000');
});
