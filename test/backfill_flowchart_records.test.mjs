import test from 'node:test';
import assert from 'node:assert/strict';
import {planBackfill} from '../tool/backfill_flowchart_records.mjs';

const string = stringValue => ({stringValue});
const integer = integerValue => ({integerValue: String(integerValue)});
const timestamp = timestampValue => ({timestampValue});
const updated = '2026-12-11T01:00:00Z';
const doc = (name, fields) => ({name, fields, updateTime: updated});

test('legacy backfill keeps approvals and locations and pools the latest five valid inspections', () => {
  const old = doc('suppliers/old', {name: string('Old supplier'), currentGrade: string('B')});
  const current = doc('suppliers/current', {
    isApproved: {booleanValue: true},
    defectRateBps: integer(123),
    defectSampleCount: integer(1),
    lastInspectionAt: timestamp(updated),
  });
  const sample = (day, total, defective, supplier = 'old') => doc(`inspections/i${day}`, {
    supplierId: string(supplier),
    inspectedAt: timestamp(`2026-12-0${day}T01:00:00.123456Z`),
    totalWeightG: integer(total),
    defectiveWeightG: integer(defective),
  });
  const completeDetails = {
    boxNumber: string('B-04'), purchaseWeightG: integer(8000), varianceG: integer(0),
  };
  const legacy = doc('fermentationBatches/old', {...completeDetails, status: string('done')});
  const newBatch = doc('fermentationBatches/new', {
    ...completeDetails, status: string('done'), fermentedRack: string('F-02'),
  });
  const input = {
    suppliers: [old, current],
    inspections: [
      sample(4, 100, 10), sample(2, 100, 40), sample(1, 100, 100),
      sample(3, 100, 0), sample(6, 200, 0), sample(5, 200, 20),
      sample(7, 100, 101), sample(8, 100, 100, 'current'),
    ],
    fermentationBatches: [legacy, newBatch],
  };
  const writes = planBackfill(input);
  assert.equal(writes.length, 2);
  assert.deepEqual(writes[0].update.fields, {
    isApproved: {booleanValue: false},
    defectRateBps: integer(1000),
    defectSampleCount: integer(5),
    lastInspectionAt: timestamp('2026-12-06T01:00:00.123456Z'),
  });
  assert.deepEqual(writes[0].currentDocument, {updateTime: updated});
  assert.deepEqual(writes[1].update.fields, {legacyReceiving: {booleanValue: true}});
  Object.assign(old.fields, writes[0].update.fields);
  Object.assign(legacy.fields, writes[1].update.fields);
  assert.deepEqual(planBackfill(input), []);
});
