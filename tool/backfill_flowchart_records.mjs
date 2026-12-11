// Preview: node tool/backfill_flowchart_records.mjs
// Apply to emulator data: node tool/backfill_flowchart_records.mjs --apply
import {pathToFileURL} from 'node:url';

const integer = number => ({integerValue: String(number)});
const missing = value => value == null || 'nullValue' in value;
const emptyLabel = value => !value?.stringValue?.trim();
const documentId = doc => doc.name.split('/').at(-1);

function qualitySample(doc) {
  const data = doc.fields ?? {};
  const supplierId = data.supplierId?.stringValue;
  const inspectedAt = data.inspectedAt?.timestampValue;
  const total = data.totalWeightG?.integerValue;
  const defective = data.defectiveWeightG?.integerValue;
  if (!supplierId || !Number.isFinite(Date.parse(inspectedAt)) ||
      total == null || defective == null) return null;
  const totalG = BigInt(total);
  const defectiveG = BigInt(defective);
  if (totalG <= 0n || defectiveG < 0n || defectiveG > totalG) return null;
  const sortTime = inspectedAt.replace(/(?:\.(\d+))?Z$/, (_, fraction = '') =>
    '.' + fraction.padEnd(9, '0') + 'Z');
  return {id: documentId(doc), supplierId, inspectedAt, sortTime, totalG, defectiveG};
}

function updateFields(doc, fields) {
  return {
    update: {name: doc.name, fields},
    updateMask: {fieldPaths: Object.keys(fields)},
    currentDocument: {updateTime: doc.updateTime},
  };
}

export function planBackfill({suppliers, inspections, fermentationBatches}) {
  const histories = new Map();
  for (const doc of inspections) {
    const sample = qualitySample(doc);
    if (sample == null) continue;
    const samples = histories.get(sample.supplierId) ?? [];
    samples.push(sample);
    histories.set(sample.supplierId, samples);
  }

  const writes = [];
  for (const supplier of suppliers) {
    const current = supplier.fields ?? {};
    const fields = {};
    if (missing(current.isApproved)) fields.isApproved = {booleanValue: false};

    const samples = histories.get(documentId(supplier)) ?? [];
    samples.sort((a, b) => b.sortTime.localeCompare(a.sortTime) || b.id.localeCompare(a.id));
    const recent = samples.slice(0, 5);
    if (recent.length > 0 && ['defectRateBps', 'defectSampleCount', 'lastInspectionAt']
        .some(key => missing(current[key]))) {
      const totalG = recent.reduce((sum, sample) => sum + sample.totalG, 0n);
      const defectiveG = recent.reduce((sum, sample) => sum + sample.defectiveG, 0n);
      fields.defectRateBps = integer(defectiveG * 10000n / totalG);
      fields.defectSampleCount = integer(recent.length);
      fields.lastInspectionAt = {timestampValue: recent[0].inspectedAt};
    }
    if (Object.keys(fields).length > 0) writes.push(updateFields(supplier, fields));
  }

  for (const batch of fermentationBatches) {
    const data = batch.fields ?? {};
    const incomplete = emptyLabel(data.boxNumber) ||
      missing(data.purchaseWeightG) || missing(data.varianceG) ||
      (data.status?.stringValue === 'done' && emptyLabel(data.fermentedRack));
    if (incomplete && missing(data.legacyReceiving)) {
      writes.push(updateFields(batch, {legacyReceiving: {booleanValue: true}}));
    }
  }
  return writes;
}

async function main() {
  const args = process.argv.slice(2);
  const apply = args[0] === '--apply';
  if (args.length !== (apply ? 1 : 0)) throw new Error('Use --apply or omit it to preview.');

  const host = process.env.FIRESTORE_EMULATOR_HOST;
  if (!/^127\.0\.0\.1:[1-9]\d{0,4}$/.test(host ?? '')) {
    throw new Error('Set FIRESTORE_EMULATOR_HOST to a loopback IPv4 host and port.');
  }
  const origin = new URL('http://' + host);
  const project = process.env.GCLOUD_PROJECT ?? 'demo-cacao-req';
  if (!/^demo-[a-z0-9][a-z0-9-]+$/.test(project)) throw new Error('Use a demo project.');
  const root = `${origin.origin}/v1/projects/${project}/databases/(default)/documents`;
  async function api(suffix, body) {
    const response = await fetch(root + suffix, {
      method: body ? 'POST' : 'GET',
      headers: {Authorization: 'Bearer owner', 'Content-Type': 'application/json'},
      body: body ? JSON.stringify(body) : undefined,
    });
    if (!response.ok) throw new Error(`Firestore ${response.status}: ${await response.text()}`);
    return response.json();
  }
  async function list(collection) {
    const docs = [];
    let pageToken;
    do {
      const query = new URLSearchParams({pageSize: '300'});
      if (pageToken) query.set('pageToken', pageToken);
      const page = await api(`/${collection}?${query}`);
      docs.push(...(page.documents ?? []));
      pageToken = page.nextPageToken;
    } while (pageToken);
    return docs;
  }
  const [suppliers, inspections, fermentationBatches] = await Promise.all([
    list('suppliers'), list('inspections'), list('fermentationBatches'),
  ]);
  const writes = planBackfill({suppliers, inspections, fermentationBatches});
  for (const write of writes) {
    const path = write.update.name.split('/documents/')[1];
    console.log(`${path}  ${write.updateMask.fieldPaths.join(', ')}`);
  }
  if (apply) {
    for (let offset = 0; offset < writes.length; offset += 100) {
      await api(':commit', {writes: writes.slice(offset, offset + 100)});
    }
  }
  console.log(`${apply ? 'Updated' : 'Would update'} ${writes.length} documents in ${project}.`);
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  await main();
}
