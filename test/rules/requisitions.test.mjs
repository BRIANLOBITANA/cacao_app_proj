// Run with firebase emulators:exec --only auth,firestore --project demo-cacao-req "node --test test/rules/requisitions.test.mjs".
import { before, test } from 'node:test';
import assert from 'node:assert/strict';
import {randomInt} from 'node:crypto';

const project = 'demo-cacao-req';
const db = 'http://127.0.0.1:8080/v1/projects/' + project + '/databases/(default)/documents';
const auth = 'http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:';
const root = 'projects/' + project + '/databases/(default)/documents/';
const ts = { timestampValue: '2026-12-09T10:00:00Z' };
const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const code = Array.from({length: 8}, () => alphabet[randomInt(alphabet.length)]).join('');
const id = 'REQ-' + code + '-20261209-0001';
const req = 'requisitions/' + id;
let buyer, admin;

function value(v) {
  if (v === null) return { nullValue: null };
  if (Array.isArray(v)) return { arrayValue: { values: v.map(value) } };
  if (typeof v === 'string') return { stringValue: v };
  if (typeof v === 'number') return { integerValue: String(v) };
  return v;
}
function write(path, fields, mask) {
  const update = { name: root + path, fields: Object.fromEntries(Object.entries(fields).map(([k,v]) => [k,value(v)])) };
  return mask ? { update, updateMask: { fieldPaths: Object.keys(fields) } } : { update };
}
function commit(token, ...writes) {
  return fetch(db + ':commit', { method:'POST', headers: { 'Content-Type':'application/json',
    ...(token ? {Authorization:'Bearer ' + token} : {}) }, body: JSON.stringify({writes}) });
}
async function check(response, status = 200) {
  const result = await response;
  const message = await result.text();
  assert.equal(result.status, status, message);
}
async function account(role) {
  const email = role + '-' + code + '@example.test';
  const account = await fetch(auth + 'signUp?key=demo', { method:'POST',
    headers:{'Content-Type':'application/json'}, body:JSON.stringify({email,password:'emulator-only-123',returnSecureToken:true}) });
  assert.equal(account.status,200);
  const {idToken,localId} = await account.json();
  await check(commit('owner',write('users/' + localId,{name: role, username:role,email,role,createdAt:ts})));
  return {token:idToken, uid:localId};
}
function header() {
  return {requisitionNo:id,triggerType:'urgent_request',preparedBy:buyer.uid,preparedByName:'procurement_officer',
    status:'draft',notes:'',createdAt:ts,itemIds:['line'],revision:1};
}
const line = {itemId:'beans', itemName:'Beans',quantityRequested:10,estimatedUnitPrice:20};
function log(action, revision) {
  return write('activityLogs/' + id + '_' + action + '_' + revision, {action,entityType:'requisition',entityId:id,
    userId:buyer.uid,description:action,oldValues:null,newValues:null,createdAt:ts});
}
before(async () => {
  buyer = await account('procurement_officer');
  admin = await account('admin');
  await check(commit('owner',write('deviceCodes/' + code,{registeredBy:buyer.uid,createdAt:ts})));

});
test('only an officer can create an attributed draft and its audit entry together', async () => {
  const creation = [write(req,header()),write(req+'/items/line',line),log('create',1)];
  await check(commit(null,...creation),403);
  await check(commit(admin.token,...creation),403);
  await check(commit(buyer.token,creation[0]),403);
  await check(commit(buyer.token,...creation));
  await check(fetch(db+'/'+req,{headers:{Authorization:'Bearer '+admin.token}}));
  await check(fetch(db+'/'+req),403);
});
test('draft edits are atomic and stale versions and invalid status changes are rejected',async () => {
  await check(commit(buyer.token,write(req+'/items/line',{quantityRequested:12},true)),403);
  await check(commit(buyer.token,write(req,{status:'approved',revision:2},true)),403);
  await check(commit(buyer.token,write(req,{revision:2,notes:'edited'},true),
    write(req+'/items/line',{quantityRequested:12},true)));
  await check(commit(buyer.token,write(req,{revision:2,notes:'stale'},true)),403);
  await check(commit(buyer.token,write(req,{revision:3,preparedBy:admin.uid},true)),403);
});
test('submission requires its audit entry and locks the header and lines',async () => {
  const submit = write(req,{status:'submitted',revision:3},true);
  await check(commit(buyer.token,submit),403);
  await check(commit(buyer.token,submit,log('submit',3)));
  await check(commit(buyer.token,write(req,{notes:'after submit',revision:4},true)),403);
  await check(commit(buyer.token,{delete:root+req+'/items/line'}),403);
  await check(commit(buyer.token,log('submit',3)),403);
});
test('registered device codes are immutable',async () => {
  await check(commit(buyer.token,write('deviceCodes/'+code,{registeredBy:buyer.uid,createdAt:ts})),403);
  await check(commit(buyer.token,{delete:root+'deviceCodes/'+code}),403);
});
