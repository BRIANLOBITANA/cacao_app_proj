// Run: node scripts/seed_inventory.mjs
// Production requires --production, FIREBASE_PROJECT_ID, and FIRESTORE_ACCESS_TOKEN.
const production = process.argv.includes('--production');
const project = production ? process.env.FIREBASE_PROJECT_ID : 'demo-cacao-req';
const token = production ? process.env.FIRESTORE_ACCESS_TOKEN : 'owner';
if (production && (!project || !token)) {
  throw new Error('Production seeding requires FIREBASE_PROJECT_ID and FIRESTORE_ACCESS_TOKEN.');
}
const host = process.env.FIRESTORE_EMULATOR_HOST || '127.0.0.1:8080';
if (!production && !/^(127\.0\.0\.1|localhost):\d+$/.test(host)) {
  throw new Error('The default seed target must be a local Firestore emulator.');
}
const base = production
  ? `https://firestore.googleapis.com/v1/projects/${project}/databases/(default)/documents`
  : `http://${host}/v1/projects/${project}/databases/(default)/documents`;
const headers = { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' };
const day = (date) => date.toISOString().slice(2, 10).replaceAll('-', '');
const stamp = (date) => ({ timestampValue: date.toISOString() });
const now = new Date();

function encode(value) {
  if (value === null) return { nullValue: 'NULL_VALUE' };
  if (value && typeof value === 'object' && 'timestampValue' in value) return value;
  if (Array.isArray(value)) return { arrayValue: { values: value.map(encode) } };
  if (typeof value === 'string') return { stringValue: value };
  if (typeof value === 'number') return { integerValue: String(value) };
  if (typeof value === 'boolean') return { booleanValue: value };
  throw new Error(`Unsupported seed value: ${value}`);
}
const fields = (data) => Object.fromEntries(Object.entries(data).map(([key, value]) => [key, encode(value)]));
const docs = new Map();
const add = (path, data) => docs.set(path, { ...data, isDemo: true });

add('inventoryItems/demo_dried_beans', {
  name: 'Demo dried cacao beans', category: 'bean', variant: 'dried', unit: 'g',
  quantityOnHand: 86000, reorderLevel: 200000,
});
add('inventoryItems/demo_fermented_beans', {
  name: 'Demo fermented cacao beans', category: 'bean', variant: 'fermented', unit: 'g',
  quantityOnHand: 44000, reorderLevel: 30000, lastMovementId: 'demo_fermentation_in',
});
add('inventoryItems/demo_tablea', {
  name: 'Demo regular tablea', category: 'tablea', variant: 'regular_tablea', unit: 'pcs',
  sizeG: 100, quantityOnHand: 80, reorderLevel: 50,
});
add('inventoryItems/demo_pouches', {
  name: 'Demo tablea pouches', category: 'packaging', variant: 'pouch', unit: 'pcs',
  quantityOnHand: 0, reorderLevel: 100,
});
add('inventoryItems/demo_stickers', {
  name: 'Demo product stickers', category: 'packaging', variant: 'sticker', unit: 'pcs',
  quantityOnHand: 800, reorderLevel: 200,
});
add('inventoryItems/demo_dried_beans_ok', {
  name: 'Demo premium dried beans', category: 'bean', variant: 'dried', unit: 'g',
  quantityOnHand: 250000, reorderLevel: 100000,
});

for (const [index, daysAgo, durationDays] of [[1, 2, 6], [2, 5, 6], [3, 8, 7]]) {
  const started = new Date(now.getTime() - daysAgo * 86400000);
  const batchCode = `FB-${day(started)}-A${index}`;
  add(`fermentationBatches/demo_fermentation_${index}`, {
    userId: 'demo-seed', wetWeightG: 40000 + index * 5000,
    startedAt: stamp(started), durationHours: durationDays * 24,
    endsAt: stamp(new Date(started.getTime() + durationDays * 86400000)),
    status: 'fermenting', finalWeightG: null, stockMovementId: null, batchCode,
  });
}

const finishedStart = new Date(now.getTime() - 10 * 86400000);
const finishedCode = `FB-${day(finishedStart)}-A1`;
add('fermentationBatches/demo_legacy_finished', {
  userId: 'demo-seed', wetWeightG: 30000,
  startedAt: stamp(finishedStart), durationHours: 144,
  endsAt: stamp(new Date(finishedStart.getTime() + 6 * 86400000)),
  status: 'done', finalWeightG: 22000,
  completedAt: stamp(new Date(now.getTime() - 3 * 86400000)),
  stockMovementId: 'demo_fermentation_in', batchCode: finishedCode,
});

add('stockMovements/demo_fermentation_in', {
  itemId: 'demo_fermented_beans', itemName: 'Demo fermented cacao beans',
  userId: 'demo-seed', type: 'in', quantity: 22000,
  reason: 'Fermentation batch demo_legacy_finished',
  batchCode: finishedCode,
  fermentationBatchId: 'demo_legacy_finished',
  createdAt: stamp(new Date(now.getTime() - 3 * 86400000)),
});
add('stockMovements/demo_dried_out', {
  itemId: 'demo_dried_beans', itemName: 'Demo dried cacao beans', userId: 'demo-seed',
  type: 'out', quantity: 14000, reason: 'Production sample',
  createdAt: stamp(new Date(now.getTime() - 2 * 86400000)),
});
add('stockMovements/demo_stickers_in', {
  itemId: 'demo_stickers', itemName: 'Demo product stickers', userId: 'demo-seed',
  type: 'in', quantity: 300, reason: 'Packaging delivery',
  createdAt: stamp(new Date(now.getTime() - 86400000)),
});
add('stockCounts/demo_count_beans', {
  itemId: 'demo_dried_beans', userId: 'demo-seed', countedAt: stamp(new Date(now.getTime() - 86400000)),
  systemQuantity: 86000, countedQuantity: 86000, difference: 0,
});
add('stockCounts/demo_count_stickers', {
  itemId: 'demo_stickers', userId: 'demo-seed', countedAt: stamp(now),
  systemQuantity: 800, countedQuantity: 800, difference: 0,
});

add('productionRuns/demo_production_run', {
  userId: 'demo-seed', createdAt: stamp(new Date(now.getTime() - 4 * 86400000)),
  driedBeanItemId: 'demo_dried_beans', driedBeanWeightG: 5000,
  pouchItemId: 'demo_pouches', pouchCount: 10,
  stickerItemId: 'demo_stickers', stickerCount: 10,
  tableaItemId: 'demo_tablea', tableaCount: 10,
  movementIds: ['demo_production_run_beans', 'demo_production_run_pouches',
    'demo_production_run_stickers', 'demo_production_run_tablea'],
});
for (const [suffix, itemId, itemName, type, quantity] of [
  ['beans', 'demo_dried_beans', 'Demo dried cacao beans', 'out', 5000],
  ['pouches', 'demo_pouches', 'Demo tablea pouches', 'out', 10],
  ['stickers', 'demo_stickers', 'Demo product stickers', 'out', 10],
  ['tablea', 'demo_tablea', 'Demo regular tablea', 'in', 10],
]) {
  add(`stockMovements/demo_production_run_${suffix}`, {
    itemId, itemName, userId: 'demo-seed', type, quantity,
    reason: 'Production run demo_production_run',
    productionRunId: 'demo_production_run',
    createdAt: stamp(new Date(now.getTime() - 4 * 86400000)),
  });
}
add('dryingRuns/demo_drying_done', {
  userId: 'demo-seed', status: 'done',
  startedAt: stamp(new Date(now.getTime() - 6 * 86400000)),
  completedAt: stamp(new Date(now.getTime() - 4 * 86400000)),
  fermentedItemId: 'demo_fermented_beans', inputWeightG: 10000,
  driedItemId: 'demo_dried_beans', outputWeightG: 7000,
  movementIds: ['demo_drying_done_input', 'demo_drying_done_output'],
});
add('dryingRuns/demo_drying_active', {
  userId: 'demo-seed', status: 'drying',
  startedAt: stamp(new Date(now.getTime() - 86400000)),
  fermentedItemId: 'demo_fermented_beans', inputWeightG: 5000,
  movementIds: [],
});
for (const [suffix, itemId, itemName, type, quantity] of [
  ['input', 'demo_fermented_beans', 'Demo fermented cacao beans', 'out', 10000],
  ['output', 'demo_dried_beans', 'Demo dried cacao beans', 'in', 7000],
]) {
  add(`stockMovements/demo_drying_done_${suffix}`, {
    itemId, itemName, userId: 'demo-seed', type, quantity,
    reason: 'Drying run demo_drying_done', dryingRunId: 'demo_drying_done',
    createdAt: stamp(new Date(now.getTime() - 4 * 86400000)),
  });
}

const missing = [];
for (const [path, data] of docs) {
  const response = await fetch(`${base}/${path}`, { headers });
  if (response.status === 404) missing.push([path, data]);
  else if (!response.ok) throw new Error(`Could not inspect ${path}: ${response.status} ${await response.text()}`);
}
if (missing.length) {
  const writes = missing.map(([path, data]) => ({
    update: { name: `projects/${project}/databases/(default)/documents/${path}`, fields: fields(data) },
    currentDocument: { exists: false },
  }));
  const response = await fetch(`${base}:commit`, {
    method: 'POST', headers, body: JSON.stringify({ writes }),
  });
  if (!response.ok) throw new Error(`Seed failed: ${response.status} ${await response.text()}`);
}
console.log(`Seeded ${missing.length} demo documents; ${docs.size - missing.length} already existed.`);
