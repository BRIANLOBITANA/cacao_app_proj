// Read-only by default. Apply requires the digest from a fresh reviewed manifest.
// node tool/replace_demo_with_examples.mjs --project cacao-app-9e4c8
// node tool/replace_demo_with_examples.mjs --project cacao-app-9e4c8 --apply DIGEST
import {createRequire} from 'node:module';
import {createHash} from 'node:crypto';
import {fileURLToPath} from 'node:url';
import {dirname, join} from 'node:path';
import {readFile} from 'node:fs/promises';

const seedCode = 'SAMP2345';
const seedIds = Array.from({length: 7}, (_, i) => `REQ-${seedCode}-20261210-${String(i + 1).padStart(4, '0')}`);
const exampleId = 'REQ-VTBDBZ8Q-20261210-9001';
const migratedId = 'REQ-VTBDBZ8Q-20261210-9002';
const topCollections = ['activityLogs', 'alerts', 'consolidators', 'demoSeeds', 'deviceCodes',
  'dryingRuns', 'fermentationBatches', 'forecasts', 'harvestRecords', 'inspections',
  'inventoryItems', 'productionRuns', 'requisitions', 'scans', 'stockCounts',
  'stockMovements', 'suppliers', 'users'];
const replacement = {
  demo_beans_fermented: 'operational_fermented_beans',
  demo_pouch_low_stock: 'example_pouches',
  demo_tablea_regular: 'example_tablea_regular',
  demo_regular: 'example_supplier',
  demo_active: 'example_consolidator',
  '[DEMO] Fermented cacao beans': 'Fermented cacao beans',
  '[DEMO] Packaging pouch': '[EXAMPLE] Packaging pouch',
  '[DEMO] Regular tablea': '[EXAMPLE] Regular tablea',
  '[DEMO] Regular Supplier': '[EXAMPLE] Regular Supplier',
  '[DEMO] Active Consolidator': '[EXAMPLE] Active Consolidator',
};

const args = process.argv.slice(2);
const option = name => args[args.indexOf(name) + 1];
const project = option('--project');
const applyDigest = args.includes('--apply') ? option('--apply') : null;
const emulator = process.env.FIRESTORE_EMULATOR_HOST;
if (!project || (!emulator && project !== 'cacao-app-9e4c8') ||
    (applyDigest && !/^[a-f0-9]{64}$/.test(applyDigest))) {
  throw new Error('Pass --project cacao-app-9e4c8; apply requires --apply SHA256.');
}

const require = createRequire(import.meta.url);
let token = 'owner';
if (!emulator) {
  const cli = process.env.FIREBASE_TOOLS_DIR ?? join(process.env.APPDATA, 'npm', 'node_modules', 'firebase-tools', 'lib');
  const auth = require(join(cli, 'auth.js'));
  auth.setActiveAccount({}, auth.getProjectDefaultAccount(process.cwd()));
  token = await require(join(cli, 'apiv2.js')).getAccessToken();
}
const root = `projects/${project}/databases/(default)/documents`;
const base = emulator ? `http://${emulator}/v1/${root}` : `https://firestore.googleapis.com/v1/${root}`;
const authBase = emulator
  ? `http://${process.env.FIREBASE_AUTH_EMULATOR_HOST ?? '127.0.0.1:9099'}/identitytoolkit.googleapis.com`
  : 'https://identitytoolkit.googleapis.com';
const headers = {'Content-Type': 'application/json', Authorization: `Bearer ${token}`};

async function api(path, method = 'GET', body) {
  const response = await fetch(`${base}${path}`, {method, headers, body: body && JSON.stringify(body)});
  if (response.status === 404 && method === 'GET') return null;
  const data = await response.json();
  if (!response.ok) throw new Error(`${method} ${path}: ${response.status} ${JSON.stringify(data)}`);
  return data;
}
async function list(path) {
  const result = [];
  let page = '';
  do {
    const data = await api(`/${path}?pageSize=1000${page ? `&pageToken=${encodeURIComponent(page)}` : ''}`);
    result.push(...(data?.documents ?? []));
    page = data?.nextPageToken ?? '';
  } while (page);
  return result;
}
function decode(value) {
  if ('stringValue' in value) return value.stringValue;
  if ('integerValue' in value) return Number(value.integerValue);
  if ('booleanValue' in value) return value.booleanValue;
  if ('timestampValue' in value) return {timestamp: value.timestampValue};
  if ('nullValue' in value) return null;
  if ('arrayValue' in value) return (value.arrayValue.values ?? []).map(decode);
  if ('mapValue' in value) return Object.fromEntries(Object.entries(value.mapValue.fields ?? {}).map(([k,v]) => [k, decode(v)]));
  throw new Error(`Unsupported Firestore value ${JSON.stringify(value)}`);
}
function encode(value) {
  if (value === null) return {nullValue: 'NULL_VALUE'};
  if (value?.timestamp) return {timestampValue: value.timestamp};
  if (typeof value === 'string') return {stringValue: value};
  if (typeof value === 'number' && Number.isSafeInteger(value)) return {integerValue: String(value)};
  if (typeof value === 'boolean') return {booleanValue: value};
  if (Array.isArray(value)) return {arrayValue: {values: value.map(encode)}};
  if (typeof value === 'object') return {mapValue: {fields: fields(value)}};
  throw new Error(`Unsupported value ${value}`);
}
const fields = value => Object.fromEntries(Object.entries(value).map(([k,v]) => [k, encode(v)]));
const idOf = document => document.name.slice(`${root}/`.length);
const assert = (condition, message) => {if (!condition) throw new Error(message);};
function stable(value) {
  if (Array.isArray(value)) return value.map(stable);
  if (value && typeof value === 'object') {
    return Object.fromEntries(Object.keys(value).sort().map(key => [key, stable(value[key])]));
  }
  return value;
}
function replace(value) {
  if (typeof value === 'string') {
    for (const [oldText, newText] of Object.entries(replacement)) value = value.replaceAll(oldText, newText);
    return value;
  }
  if (Array.isArray(value)) return value.map(replace);
  if (value && typeof value === 'object' && !value.timestamp) {
    return Object.fromEntries(Object.entries(value).map(([k,v]) => [k, replace(v)]));
  }
  return value;
}
const doc = (path, data) => ({path, data});
const name = path => `${root}/${path}`;
function create(path, data, increments = []) {
  return {update: {name: name(path), fields: fields(data)},
    currentDocument: {exists: false},
    ...(increments.length ? {updateTransforms: increments.map(([fieldPath, amount]) =>
      ({fieldPath, increment: {integerValue: String(amount)}}))} : {})};
}
function update(path, before, data) {
  const changed = Object.fromEntries(Object.entries(data).filter(([k,v]) =>
    JSON.stringify(before.data[k]) !== JSON.stringify(v)));
  return Object.keys(changed).length ? {update: {name: name(path), fields: fields(changed)},
    updateMask: {fieldPaths: Object.keys(changed)},
    currentDocument: {updateTime: before.updateTime}} : null;
}
const remove = (path, before) => ({delete: name(path), currentDocument: {updateTime: before.updateTime}});

const snapshot = new Map();
async function collect(path) {
  for (const item of await list(path)) snapshot.set(idOf(item), {
    data: Object.fromEntries(Object.entries(item.fields ?? {}).map(([k,v]) => [k, decode(v)])),
    updateTime: item.updateTime,
  });
}
const collectionPage = await api(':listCollectionIds', 'POST', {pageSize: 1000});
const collections = [...new Set([...topCollections, ...(collectionPage.collectionIds ?? [])])];
for (const collection of collections) await collect(collection);
for (const id of seedIds) {
  const path = `requisitions/${id}`;
  for (const sub of ['items', 'reviews', 'assignments']) await collect(`${path}/${sub}`);
  for (const assignment of [...snapshot.keys()].filter(k => k.startsWith(`${path}/assignments/`) && k.split('/').length === 4)) {
    await collect(`${assignment}/receipts`);
    for (const receipt of [...snapshot.keys()].filter(k => k.startsWith(`${assignment}/receipts/`) && k.split('/').length === 6)) {
      await collect(`${receipt}/receivings`);
    }
  }
}
for (const [path] of snapshot) {
  if (path.startsWith('requisitions/') && path.split('/').length === 2 && !seedIds.includes(path.split('/')[1])) {
    for (const sub of ['items', 'reviews', 'assignments']) await collect(`${path}/${sub}`);
    for (const assignment of [...snapshot.keys()].filter(k => k.startsWith(`${path}/assignments/`) && k.split('/').length === 4)) {
      await collect(`${assignment}/receipts`);
      for (const receipt of [...snapshot.keys()].filter(k => k.startsWith(`${assignment}/receipts/`) && k.split('/').length === 6)) {
        await collect(`${receipt}/receivings`);
      }
    }
  }
}
const marker = snapshot.get('demoSeeds/requisitions_v1')?.data;
assert(marker?.officerUid && marker?.adminUid, 'Expected the original demo seed marker.');
const lookupResponse = await fetch(`${authBase}/v1/projects/${project}/accounts:lookup`, {
  method: 'POST', headers, body: JSON.stringify({localId: [marker.officerUid]}),
});
assert(lookupResponse.ok, `Could not inspect demo Auth account: ${lookupResponse.status}`);
const authAccount = (await lookupResponse.json()).users?.find(u => u.localId === marker.officerUid);
assert(authAccount?.email?.includes('demo'), 'Demo Auth account is missing or has changed identity.');
const now = {timestamp: new Date(Date.parse(snapshot.get(`requisitions/${seedIds[2]}`).updateTime)
  + 1000).toISOString()};
for (const id of seedIds) assert(snapshot.has(`requisitions/${id}`), `Missing seeded requisition ${id}.`);
const staff = [...snapshot].filter(([p,d]) => p.startsWith('users/') && d.data.role === 'procurement_officer' && p !== `users/${marker.officerUid}`);
assert(staff.length === 1, 'Expected one non-demo procurement officer for examples.');
const staffUid = staff[0][0].split('/')[1];
const staffName = staff[0][1].data.name;
assert(snapshot.has(`deviceCodes/${exampleId.split('-')[1]}`), 'Example officer device code is missing.');
for (const path of ['inventoryItems/operational_fermented_beans','inventoryItems/example_pouches',
  'inventoryItems/example_tablea_regular','suppliers/example_supplier',
  'consolidators/example_consolidator',`requisitions/${exampleId}`,`requisitions/${migratedId}`]) {
  assert(!snapshot.has(path), `Replacement path already exists: ${path}`);
}

const realBatchMovements = [...snapshot].filter(([path, entry]) => path.startsWith('stockMovements/') &&
  entry.data.itemId === 'demo_beans_fermented' && entry.data.reason?.startsWith('Fermentation batch ') &&
  snapshot.get(`fermentationBatches/${entry.data.reason.slice('Fermentation batch '.length)}`)?.data.stockMovementId === path.split('/')[1]);
const otherBeanMovements = [...snapshot].filter(([path, entry]) => path.startsWith('stockMovements/') &&
  entry.data.itemId === 'demo_beans_fermented' &&
  !entry.data.receiptPath?.startsWith(`requisitions/${seedIds[6]}/`));
assert(otherBeanMovements.length === realBatchMovements.length &&
  otherBeanMovements.every(([path]) => realBatchMovements.some(([linked]) => linked === path)),
  'Unaccounted operational movement on demo beans; review stock before migrating.');
assert(![...snapshot].some(([path, entry]) => path.startsWith('stockMovements/') &&
  ['demo_pouch_low_stock','demo_tablea_regular'].includes(entry.data.itemId) &&
  !entry.data.receiptPath?.startsWith(`requisitions/${seedIds[6]}/`)),
  'Unaccounted operational movement on another demo item.');
const operationalGrams = realBatchMovements.reduce((n,[,d]) => n + d.data.quantity, 0);
assert(operationalGrams > 0, 'No linked operational fermentation stock found.');
const latestMovement = realBatchMovements.sort((a,b) => a[1].data.createdAt.timestamp.localeCompare(b[1].data.createdAt.timestamp)).at(-1)[0].split('/')[1];

const deletes = new Set(['demoSeeds/requisitions_v1','demoSeeds/requisitions_v1_reconciled',
  'inventoryItems/demo_beans_fermented','inventoryItems/demo_pouch_low_stock','inventoryItems/demo_tablea_regular',
  'suppliers/demo_regular','consolidators/demo_active',`users/${marker.officerUid}`]);
for (const [path, entry] of snapshot) {
  if (seedIds.some(id => path === `requisitions/${id}` || path.startsWith(`requisitions/${id}/`))) deletes.add(path);
  if (path.startsWith('scans/') && seedIds.includes(entry.data.requisitionId)) deletes.add(path);
  if (path.startsWith('activityLogs/') && seedIds.includes(entry.data.entityId)) deletes.add(path);
  if (path.startsWith('stockMovements/') && entry.data.receiptPath?.startsWith(`requisitions/${seedIds[6]}/`)) deletes.add(path);
  if (path.startsWith('deviceCodes/') && entry.data.registeredBy === marker.officerUid) deletes.add(path);
  if (['inventoryItems','stockMovements','stockCounts','productionRuns','dryingRuns','fermentationBatches'].includes(path.split('/')[0]) && entry.data.isDemo === true) deletes.add(path);
}
const username = await api('/usernames/demo.procurement');
if (username) snapshot.set('usernames/demo.procurement', {
  data: Object.fromEntries(Object.entries(username.fields ?? {}).map(([k,v]) => [k,decode(v)])),
  updateTime: username.updateTime,
}), deletes.add('usernames/demo.procurement');

const created = [];
created.push(create('inventoryItems/operational_fermented_beans', {
  name: 'Fermented cacao beans', category: 'bean', variant: 'fermented', sizeG: null,
  unit: 'g', reorderLevel: snapshot.get('inventoryItems/demo_beans_fermented').data.reorderLevel,
  lastMovementId: latestMovement,
}, [['quantityOnHand', operationalGrams]]));
created.push(create('inventoryItems/example_pouches', {
  name: '[EXAMPLE] Packaging pouch', category: 'packaging', variant: 'pouch', sizeG: null,
  unit: 'pcs', reorderLevel: 10, lastMovementId: 'purchase_example-assignment_example-delivery',
}, [['quantityOnHand', 25]]));
created.push(create('inventoryItems/example_tablea_regular', {
  name: '[EXAMPLE] Regular tablea', category: 'tablea', variant: 'regular_tablea', sizeG: 35,
  unit: 'pcs', quantityOnHand: 0, reorderLevel: 5,
}));
created.push(create('suppliers/example_supplier',
  replace(snapshot.get('suppliers/demo_regular').data)));
created.push(create('consolidators/example_consolidator',
  replace(snapshot.get('consolidators/demo_active').data)));

const flow = `requisitions/${exampleId}`;
const flowAssignment = `${flow}/assignments/example-assignment`;
const flowReceipt = `${flowAssignment}/receipts/example-receipt`;
const scanBase64 = (await readFile(join(dirname(fileURLToPath(import.meta.url)),
  'example_approval.jpg'))).toString('base64');
created.push(create(flow, {requisitionNo: exampleId, triggerType: 'weekly_schedule',
  preparedBy: staffUid, preparedByName: staffName, status: 'reconciled',
  notes: '[EXAMPLE] Fictional completed purchase and delivery for training.', createdAt: now,
  itemIds: ['line-1'], assignmentIds: ['example-assignment'], openAssignmentCount: 0,
  lastAssignmentId: 'example-assignment', revision: 6}));
created.push(create(`${flow}/items/line-1`, {itemId: 'example_pouches', itemName: '[EXAMPLE] Packaging pouch',
  quantityRequested: 25, estimatedUnitPrice: 200}));
created.push(create(`${flow}/reviews/round-3`, {decision: 'approved', reviewerName: '[EXAMPLE] Paper Manager',
  recordedBy: marker.adminUid, scanIds: ['example-scan-9001'],
  remarks: '[EXAMPLE] Fictional training approval; page is unsigned.', decidedAt: now}));
created.push(create('scans/example-scan-9001', {requisitionId: exampleId,
  reviewId: 'round-3', page: 1, mimeType: 'image/jpeg', dataBase64: scanBase64,
  createdAt: now}));
created.push(create(flowAssignment, {consolidatorId: 'example_consolidator',
  consolidatorName: '[EXAMPLE] Active Consolidator', supplierId: 'example_supplier',
  supplierName: '[EXAMPLE] Regular Supplier', assignedAt: now, status: 'reconciled',
  receiptIds: ['example-receipt'], reconciledReceiptIds: ['example-receipt'],
  amountIssued: 5000, issuedByName: '[EXAMPLE] Cashier', issuedRecordedBy: marker.adminUid,
  acknowledgmentReceiptNo: 'EXAMPLE-ACK-001', issuedAt: now, amountReturned: 0,
  reconciledByName: '[EXAMPLE] Reconciler', reconciledRecordedBy: marker.adminUid, reconciledAt: now}));
created.push(create(flowReceipt, {receiptNo: 'EXAMPLE-RCPT-001', itemId: 'example_pouches',
  itemName: '[EXAMPLE] Packaging pouch', quantity: 25, unitPrice: 200,
  receivedQuantity: 25, lastReceivingId: 'example-delivery'}));
created.push(create(`${flowReceipt}/receivings/example-delivery`, {
  quantity: 25, recordedBy: marker.adminUid, receivedAt: now,
  note: '[EXAMPLE] Fictional full delivery.'}));
created.push(create('stockMovements/purchase_example-assignment_example-delivery', {
  itemId: 'example_pouches', itemName: '[EXAMPLE] Packaging pouch', userId: marker.adminUid,
  type: 'in', quantity: 25, reason: 'Received purchase receipt EXAMPLE-RCPT-001',
  receiptPath: flowReceipt, receivingId: 'example-delivery', createdAt: now}));
for (const [action, revision] of [['create',1],['submit',2],['approve',3],['assign',4],['purchase',5],['reconcile',6]]) {
  created.push(create(`activityLogs/${exampleId}_${action}_${revision}`, {userId: staffUid,
    action, entityType: 'requisition', entityId: exampleId, oldValues: null, newValues: null,
    description: `[EXAMPLE] Fictional requisition ${action}.`, createdAt: now}));
}

const oldThird = snapshot.get(`requisitions/${seedIds[2]}`)?.data;
const staffAssignments = [...snapshot].filter(([path]) => path.startsWith(`requisitions/${seedIds[2]}/assignments/`) && path.split('/').length === 4)
  .sort(([a],[b]) => a.localeCompare(b));
assert(staffAssignments.length === 2 && staffAssignments.every(([,d]) => d.data.status === 'assigned'),
  'Seeded requisition staff assignments changed; review migration.');
const migrated = `requisitions/${migratedId}`;
created.push(create(migrated, {requisitionNo: migratedId, triggerType: oldThird.triggerType,
  preparedBy: staffUid, preparedByName: staffName, status: 'approved',
  notes: '[EXAMPLE] Preserved staff assignments from an earlier sample request.', createdAt: now,
  itemIds: ['line-1'], assignmentIds: staffAssignments.map(([p]) => p.split('/').at(-1)),
  openAssignmentCount: staffAssignments.length, lastAssignmentId: staffAssignments.at(-1)[0].split('/').at(-1),
  revision: 5}));
created.push(create(`${migrated}/items/line-1`, replace(snapshot.get(`requisitions/${seedIds[2]}/items/line-1`).data)));
created.push(create(`${migrated}/reviews/round-3`, {decision: 'approved', reviewerName: '[EXAMPLE] Paper Manager',
  recordedBy: marker.adminUid, scanIds: ['example-scan-9002'],
  remarks: '[EXAMPLE] Original sample scan replaced with an unsigned example page.', decidedAt: now}));
created.push(create('scans/example-scan-9002', {requisitionId: migratedId,
  reviewId: 'round-3', page: 1, mimeType: 'image/jpeg', dataBase64: scanBase64,
  createdAt: now}));
for (const [path, entry] of staffAssignments) {
  created.push(create(`${migrated}/assignments/${path.split('/').at(-1)}`, replace(entry.data)));
}
for (const [path, entry] of [...snapshot].sort(([a],[b]) => a.localeCompare(b))) {
  if (path.startsWith('activityLogs/') && entry.data.entityId === seedIds[2] &&
      !entry.data.description?.startsWith('[DEMO]')) {
    const action = entry.data.action;
    const revision = Number(path.split('_').at(-1));
    created.push(create(`activityLogs/${migratedId}_${action}_${revision}`, {
      ...entry.data, entityId: migratedId,
      description: entry.data.description.replaceAll(seedIds[2], migratedId),
    }));
  }
}
for (const [action, revision] of [['create',1],['submit',2],['approve',3]]) {
  created.push(create(`activityLogs/${migratedId}_${action}_${revision}`, {userId: staffUid,
    action, entityType: 'requisition', entityId: migratedId, oldValues: null, newValues: null,
    description: `[EXAMPLE] Preserved request ${action}.`, createdAt: now}));
}

const updated = [];
for (const [path, entry] of snapshot) {
  if (deletes.has(path) || path.startsWith('users/') || path.startsWith('deviceCodes/')) continue;
  const write = update(path, entry, replace(entry.data));
  if (write) updated.push(write);
  const after = replace(entry.data);
  assert(!/demo_|\[DEMO\]|SAMP2345/.test(JSON.stringify(after)),
    `Unresolved demo reference in ${path}`);
}
const deleted = [...deletes].sort().map(path => {
  assert(snapshot.has(path), `Missing deletion target ${path}`);
  return remove(path, snapshot.get(path));
});
updated.sort((a,b) => a.update.name.localeCompare(b.update.name));
const writes = [...created, ...updated, ...deleted];
assert(writes.length <= 500, 'Migration exceeds one Firestore commit.');
const planned = {
  project, authDeleteUid: marker.officerUid, authDeleteEmail: authAccount.email, operationalGrams,
  counts: {create: created.length, update: updated.length, delete: deleted.length},
  create: created.map(w => w.update.name.slice(`${root}/`.length)),
  update: updated.map(w => w.update.name.slice(`${root}/`.length)),
  delete: [...deletes].sort(),
  createWrites: created.map(w => ({path: w.update.name.slice(`${root}/`.length),
    fields: Object.fromEntries(Object.entries(w.update.fields).map(([key,value]) => [
      key, key === 'dataBase64' ? {sourceFile: 'tool/example_approval.jpg',
        sha256: createHash('sha256').update(Buffer.from(value.stringValue, 'base64')).digest('hex'),
        byteLength: Buffer.from(value.stringValue, 'base64').length} : value,
    ])), transforms: w.updateTransforms ?? []})),
  updateWrites: updated.map(w => ({path: w.update.name.slice(`${root}/`.length),
    fields: w.update.fields, updateTime: w.currentDocument.updateTime})),
  values: {operational_fermented_beans: operationalGrams, example_pouches: 25,
    example_tablea_regular: 0, exampleReceiptCentavos: 5000},
  replacementRecords: Object.fromEntries(created.filter(w => [
    'inventoryItems/operational_fermented_beans', 'inventoryItems/example_pouches',
    'inventoryItems/example_tablea_regular', 'suppliers/example_supplier',
    'consolidators/example_consolidator', `requisitions/${exampleId}`,
    `requisitions/${migratedId}`, flowReceipt,
  ].includes(w.update.name.slice(`${root}/`.length))).map(w => [
    w.update.name.slice(`${root}/`.length), w.update.fields,
  ])),
};
const relevantPaths = new Set([...deletes,
  ...updated.map(w => w.update.name.slice(`${root}/`.length)),
  ...realBatchMovements.map(([path]) => path),
  ...realBatchMovements.map(([,d]) => `fermentationBatches/${d.data.reason.slice('Fermentation batch '.length)}`),
  `users/${staffUid}`, `deviceCodes/${exampleId.split('-')[1]}`]);
for (const path of [...relevantPaths]) {
  if (path.startsWith('requisitions/') && path.split('/').length > 2) {
    relevantPaths.add(path.split('/').slice(0,2).join('/'));
  }
}
const fingerprint = [...snapshot].filter(([path]) => relevantPaths.has(path))
  .sort(([a],[b]) => a.localeCompare(b)).map(([path,d]) => [path,d.updateTime,d.data]);
const authIdentity = {localId: authAccount.localId, email: authAccount.email,
  disabled: authAccount.disabled ?? false};
planned.readPreconditions = fingerprint.map(([path, updateTime]) => ({path, updateTime}));
const hashWrites = writes.map(write => write.updateMask
  ? {...write, updateMask: {fieldPaths: [...write.updateMask.fieldPaths].sort()}}
  : write);
const digest = createHash('sha256').update(JSON.stringify(stable({fingerprint, authIdentity,
  writes: hashWrites}))).digest('hex');
console.log(JSON.stringify({...planned, digest}, null, 2));
if (!applyDigest) process.exit(0);
assert(applyDigest === digest, 'Live documents changed since the reviewed manifest. Do not apply.');
await api(':commit', 'POST', {writes});
const authResponse = await fetch(`${authBase}/v1/projects/${project}/accounts:batchDelete`, {
  method: 'POST', headers, body: JSON.stringify({localIds: [marker.officerUid], force: true}),
});
const authResult = await authResponse.json();
if (!authResponse.ok || authResult.errors?.length) {
  throw new Error(`Firestore migration committed, but demo Auth account deletion failed: ${JSON.stringify(authResult)}`);
}
console.log('Migration committed and demo Auth account deleted.');
