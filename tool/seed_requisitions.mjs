// Repeatable, create-only Firestore demo seed. Run with an existing demo Auth UID.
// node tool/seed_requisitions.mjs --project cacao-app-9e4c8 --officer-uid UID --admin-uid UID
import {createRequire} from 'node:module';
import {readFile} from 'node:fs/promises';
import {fileURLToPath} from 'node:url';
import {dirname, join} from 'node:path';

const args = Object.fromEntries(process.argv.slice(2).reduce((pairs, value, i, all) => {
  if (value.startsWith('--')) pairs.push([value.slice(2), all[i + 1]]);
  return pairs;
}, []));
const project = args.project;
const officerUid = args['officer-uid'];
const adminUid = args['admin-uid'];
const emulator = process.env.FIRESTORE_EMULATOR_HOST;
if (!project || !officerUid || !adminUid || (!emulator && project !== 'cacao-app-9e4c8')) {
  throw new Error('Pass --project cacao-app-9e4c8 --officer-uid UID --admin-uid UID (or set FIRESTORE_EMULATOR_HOST for a test project).');
}

const require = createRequire(import.meta.url);
let token = emulator ? 'owner' : undefined;
if (!emulator) {
  const cli = process.env.FIREBASE_TOOLS_DIR ?? join(process.env.APPDATA, 'npm', 'node_modules', 'firebase-tools', 'lib');
  const auth = require(join(cli, 'auth.js'));
  auth.setActiveAccount({}, auth.getProjectDefaultAccount(process.cwd()));
  token = (await require(join(cli, 'apiv2.js')).getAccessToken());
}
const root = `projects/${project}/databases/(default)/documents`;
const base = emulator ? `http://${emulator}/v1/${root}` : `https://firestore.googleapis.com/v1/${root}`;
const ts = value => ({__timestamp: value});
const at = (hour, minute = 0) => ts(`2026-12-10T${String(hour).padStart(2, '0')}:${String(minute).padStart(2, '0')}:00+08:00`);
const encode = value => {
  if (value === null) return {nullValue: 'NULL_VALUE'};
  if (value?.__timestamp) return {timestampValue: value.__timestamp};
  if (typeof value === 'string') return {stringValue: value};
  if (typeof value === 'number' && Number.isInteger(value)) return {integerValue: String(value)};
  if (typeof value === 'boolean') return {booleanValue: value};
  if (Array.isArray(value)) return {arrayValue: {values: value.map(encode)}};
  if (typeof value === 'object') return {mapValue: {fields: fields(value)}};
  throw new Error(`Unsupported Firestore value: ${value}`);
};
const fields = object => Object.fromEntries(Object.entries(object).map(([k, v]) => [k, encode(v)]));
const decode = value => {
  if ('stringValue' in value) return value.stringValue;
  if ('integerValue' in value) return Number(value.integerValue);
  if ('booleanValue' in value) return value.booleanValue;
  if ('timestampValue' in value) return value.timestampValue;
  if ('nullValue' in value) return null;
  if ('arrayValue' in value) return (value.arrayValue.values ?? []).map(decode);
  if ('mapValue' in value) return Object.fromEntries(Object.entries(value.mapValue.fields ?? {}).map(([k, v]) => [k, decode(v)]));
  throw new Error(`Unsupported Firestore field: ${JSON.stringify(value)}`);
};
const docName = path => `${root}/${path}`;
async function api(path, method = 'GET', body) {
  const response = await fetch(`${base}${path}`, {
    method,
    headers: {'Content-Type': 'application/json', ...(token ? {Authorization: `Bearer ${token}`} : {})},
    body: body && JSON.stringify(body),
  });
  if (response.status === 404 && method === 'GET') return null;
  const result = await response.json();
  if (!response.ok) throw new Error(`${method} ${path}: ${response.status} ${JSON.stringify(result)}`);
  return result;
}
const get = async path => {
  const result = await api(`/${path}`);
  return result && {data: Object.fromEntries(Object.entries(result.fields ?? {}).map(([k, v]) => [k, decode(v)])), updateTime: result.updateTime};
};
const create = (path, data) => ({update: {name: docName(path), fields: fields(data)}, currentDocument: {exists: false}});
const update = (path, data, updateTime, transforms = []) => ({
  update: {name: docName(path), fields: fields(data)},
  updateMask: {fieldPaths: Object.keys(data)},
  updateTransforms: transforms,
  currentDocument: {updateTime},
});
const commit = writes => api(':commit', 'POST', {writes});
const assert = (condition, message) => {if (!condition) throw new Error(message);};

const code = 'SAMP2345';
const statuses = ['draft', 'submitted', 'approved', 'denied', 'cancelled', 'purchased', 'reconciled'];
const req = index => `REQ-${code}-20261210-${String(index + 1).padStart(4, '0')}`;
const item = {beans: 'demo_beans_fermented', tablea: 'demo_tablea_regular', pouch: 'demo_pouch_low_stock'};
const inventory = [
  [item.beans, {name: '[DEMO] Fermented cacao beans', category: 'bean', variant: 'fermented', sizeG: null, unit: 'g', quantityOnHand: 300, reorderLevel: 500}],
  [item.tablea, {name: '[DEMO] Regular tablea', category: 'tablea', variant: 'regular_tablea', sizeG: 35, unit: 'pcs', quantityOnHand: 10, reorderLevel: 5}],
  [item.pouch, {name: '[DEMO] Packaging pouch', category: 'packaging', variant: 'pouch', sizeG: null, unit: 'pcs', quantityOnHand: 5, reorderLevel: 20}],
];
const line = (id, itemId, name, quantity, price) => [id, {itemId, itemName: name, quantityRequested: quantity, estimatedUnitPrice: price}];
const lines = [
  [line('line-1', item.pouch, '[DEMO] Packaging pouch', 50, 200)],
  [line('line-1', item.beans, '[DEMO] Fermented cacao beans', 1000, 10)],
  [line('line-1', item.tablea, '[DEMO] Regular tablea', 20, 300)],
  [line('line-1', item.beans, '[DEMO] Fermented cacao beans', 800, 12)],
  [line('line-1', item.pouch, '[DEMO] Packaging pouch', 40, 200)],
  [line('line-1', item.beans, '[DEMO] Fermented cacao beans', 1000, 10)],
  [line('line-1', item.beans, '[DEMO] Fermented cacao beans', 2000, 10), line('line-2', item.tablea, '[DEMO] Regular tablea', 30, 300)],
];
const triggers = ['low_stock_alert', 'urgent_request', 'weekly_schedule', 'urgent_request', 'lean_season_stockpile', 'urgent_request', 'weekly_schedule'];
const notes = [
  '[DEMO] Draft low-stock request. Packaging pouch is below its reorder level.',
  '[DEMO] Submitted request awaiting a paper manager decision.',
  '[DEMO] Approved request with a sample signed-page scan; ready for assignment.',
  '[DEMO] Denied request; send it back for revision or cancel it.',
  '[DEMO] Cancelled after denial; the review remains in history.',
  '[DEMO] Purchased through a regular supplier. Receipts differ from cash issued by PHP 50.00; reconcile with explicit confirmation.',
  '[DEMO] Purchased at a walk-in market and fully reconciled with a balanced cash result.',
];
const revisions = [1, 2, 3, 3, 4, 5, 5];
const assigned = i => `demo-assignment-${i + 1}`;
const receipt = i => `demo-receipt-${i + 1}`;
const scan = (i, page) => `demo-scan-${i + 1}-${page}`;
const log = (i, action, revision, actor, time) => create(`activityLogs/${req(i)}_${action}_${revision}`, {
  userId: actor, action, entityType: 'requisition', entityId: req(i),
  oldValues: null, newValues: {revision},
  description: `[DEMO] ${req(i)} ${action.replaceAll('_', ' ')}.`, createdAt: time,
});

const existingMarker = await get('demoSeeds/requisitions_v1');
if (!existingMarker) {
  const admin = await get(`users/${adminUid}`);
  assert(admin?.data.role === 'admin' || (emulator && !admin), 'Admin UID must point to an existing admin profile.');
  const officer = await get(`users/${officerUid}`);
  assert(!officer, 'The demo officer profile already exists without the seed marker; refusing to overwrite it.');
  for (const path of ['deviceCodes/SAMP2345', 'suppliers/demo_regular', 'consolidators/demo_active',
    ...inventory.map(([id]) => `inventoryItems/${id}`), ...statuses.map((_, i) => `requisitions/${req(i)}`)]) {
    assert(!(await get(path)), `Fixed demo path already exists: ${path}`);
  }
  const jpeg = (await readFile(join(dirname(fileURLToPath(import.meta.url)), 'demo_approval.jpg'))).toString('base64');
  const writes = [
    ...(emulator && !admin ? [create(`users/${adminUid}`, {name: 'Demo Admin', username: 'demo.admin',
      email: 'demo.admin@cacao-app.example', role: 'admin', createdAt: at(8)})] : []),
    create('demoSeeds/requisitions_v1', {label: 'DEMO requisitions v1', officerUid, adminUid, createdAt: at(8)}),
    create(`users/${officerUid}`, {name: 'Demo Procurement Officer', username: 'demo.procurement',
      email: 'demo.procurement@cacao-app.example', role: 'procurement_officer', createdAt: at(8),
      notificationPreferences: {requisitions: true, lowStock: true, fermentation: true, quality: true}}),
    create(`deviceCodes/${code}`, {createdAt: at(8), registeredBy: officerUid}),
    create('consolidators/demo_active', {name: '[DEMO] Active Consolidator', phone: null, isActive: true}),
    create('suppliers/demo_regular', {name: '[DEMO] Regular Supplier', phone: null, isRegular: true, currentGrade: 'A'}),
    ...inventory.map(([id, data]) => create(`inventoryItems/${id}`, data)),
  ];
  for (let i = 0; i < statuses.length; i++) {
    const id = req(i);
    const hasAssignment = i >= 5;
    writes.push(create(`requisitions/${id}`, {
      requisitionNo: id, triggerType: triggers[i], preparedBy: officerUid,
      preparedByName: 'Demo Procurement Officer', notes: notes[i],
      status: i === 6 ? 'purchased' : statuses[i], createdAt: at(8, i + 1),
      itemIds: lines[i].map(([lineId]) => lineId), assignmentIds: hasAssignment ? [assigned(i)] : [],
      openAssignmentCount: hasAssignment ? 1 : 0, ...(hasAssignment ? {lastAssignmentId: assigned(i)} : {}),
      revision: revisions[i],
    }));
    for (const [lineId, data] of lines[i]) writes.push(create(`requisitions/${id}/items/${lineId}`, data));
    writes.push(log(i, 'create', 1, officerUid, at(8, i + 1)));
    if (i >= 1) writes.push(log(i, 'submit', 2, officerUid, at(9, i + 1)));
    if (i >= 2) {
      const denied = i === 3 || i === 4;
      const pages = denied ? [] : i === 6 ? [scan(i, 1), scan(i, 2)] : [scan(i, 1)];
      writes.push(create(`requisitions/${id}/reviews/round-3`, {
        decision: denied ? 'denied' : 'approved', reviewerName: 'Demo Paper Manager',
        recordedBy: adminUid, scanIds: pages,
        remarks: denied ? '[DEMO] Please revise the quantities.' : '[DEMO] Approved on paper; sample pages.',
        decidedAt: at(10, i + 1),
      }));
      for (let page = 0; page < pages.length; page++) writes.push(create(`scans/${pages[page]}`, {
        requisitionId: id, reviewId: 'round-3', page: page + 1,
        mimeType: 'image/jpeg', dataBase64: jpeg, createdAt: at(10, i + 1),
      }));
      writes.push(log(i, denied ? 'deny' : 'approve', 3, adminUid, at(10, i + 1)));
    }
    if (i === 4) writes.push(log(i, 'cancel', 4, adminUid, at(11, i + 1)));
    if (hasAssignment) {
      const a = assigned(i);
      const walkin = i === 6;
      const receiptIds = walkin ? ['demo-receipt-7a', 'demo-receipt-7b'] : [receipt(i)];
      writes.push(create(`requisitions/${id}/assignments/${a}`, {
        consolidatorId: 'demo_active', consolidatorName: '[DEMO] Active Consolidator',
        supplierId: walkin ? 'walkin' : 'demo_regular',
        supplierName: walkin ? 'Walk-in' : '[DEMO] Regular Supplier',
        assignedAt: at(11, i + 1), status: 'issued', receiptIds,
        amountIssued: walkin ? 30000 : 15000, issuedByName: 'Demo Cashier',
        issuedRecordedBy: adminUid, acknowledgmentReceiptNo: walkin ? null : 'DEMO-ACK-0001',
        issuedAt: at(12, i + 1), amountReturned: null,
        reconciledByName: null, reconciledRecordedBy: null, reconciledAt: null,
      }));
      const purchasedLines = walkin
        ? [[receiptIds[0], 'DEMO-MKT-0001', item.beans, '[DEMO] Fermented cacao beans', 2000, 10],
          [receiptIds[1], 'DEMO-MKT-0001', item.tablea, '[DEMO] Regular tablea', 30, 300]]
        : [[receiptIds[0], 'DEMO-REG-0001', item.beans, '[DEMO] Fermented cacao beans', 1000, 10]];
      for (const [rid, no, itemId, name, quantity, unitPrice] of purchasedLines) {
        writes.push(create(`requisitions/${id}/assignments/${a}/receipts/${rid}`, {
          receiptNo: no, itemId, itemName: name, quantity, unitPrice,
        }));
      }
      writes.push(log(i, 'assign', 4, adminUid, at(11, i + 1)));
      writes.push(log(i, 'purchase', 5, officerUid, at(13, i + 1)));
    }
  }
  await commit(writes);
  console.log(`Created ${writes.length} demo documents in one batch.`);
} else {
  assert(existingMarker.data.officerUid === officerUid && existingMarker.data.adminUid === adminUid,
    'Seed marker belongs to different staff UIDs; no writes made.');
  console.log('Demo seed already exists; leaving existing documents untouched.');
}

const finalMarker = await get('demoSeeds/requisitions_v1_reconciled');
if (!finalMarker) {
  const id = req(6);
  const a = assigned(6);
  const header = await get(`requisitions/${id}`);
  const assignment = await get(`requisitions/${id}/assignments/${a}`);
  const beans = await get(`inventoryItems/${item.beans}`);
  const tablea = await get(`inventoryItems/${item.tablea}`);
  assert(header?.data.status === 'purchased' && header.data.revision === 5 && assignment?.data.status === 'issued',
    'Reconciled demo was edited before finalization; no stock writes made.');
  assert(beans?.data.quantityOnHand === 300 && tablea?.data.quantityOnHand === 10,
    'Demo inventory was edited before finalization; no stock writes made.');
  const receiptIds = ['demo-receipt-7a', 'demo-receipt-7b'];
  assert(JSON.stringify(assignment.data.receiptIds) === JSON.stringify(receiptIds), 'Demo receipt list changed.');
  const moves = receiptIds.map((rid, index) => {
    const itemId = index === 0 ? item.beans : item.tablea;
    const name = index === 0 ? '[DEMO] Fermented cacao beans' : '[DEMO] Regular tablea';
    const quantity = index === 0 ? 2000 : 30;
    return create(`stockMovements/purchase_${a}_${rid}`, {
      itemId, itemName: name, userId: adminUid, type: 'in', quantity,
      reason: 'Purchase receipt DEMO-MKT-0001',
      receiptPath: `requisitions/${id}/assignments/${a}/receipts/${rid}`,
      purchaseTotal: quantity, createdAt: at(14, 6),
    });
  });
  await commit([
    ...moves,
    update(`inventoryItems/${item.beans}`, {lastMovementId: `purchase_${a}_${receiptIds[0]}`}, beans.updateTime,
      [{fieldPath: 'quantityOnHand', increment: {integerValue: '2000'}}]),
    update(`inventoryItems/${item.tablea}`, {lastMovementId: `purchase_${a}_${receiptIds[1]}`}, tablea.updateTime,
      [{fieldPath: 'quantityOnHand', increment: {integerValue: '30'}}]),
    update(`requisitions/${id}/assignments/${a}`, {
      status: 'reconciled', amountReturned: 1000, reconciledByName: 'Demo Reconciler',
      reconciledRecordedBy: adminUid, reconciledAt: at(14, 6), reconciledReceiptIds: receiptIds,
    }, assignment.updateTime),
    update(`requisitions/${id}`, {status: 'reconciled', revision: 6, openAssignmentCount: 0,
      lastAssignmentId: a}, header.updateTime),
    log(6, 'reconcile', 6, adminUid, at(14, 6)),
    create('demoSeeds/requisitions_v1_reconciled', {label: 'DEMO reconciliation complete', createdAt: at(14, 6)}),
  ]);
  console.log('Reconciled demo assignment and incremented stock once.');
}

if (args.verify !== 'false') {
  for (let i = 0; i < statuses.length; i++) {
    const status = statuses[i];
    const result = await api(':runQuery', 'POST', {structuredQuery: {
      from: [{collectionId: 'requisitions'}],
      where: {fieldFilter: {field: {fieldPath: 'status'}, op: 'EQUAL', value: {stringValue: status}}},
      orderBy: [{field: {fieldPath: 'createdAt'}, direction: 'DESCENDING'}], limit: 50,
    }});
    const names = result.map(row => row.document?.name).filter(Boolean);
    assert(names.includes(docName(`requisitions/${req(i)}`)), `${status} filter did not return its demo document.`);
    const header = await get(`requisitions/${req(i)}`);
    for (const [lineId] of lines[i]) assert(await get(`requisitions/${req(i)}/items/${lineId}`), `Missing ${status} item ${lineId}`);
    if (i >= 2) {
      const review = await get(`requisitions/${req(i)}/reviews/round-3`);
      assert(review, `Missing ${status} review`);
      for (const scanId of review.data.scanIds) assert(await get(`scans/${scanId}`), `Missing scan ${scanId}`);
    }
    if (i >= 5) {
      const assignment = await get(`requisitions/${req(i)}/assignments/${assigned(i)}`);
      assert(assignment, `Missing ${status} assignment`);
      let receiptsTotal = 0;
      for (const rid of assignment.data.receiptIds) {
        const receiptDoc = await get(`requisitions/${req(i)}/assignments/${assigned(i)}/receipts/${rid}`);
        assert(receiptDoc, `Missing receipt ${rid}`);
        receiptsTotal += receiptDoc.data.quantity * receiptDoc.data.unitPrice;
      }
      const expectedDifference = i === 5 ? 5000 : 0;
      assert(assignment.data.amountIssued - receiptsTotal - (assignment.data.amountReturned ?? 0) === expectedDifference,
        `Wrong ${status} cash difference.`);
    }
    assert(header.data.status === status, `Wrong status for ${req(i)}`);
    console.log(`${status}: ${req(i)} with detail documents verified`);
  }
  const beans = await get(`inventoryItems/${item.beans}`);
  const tablea = await get(`inventoryItems/${item.tablea}`);
  const pouch = await get(`inventoryItems/${item.pouch}`);
  assert(beans.data.quantityOnHand === 2300 && tablea.data.quantityOnHand === 40 && pouch.data.quantityOnHand === 5,
    'Demo inventory balances differ from expected stock increments.');
  for (const rid of ['demo-receipt-7a', 'demo-receipt-7b']) {
    assert(await get(`stockMovements/purchase_${assigned(6)}_${rid}`), `Missing movement for ${rid}`);
  }
  console.log('All status queries, detail records, cash math and stock balances verified.');
}
