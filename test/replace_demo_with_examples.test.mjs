import test from 'node:test';
import assert from 'node:assert/strict';
import {execFileSync, spawnSync} from 'node:child_process';

const project = 'demo-cacao-req';
const base = `http://127.0.0.1:8080/v1/projects/${project}/databases/(default)/documents`;
const headers = {Authorization: 'Bearer owner', 'Content-Type': 'application/json'};
const ts = {timestampValue: '2026-12-10T01:00:00Z'};
function value(x) {
  if (x === null) return {nullValue: 'NULL_VALUE'};
  if (x?.timestampValue) return x;
  if (Array.isArray(x)) return {arrayValue: {values: x.map(value)}};
  if (typeof x === 'string') return {stringValue: x};
  if (typeof x === 'number') return {integerValue: String(x)};
  if (typeof x === 'boolean') return {booleanValue: x};
  throw new Error(`Unsupported fixture ${x}`);
}
const fields = data => Object.fromEntries(Object.entries(data).map(([k,v]) => [k,value(v)]));
const write = (path, data) => ({update: {name: `projects/${project}/databases/(default)/documents/${path}`, fields: fields(data)}});
async function get(path) {
  const response = await fetch(`${base}/${path}`, {headers});
  return response.status === 404 ? null : response.json();
}

test('reviewed manifest preserves staff work, creates examples and removes seed records', async () => {
  assert.ok(process.env.FIRESTORE_EMULATOR_HOST);
  const signup = await fetch('http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo', {
    method: 'POST', headers: {'Content-Type': 'application/json'},
    body: JSON.stringify({email: 'old-demo@example.test',password:'emulator-password',returnSecureToken:true}),
  });
  assert.equal(signup.status, 200);
  const officer = (await signup.json()).localId;
  const seeded = Array.from({length: 7}, (_, i) => `REQ-SAMP2345-20261210-${String(i+1).padStart(4,'0')}`);
  const writes = [
    write('demoSeeds/requisitions_v1', {officerUid:officer,adminUid:'admin',label:'DEMO',createdAt:ts}),
    write('demoSeeds/requisitions_v1_reconciled', {label:'DEMO',createdAt:ts}),
    write(`users/${officer}`, {name:'Demo Officer',username:'demo.procurement',role:'procurement_officer',email:'old-demo@example.test',createdAt:ts}),
    write('users/staff', {name:'Example Staff',username:'example.staff',role:'procurement_officer',email:'staff@example.test',createdAt:ts}),
    write('deviceCodes/SAMP2345', {registeredBy:officer,createdAt:ts}),
    write('deviceCodes/VTBDBZ8Q', {registeredBy:'staff',createdAt:ts}),
    write('inventoryItems/demo_beans_fermented', {name:'[DEMO] Fermented cacao beans',category:'bean',variant:'fermented',sizeG:null,unit:'g',quantityOnHand:41300,reorderLevel:500}),
    write('inventoryItems/demo_pouch_low_stock', {name:'[DEMO] Packaging pouch',category:'packaging',variant:'pouch',sizeG:null,unit:'pcs',quantityOnHand:5,reorderLevel:20}),
    write('inventoryItems/demo_tablea_regular', {name:'[DEMO] Regular tablea',category:'tablea',variant:'regular_tablea',sizeG:35,unit:'pcs',quantityOnHand:40,reorderLevel:5}),
    write('suppliers/demo_regular', {name:'[DEMO] Regular Supplier',isRegular:true,currentGrade:'A'}),
    write('consolidators/demo_active', {name:'[DEMO] Active Consolidator',isActive:true}),
  ];
  for (const id of seeded) writes.push(write(`requisitions/${id}`, {
    requisitionNo:id,triggerType:'weekly_schedule',preparedBy:officer,preparedByName:'Demo Officer',
    status:'approved',notes:'[DEMO] request',createdAt:ts,itemIds:['line-1'],
    assignmentIds:id===seeded[2]?['a1','a2']:[],openAssignmentCount:id===seeded[2]?2:0,revision:5,
  }));
  writes.push(write(`requisitions/${seeded[2]}/items/line-1`, {itemId:'demo_tablea_regular',itemName:'[DEMO] Regular tablea',quantityRequested:20,estimatedUnitPrice:300}));
  for (const aid of ['a1','a2']) writes.push(write(`requisitions/${seeded[2]}/assignments/${aid}`, {
    consolidatorId:'demo_active',consolidatorName:'[DEMO] Active Consolidator',
    supplierId:'demo_regular',supplierName:'[DEMO] Regular Supplier',assignedAt:ts,status:'assigned',receiptIds:[],
  }));
  for (const [bid,mid,qty] of [['batch1','move1',19000],['batch2','move2',20000]]) {
    writes.push(write(`fermentationBatches/${bid}`, {userId:'admin',wetWeightG:20000,
      startedAt:ts,durationHours:144,endsAt:ts,status:'done',finalWeightG:qty,completedAt:ts,stockMovementId:mid}));
    writes.push(write(`stockMovements/${mid}`, {itemId:'demo_beans_fermented',itemName:'[DEMO] Fermented cacao beans',
      userId:'admin',type:'in',quantity:qty,reason:`Fermentation batch ${bid}`,createdAt:ts}));
  }
  writes.push(write('requisitions/REQ-VTBDBZ8Q-20261210-0001', {requisitionNo:'REQ-VTBDBZ8Q-20261210-0001',
    triggerType:'weekly_schedule',preparedBy:'staff',preparedByName:'Example Staff',status:'submitted',notes:'',
    createdAt:ts,itemIds:['line'],revision:2}));
  writes.push(write('requisitions/REQ-VTBDBZ8Q-20261210-0001/items/line', {itemId:'demo_beans_fermented',
    itemName:'[DEMO] Fermented cacao beans',quantityRequested:2000,estimatedUnitPrice:5000}));
  writes.push(write(`activityLogs/${seeded[2]}_assign_4`, {userId:'staff',action:'assign',entityType:'requisition',
    entityId:seeded[2],description:`${seeded[2]} assigned a consolidator.`,oldValues:null,newValues:null,createdAt:ts}));
  const seededResponse = await fetch(`${base}:commit`, {method:'POST',headers,body:JSON.stringify({writes})});
  assert.equal(seededResponse.status, 200, await seededResponse.text());

  const run = (...options) => execFileSync(process.execPath,
    ['tool/replace_demo_with_examples.mjs','--project',project,...options], {encoding:'utf8'});
  const first = JSON.parse(run());
  assert.equal(first.operationalGrams, 39000);
  assert.ok(first.delete.includes(`requisitions/${seeded[2]}/assignments/a1`));
  assert.ok(first.create.includes('requisitions/REQ-VTBDBZ8Q-20261210-9002/assignments/a1'));
  assert.equal(JSON.parse(run()).digest, first.digest);
  const stale = spawnSync(process.execPath,
    ['tool/replace_demo_with_examples.mjs','--project',project,'--apply','0'.repeat(64)],
    {encoding:'utf8'});
  assert.notEqual(stale.status, 0);
  assert.match(stale.stderr, /Live documents changed/);
  assert.ok(await get(`requisitions/${seeded[2]}`));
  assert.match(run('--apply',first.digest), /Migration committed/);
  assert.equal(await get(`requisitions/${seeded[2]}`), null);
  assert.equal(await get('inventoryItems/demo_beans_fermented'), null);
  assert.equal((await get('inventoryItems/operational_fermented_beans')).fields.quantityOnHand.integerValue,'39000');
  assert.equal((await get('inventoryItems/example_pouches')).fields.quantityOnHand.integerValue,'25');
  assert.equal((await get('stockMovements/move1')).fields.itemId.stringValue,'operational_fermented_beans');
  assert.ok(await get('requisitions/REQ-VTBDBZ8Q-20261210-9002/assignments/a1'));
  const receipt = 'requisitions/REQ-VTBDBZ8Q-20261210-9001/assignments/example-assignment/receipts/example-receipt';
  assert.equal((await get(receipt)).fields.receivedQuantity.integerValue,'25');
  assert.equal((await get(`${receipt}/receivings/example-delivery`)).fields.quantity.integerValue,'25');
  assert.equal((await get('stockMovements/purchase_example-assignment_example-delivery')).fields.receiptPath.stringValue,receipt);
  assert.equal((await get('scans/example-scan-9001')).fields.mimeType.stringValue,'image/jpeg');
  const authLookup = await fetch(`http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/projects/${project}/accounts:lookup`, {
    method:'POST', headers, body:JSON.stringify({localId:[officer]}),
  });
  assert.equal(authLookup.status,200);
  assert.equal((await authLookup.json()).users?.length ?? 0,0);
});
