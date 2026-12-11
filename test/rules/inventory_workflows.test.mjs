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
  if (value && typeof value === 'object') return { mapValue: { fields: Object.fromEntries(Object.entries(value).map(([key, entry]) => [key, encode(entry)])) } };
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

  const sizeCatalog = await commit('owner', [
    { ...write(`inventoryItems/${ids.tablea}`, { sizeG: 120 }), updateMask: { fieldPaths: ['sizeG'] } },
    { ...write(`inventoryItems/${ids.pouch}`, { sizeG: 120 }), updateMask: { fieldPaths: ['sizeG'] } },
    { ...write(`inventoryItems/${ids.sticker}`, { sizeG: 120, productVariant: 'regular_tablea' }),
      updateMask: { fieldPaths: ['sizeG', 'productVariant'] } },
  ]);
  assert.equal(sizeCatalog.status, 200, await sizeCatalog.text());
  function start(runId, grams, requisitionId) {
    const movementId = `${runId}_beans`;
    return [write(`productionRuns/${runId}`, {
      userId: localId, createdAt: at, driedBeanItemId: ids.beans, driedBeanWeightG: grams,
      pouchItemId: '', pouchCount: 0, stickerItemId: '', stickerCount: 0,
      tableaItemId: '', tableaCount: 0, movementIds: [movementId],
      status: 'in_progress', batchCode: runId, beanVariant: 'dried',
      outputs: {}, sourceLots: [],
      ...(requisitionId ? {requisitionId} : {}),
    }), write(`stockMovements/${movementId}`, { itemId: ids.beans, itemName: 'Dried beans',
      userId: localId, type: 'out', quantity: grams, reason: `Production run ${runId}`,
      productionRunId: runId, createdAt: at }),
    increment(ids.beans, movementId, -grams)];
  }
  const runId = 'TB-2026-12-10-01';
  const fakeLink = await commit(idToken, start('TB-2026-12-10-98', 1000, 'missing'));
  assert.equal(fakeLink.status, 403, await fakeLink.text());
  const tooMuch = await commit(idToken, start('TB-2026-12-10-99', 10000));
  assert.equal(tooMuch.status, 403, await tooMuch.text());
  const started = await commit(idToken, start(runId, 2000));
  assert.equal(started.status, 200, await started.text());
  assert.equal((await read(idToken, `inventoryItems/${ids.beans}`)).fields.quantityOnHand.integerValue, '7000');
  function finish(count) {
    const output = { count, tableaItemId: ids.tablea, pouchItemId: ids.pouch,
      stickerItemId: ids.sticker };
    const empty = { count: 0, tableaItemId: '', pouchItemId: '', stickerItemId: '' };
    const movementIds = [`${runId}_beans`, `${runId}_pouch120`,
      `${runId}_sticker120`, `${runId}_tablea120`];
    return [{ update: { name: root + `productionRuns/${runId}`, fields: {
      status: encode('done'), finishedAt: encode(at),
      outputs: encode({ '120': output, '75': empty }),
      pouchCount: encode(count), stickerCount: encode(count),
      tableaCount: encode(count), movementIds: encode(movementIds),
    }}, updateMask: { fieldPaths: ['status', 'finishedAt', 'outputs', 'pouchCount',
      'stickerCount', 'tableaCount', 'movementIds'] } },
    ...[['pouch120', ids.pouch, 'Pouches', 'out', -count],
      ['sticker120', ids.sticker, 'Stickers', 'out', -count],
      ['tablea120', ids.tablea, 'Tablea', 'in', count]].flatMap(
        ([suffix, id, itemName, type, delta]) => [
          write(`stockMovements/${runId}_${suffix}`, {itemId: id, itemName,
            userId: localId, type, quantity: count, reason: `Production run ${runId}`,
            productionRunId: runId, createdAt: at}),
          increment(id, `${runId}_${suffix}`, delta),
        ])];
  }
  const mismatch = await commit(idToken, finish(20));
  assert.equal(mismatch.status, 403, await mismatch.text());
  const finished = await commit(idToken, finish(2));
  assert.equal(finished.status, 200, await finished.text());
  assert.equal((await read(idToken, `inventoryItems/${ids.tablea}`)).fields.quantityOnHand.integerValue, '2');
  assert.equal((await commit(idToken, finish(2))).status, 403);

  const smaller = {
    pouch: `pouch75-${randomUUID()}`,
    sticker: `sticker75-${randomUUID()}`,
    tablea: `tablea75-${randomUUID()}`,
  };
  const secondSize = await commit('owner', [
    write(`inventoryItems/${smaller.pouch}`, {name: 'Pouches 75 g', category: 'packaging',
      variant: 'pouch', unit: 'pcs', sizeG: 75, quantityOnHand: 10, reorderLevel: 1}),
    write(`inventoryItems/${smaller.sticker}`, {name: 'Stickers 75 g', category: 'packaging',
      variant: 'sticker', productVariant: 'regular_tablea', unit: 'pcs',
      sizeG: 75, quantityOnHand: 10, reorderLevel: 1}),
    write(`inventoryItems/${smaller.tablea}`, {name: 'Tablea 75 g', category: 'tablea',
      variant: 'regular_tablea', unit: 'pcs', sizeG: 75, quantityOnHand: 0, reorderLevel: 1}),
  ]);
  assert.equal(secondSize.status, 200, await secondSize.text());
  const secondRun = 'TB-2026-12-10-02';
  const requestId = `request-${randomUUID()}`;
  assert.equal((await commit('owner', [write(`requisitions/${requestId}`,
    {status: 'submitted'})])).status, 200);
  assert.equal((await commit(idToken, start(secondRun, 1000, requestId))).status, 200);
  const bothOutputs = { '120': {count: 1, tableaItemId: ids.tablea,
      pouchItemId: ids.pouch, stickerItemId: ids.sticker},
    '75': {count: 1, tableaItemId: smaller.tablea,
      pouchItemId: smaller.pouch, stickerItemId: smaller.sticker} };
  const bothIds = [`${secondRun}_beans`, ...[120, 75].flatMap(size =>
    [`${secondRun}_pouch${size}`, `${secondRun}_sticker${size}`, `${secondRun}_tablea${size}`])];
  const bothWrites = [{update: {name: root + `productionRuns/${secondRun}`,
    fields: {status: encode('done'), finishedAt: encode(at),
      outputs: encode(bothOutputs), pouchCount: encode(2),
      stickerCount: encode(2), tableaCount: encode(2), movementIds: encode(bothIds)}},
    updateMask: {fieldPaths: ['status', 'finishedAt', 'outputs', 'pouchCount',
      'stickerCount', 'tableaCount', 'movementIds']} }];
  for (const [size, resources] of [[120, ids], [75, smaller]]) {
    for (const [suffix, key, label, type, delta] of [
      ['pouch', 'pouch', size === 120 ? 'Pouches' : 'Pouches 75 g', 'out', -1],
      ['sticker', 'sticker', size === 120 ? 'Stickers' : 'Stickers 75 g', 'out', -1],
      ['tablea', 'tablea', size === 120 ? 'Tablea' : 'Tablea 75 g', 'in', 1],
    ]) {
      const movementId = `${secondRun}_${suffix}${size}`;
      bothWrites.push(write(`stockMovements/${movementId}`, {itemId: resources[key],
        itemName: label, userId: localId, type, quantity: 1,
        reason: `Production run ${secondRun}`, productionRunId: secondRun, createdAt: at}));
      bothWrites.push(increment(resources[key], movementId, delta));
    }
  }
  const wrongSticker = await commit('owner', [{...write(`inventoryItems/${smaller.sticker}`,
    {productVariant: 'fermented_tablea'}), updateMask: {fieldPaths: ['productVariant']}}]);
  assert.equal(wrongSticker.status, 200, await wrongSticker.text());
  assert.equal((await commit(idToken, bothWrites)).status, 403);
  const fixedSticker = await commit('owner', [{...write(`inventoryItems/${smaller.sticker}`,
    {productVariant: 'regular_tablea'}), updateMask: {fieldPaths: ['productVariant']}}]);
  assert.equal(fixedSticker.status, 200, await fixedSticker.text());
  const bothFinished = await commit(idToken, bothWrites);
  assert.equal(bothFinished.status, 200, await bothFinished.text());

  const directDrying = await commit(idToken, [write(`dryingRuns/${randomUUID()}`, {
    userId: localId, status: 'drying', startedAt: at,
    fermentedItemId: ids.fermented, inputWeightG: 3000, movementIds: [],
  })]);
  assert.equal(directDrying.status, 403, await directDrying.text());

});
