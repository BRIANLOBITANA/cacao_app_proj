// Run against a loopback Firestore emulator with Node's test runner.
// Requires firebase and @firebase/rules-unit-testing on Node's module path.
// From the project root: firebase emulators:exec --only firestore --project
// demo-cacao-forecast "node --test test/firestore/forecast_rules.test.cjs"
const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { after, before, beforeEach, test } = require('node:test');
const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require('@firebase/rules-unit-testing');
const {
  Timestamp,
  collection,
  deleteDoc,
  deleteField,
  doc,
  getDoc,
  getDocs,
  serverTimestamp,
  setDoc,
  updateDoc,
} = require('firebase/firestore');

const emulator = /^127\.0\.0\.1:(\d+)$/.exec(process.env.FIRESTORE_EMULATOR_HOST ?? '');
assert.ok(emulator, 'Set FIRESTORE_EMULATOR_HOST to 127.0.0.1:<port>.');

const projectId = 'demo-cacao-forecast';
const adminUid = 'forecast-admin';
const officerUid = 'forecast-officer';
const generatedAt = Timestamp.fromMillis(1800000000000);
const calculated = {
  calculatedSupplyG: 840000,
  predictedSupplyG: 840000,
  source: 'calculated',
  generatedAt,
  expectedDemandG: 1050000,
  actualSupplyG: 0,
  seasonType: 'lean',
  legacyNote: 'Preserve existing fields.',
};
const manualFields = {
  predictedSupplyG: 960000,
  source: 'manual',
  adjustedBy: adminUid,
  adjustmentNote: 'Confirmed by suppliers.',
};
const manual = { ...calculated, ...manualFields };

let env;
let admin;
let officer;
const forecast = (db, month) => doc(db, 'forecasts', month);

before(async () => {
  env = await initializeTestEnvironment({
    projectId,
    firestore: {
      host: '127.0.0.1',
      port: Number(emulator[1]),
      rules: readFileSync(join(__dirname, '../../firestore.rules'), 'utf8'),
    },
  });
  admin = env.authenticatedContext(adminUid).firestore();
  officer = env.authenticatedContext(officerUid).firestore();
});

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await Promise.all([
      setDoc(doc(db, 'users', adminUid), { role: 'admin' }),
      setDoc(doc(db, 'users', officerUid), { role: 'procurement_officer' }),
      setDoc(doc(db, 'users', 'nonstaff'), { role: 'supplier' }),
      setDoc(forecast(db, '2027-01'), calculated),
      setDoc(forecast(db, '2027-02'), manual),
    ]);
  });
});

after(async () => {
  await env?.cleanup();
});

test('only staff can get, list, and create forecasts', async () => {
  await assertSucceeds(getDoc(forecast(admin, '2027-01')));
  await assertSucceeds(getDocs(collection(officer, 'forecasts')));
  for (const db of [env.unauthenticatedContext().firestore(), env.authenticatedContext('nonstaff').firestore()]) {
    await assertFails(getDoc(forecast(db, '2027-01')));
    await assertFails(getDocs(collection(db, 'forecasts')));
    await assertFails(setDoc(forecast(db, '2027-03'), {
      calculatedSupplyG: 0, predictedSupplyG: 0, source: 'calculated', generatedAt: serverTimestamp(),
    }));
  }
});

test('staff can create a calculated zero with unknown demand and season', async () => {
  const draft = { calculatedSupplyG: 0, predictedSupplyG: 0, source: 'calculated', generatedAt: serverTimestamp() };
  await assertSucceeds(setDoc(forecast(officer, '2027-03'), draft));
  await assertSucceeds(setDoc(forecast(admin, '2027-04'), { ...draft, expectedDemandG: null, seasonType: null }));
  await assertFails(setDoc(forecast(officer, '2027-13'), draft));
  for (const extra of [
    { ...manualFields }, { calculatedSupplyG: null }, { calculatedSupplyG: -1 },
    { predictedSupplyG: 1 }, { expectedDemandG: 0 }, { seasonType: 'normal' },
    { generatedAt }, { unexpected: true },
  ]) {
    await assertFails(setDoc(forecast(officer, '2027-05'), { ...draft, ...extra }));
  }
  await assertFails(setDoc(forecast(admin, '2027-05'), { ...draft, ...manualFields }));
});

test('procurement can recalculate without changing protected fields', async () => {
  const autoDoc = forecast(officer, '2027-01');
  const manualDoc = forecast(officer, '2027-02');
  await assertFails(updateDoc(autoDoc, { predictedSupplyG: 900000 }));
  await assertSucceeds(updateDoc(autoDoc, { calculatedSupplyG: 900000, predictedSupplyG: 900000 }));
  await assertSucceeds(updateDoc(manualDoc, { calculatedSupplyG: 0 }));
  assert.deepEqual((await getDoc(manualDoc)).data(), { ...manual, calculatedSupplyG: 0 });
  for (const patch of [
    { calculatedSupplyG: deleteField() }, { calculatedSupplyG: -1 },
    { calculatedSupplyG: '900000' }, { expectedDemandG: null },
    { actualSupplyG: null }, { seasonType: 'normal' },
    { generatedAt: serverTimestamp() }, { legacyNote: deleteField() }, { extra: true },
  ]) {
    await assertFails(updateDoc(manualDoc, patch));
  }
});

test('procurement cannot submit, change, or clear a manual prediction', async () => {
  await assertFails(updateDoc(doc(officer, 'users', officerUid), { role: 'admin' }));
  await assertFails(updateDoc(forecast(officer, '2027-01'), { ...manualFields, adjustedBy: officerUid }));
  const manualDoc = forecast(officer, '2027-02');
  for (const patch of [
    { predictedSupplyG: 0 }, { predictedSupplyG: null }, { predictedSupplyG: deleteField() },
    { adjustedBy: deleteField() }, { adjustmentNote: null },
    { source: 'calculated', calculatedSupplyG: 0, predictedSupplyG: 0, adjustedBy: null, adjustmentNote: null },
  ]) {
    await assertFails(updateDoc(manualDoc, patch));
  }
  await assertFails(deleteDoc(manualDoc));
  await assertFails(setDoc(doc(officer, 'forecasts/2027-02/edits/attempt'), { predictedSupplyG: 0 }));
});

test('admin can override an existing prediction only under their own UID', async () => {
  const target = forecast(admin, '2027-01');
  const edit = { ...manualFields, predictedSupplyG: 0 };
  await assertFails(updateDoc(target, { ...edit, adjustedBy: officerUid }));
  await assertFails(updateDoc(target, { ...edit, adjustmentNote: 'x'.repeat(251) }));
  await assertFails(updateDoc(target, { ...edit, calculatedSupplyG: 0 }));
  await assertSucceeds(updateDoc(target, edit));
  assert.deepEqual((await getDoc(target)).data(), { ...calculated, ...edit });
});

test('admin can edit a legacy manual prediction with no baseline', async () => {
  const { calculatedSupplyG, ...legacy } = manual;
  await env.withSecurityRulesDisabled((context) =>
    setDoc(forecast(context.firestore(), '2027-06'), legacy));
  const target = forecast(admin, '2027-06');
  const edit = { ...manualFields, predictedSupplyG: 0, adjustmentNote: null };
  await assertSucceeds(updateDoc(target, edit));
  assert.deepEqual((await getDoc(target)).data(), { ...legacy, ...edit });
});
