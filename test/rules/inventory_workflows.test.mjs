import { test } from 'node:test';
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';

const project = 'demo-cacao-req';
const root = `projects/${project}/databases/(default)/documents/`;
const db = `http://127.0.0.1:8080/v1/${root.slice(0, -1)}`;
const auth = 'http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo';
const at = { timestampValue: '2026-12-10T01:00:00Z' };

function encode(value) {
  if (value === null) return { nullValue: 'NULL_VALUE' };
  if (value?.timestampValue) return value;
  if (Array.isArray(value)) return { arrayValue: { values: value.map(encode) } };
  if (typeof value === 'string') return { stringValue: value };
  if (typeof value === 'number') return { integerValue: String(value) };
  if (typeof value === 'boolean') return { booleanValue: value };
  throw new Error(`Unsupported ${value}`);
}
const write = (path, data) => ({ update: { name: root + path,
  fields: Object.fromEntries(Object.entries(data).map(([key, value]) => [key, encode(value)])) } });
const increment = (id, movementId, delta) => ({
  update: { name: root + `inventoryItems/${id}`, fields: { lastMovementId: encode(movementId) } },
  updateMask: { fieldPaths: ['lastMovementId'] },
  updateTransforms: [{ fieldPath: 'quantityOnHand', increment: encode(delta) }],
});
async function commit(token, writes) {
  return fetch(`${db}:commit`, { method: 'POST', headers: {
    'Content-Type': 'application/json', Authorization: `Bearer ${token}`,
  }, body: JSON.stringify({ writes }) });
}
async function read(token, path) {
  const response = await fetch(`${db}/${path}`, { headers: { Authorization: `Bearer ${token}` } });
  if (!response.ok) throw new Error(`Read ${path} failed: ${response.status} ${await response.text()}`);
  return response.json();
}

test('count, production and drying batches are atomic and reject negative stock', async () => {
  const email = `workflow-${randomUUID()}@example.test`;
  const signup = await fetch(auth, { method: 'POST', headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email, password: 'test-password', returnSecureToken: true }) });
  assert.equal(signup.status, 200);
  const { idToken, localId } = await signup.json();
  const profile = await commit('owner', [write(`users/${localId}`, {
    name: 'Workflow Tester', username: localId, email,
    role: 'procurement_officer', createdAt: at,
  })]);
  assert.equal(profile.status, 200, await profile.text());
  const ids = Object.fromEntries(['beans', 'fermented', 'pouch', 'sticker', 'tablea'].map((key) => [key, `${key}-${randomUUID()}`]));
  const initial = [
    [ids.beans, 'Dried beans', 'bean', 'dried', 'g', 10000],
    [ids.fermented, 'Fermented beans', 'bean', 'fermented', 'g', 5000],
    [ids.pouch, 'Pouches', 'packaging', 'pouch', 'pcs', 10],
    [ids.sticker, 'Stickers', 'packaging', 'sticker', 'pcs', 10],
    [ids.tablea, 'Tablea', 'tablea', 'regular_tablea', 'pcs', 0],
  ].map(([id, name, category, variant, unit, quantityOnHand]) => write(`inventoryItems/${id}`, {
    name, category, variant, unit, quantityOnHand, reorderLevel: 1,
  }));
  const seeded = await commit('owner', initial);
  assert.equal(seeded.status, 200, await seeded.text());

  const zeroId = randomUUID();
  const zero = await commit(idToken, [write(`stockCounts/${zeroId}`, {
    itemId: ids.beans, userId: localId, countedAt: at,
    systemQuantity: 10000, countedQuantity: 10000, difference: 0,
  })]);
  assert.equal(zero.status, 200, await zero.text());

  const countId = randomUUID(), countMovement = `count_${countId}`;
  const countWrites = [
    write(`stockCounts/${countId}`, { itemId: ids.beans, userId: localId,
      countedAt: at, systemQuantity: 10000, countedQuantity: 9000,
      difference: -1000, adjustmentMovementId: countMovement }),
    write(`stockMovements/${countMovement}`, {
      itemId: ids.beans, itemName: 'Dried beans', userId: localId, type: 'out',
      quantity: 1000, reason: 'Stock count adjustment', stockCountId: countId, createdAt: at,
    }),
    increment(ids.beans, countMovement, -1000),
    write(`activityLogs/${randomUUID()}`, { userId: localId, action: 'count',
      entityType: 'stockCount', entityId: countId, description: 'Counted dried beans.', createdAt: at }),
  ];
  const withoutNote = await commit(idToken, countWrites);
  assert.equal(withoutNote.status, 403, await withoutNote.text());
  for (const invalid of [' \n ', 'a'.repeat(501)]) {
    countWrites[0].update.fields.investigationNote = encode(invalid);
    const rejected = await commit(idToken, countWrites);
    assert.equal(rejected.status, 403, await rejected.text());
  }
  countWrites[0].update.fields.investigationNote = encode('Verified a 1 kg spill.');
  const counted = await commit(idToken, countWrites);
  assert.equal(counted.status, 200, await counted.text());
  assert.equal((await read(idToken, `inventoryItems/${ids.beans}`)).fields.quantityOnHand.integerValue, '9000');

  const invalidCountId = randomUUID(), invalidMovement = `count_${invalidCountId}`;
  const belowZeroCount = await commit(idToken, [
    write(`stockCounts/${invalidCountId}`, { itemId: ids.beans, userId: localId,
      countedAt: at, systemQuantity: 9000, countedQuantity: -1,
      difference: -9001, adjustmentMovementId: invalidMovement, investigationNote: 'Recounted.' }),
    write(`stockMovements/${invalidMovement}`, { itemId: ids.beans,
      itemName: 'Dried beans', userId: localId, type: 'out', quantity: 9001,
      reason: 'Stock count adjustment', stockCountId: invalidCountId, createdAt: at }),
    increment(ids.beans, invalidMovement, -9001),
    write(`activityLogs/${randomUUID()}`, { userId: localId, action: 'count',
      entityType: 'stockCount', entityId: invalidCountId,
      description: 'Invalid count.', createdAt: at }),
  ]);
  assert.equal(belowZeroCount.status, 403);
  assert.equal((await read(idToken, `inventoryItems/${ids.beans}`)).fields.quantityOnHand.integerValue, '9000');
  const rejectedCount = await fetch(`${db}/stockCounts/${invalidCountId}`, {
    headers: { Authorization: `Bearer ${idToken}` },
  });
  assert.equal(rejectedCount.status, 404);

  function production(runId, grams, stickerCount = 2) {
    const lines = [
      ['beans', ids.beans, 'Dried beans', 'out', grams, -grams],
      ['pouches', ids.pouch, 'Pouches', 'out', 2, -2],
      ['stickers', ids.sticker, 'Stickers', 'out', stickerCount, -stickerCount],
      ['tablea', ids.tablea, 'Tablea', 'in', 2, 2],
    ];
    return [write(`productionRuns/${runId}`, {
      userId: localId, createdAt: at, driedBeanItemId: ids.beans, driedBeanWeightG: grams,
      pouchItemId: ids.pouch, pouchCount: 2, stickerItemId: ids.sticker,
      stickerCount, tableaItemId: ids.tablea, tableaCount: 2,
      movementIds: lines.map(([suffix]) => `${runId}_${suffix}`),
    }), ...lines.flatMap(([suffix, id, itemName, type, quantity, delta]) => [
      write(`stockMovements/${runId}_${suffix}`, { itemId: id, itemName,
        userId: localId, type, quantity, reason: `Production run ${runId}`,
        productionRunId: runId, createdAt: at }),
      increment(id, `${runId}_${suffix}`, delta),
    ]), write(`activityLogs/${randomUUID()}`, { userId: localId,
      action: 'produce', entityType: 'productionRun', entityId: runId,
      description: 'Produced two pieces.', createdAt: at })];
  }
  const badRun = await commit(idToken, production(randomUUID(), 10000));
  assert.equal(badRun.status, 403, await badRun.text());
  assert.equal((await read(idToken, `inventoryItems/${ids.beans}`)).fields.quantityOnHand.integerValue, '9000');
  const runId = randomUUID();
  const made = await commit(idToken, production(runId, 2000));
  assert.equal(made.status, 200, await made.text());
  assert.equal((await read(idToken, `inventoryItems/${ids.beans}`)).fields.quantityOnHand.integerValue, '7000');
  assert.equal((await read(idToken, `inventoryItems/${ids.tablea}`)).fields.quantityOnHand.integerValue, '2');

  const dryId = randomUUID();
  const started = await commit(idToken, [write(`dryingRuns/${dryId}`, {
    userId: localId, status: 'drying', startedAt: at,
    fermentedItemId: ids.fermented, inputWeightG: 3000, movementIds: [],
  })]);
  assert.equal(started.status, 200, await started.text());
  const inputId = `${dryId}_input`, outputId = `${dryId}_output`;
  const dryPath = root + `dryingRuns/${dryId}`;
  const completion = [
    { update: { name: dryPath, fields: {
      status: encode('done'), completedAt: encode(at), driedItemId: encode(ids.beans),
      outputWeightG: encode(2000), movementIds: encode([inputId, outputId]),
    } }, updateMask: { fieldPaths: ['status', 'completedAt', 'driedItemId', 'outputWeightG', 'movementIds'] } },
    write(`stockMovements/${inputId}`, { itemId: ids.fermented, itemName: 'Fermented beans',
      userId: localId, type: 'out', quantity: 3000, reason: `Drying run ${dryId}`,
      dryingRunId: dryId, createdAt: at }),
    increment(ids.fermented, inputId, -3000),
    write(`stockMovements/${outputId}`, { itemId: ids.beans, itemName: 'Dried beans',
      userId: localId, type: 'in', quantity: 2000, reason: `Drying run ${dryId}`,
      dryingRunId: dryId, createdAt: at }),
    increment(ids.beans, outputId, 2000),
    write(`activityLogs/${randomUUID()}`, { userId: localId,
      action: 'complete', entityType: 'dryingRun', entityId: dryId,
      description: 'Completed drying.', createdAt: at }),
  ];
  const dried = await commit(idToken, completion);
  assert.equal(dried.status, 200, await dried.text());
  assert.equal((await read(idToken, `inventoryItems/${ids.fermented}`)).fields.quantityOnHand.integerValue, '2000');
  const duplicate = await commit(idToken, completion);
  assert.equal(duplicate.status, 403);

  function catalogFields(id, fields) {
    return { ...write(`inventoryItems/${id}`, fields), updateMask: { fieldPaths: Object.keys(fields) } };
  }
  const sizeCatalog = await commit('owner', [
    catalogFields(ids.tablea, { sizeG: 75 }),
    catalogFields(ids.pouch, { sizeG: 120 }),
    catalogFields(ids.sticker, { sizeG: 75, productVariant: 'regular_tablea' }),
  ]);
  assert.equal(sizeCatalog.status, 200, await sizeCatalog.text());
  const wrongSize = await commit(idToken, production(randomUUID(), 750));
  assert.equal(wrongSize.status, 403, await wrongSize.text());
  const switchMaterials = await commit('owner', [
    catalogFields(ids.pouch, { sizeG: 75 }), catalogFields(ids.sticker, { productVariant: 'fermented_tablea' }),
  ]);
  assert.equal(switchMaterials.status, 200, await switchMaterials.text());
  const wrongProduct = await commit(idToken, production(randomUUID(), 750));
  assert.equal(wrongProduct.status, 403, await wrongProduct.text());
  const correctSticker = await commit('owner', [catalogFields(ids.sticker, { productVariant: 'regular_tablea' })]);
  assert.equal(correctSticker.status, 200, await correctSticker.text());
  const wrongCount = await commit(idToken, production(randomUUID(), 750, 3));
  assert.equal(wrongCount.status, 403, await wrongCount.text());
  const matching = await commit(idToken, production(randomUUID(), 750));
  assert.equal(matching.status, 200, await matching.text());
});
