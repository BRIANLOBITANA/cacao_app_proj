// Reset Firestore business records for the current app. All Auth accounts, users,
// usernames, and user descendants are preserved. Run with --apply after --preview.
import {createRequire} from 'node:module';
import {createHash} from 'node:crypto';
import {mkdir, writeFile, readFile} from 'node:fs/promises';
import {join} from 'node:path';

const project = 'cacao-app-9e4c8';
const root = `projects/${project}/databases/(default)/documents`;
const args = process.argv.slice(2);
if (!['--preview', '--apply', '--verify'].includes(args[0]) || args.length !== 1)
  throw Error('Use --preview, --apply, or --verify');
const require = createRequire(import.meta.url);
const cli = process.env.FIREBASE_TOOLS_DIR ?? join(process.env.APPDATA, 'npm', 'node_modules', 'firebase-tools', 'lib');
const auth = require(join(cli, 'auth.js'));
auth.setActiveAccount({}, auth.getProjectDefaultAccount(process.cwd()));
const token = await require(join(cli, 'apiv2.js')).getAccessToken();
const base = `https://firestore.googleapis.com/v1/${root}`;
const headers = {'Content-Type': 'application/json', Authorization: `Bearer ${token}`};
async function api(path, method='GET', body) {
  const response = await fetch(`${base}${path}`, {method, headers, body: body && JSON.stringify(body)});
  if (response.status === 404 && method === 'GET') return null;
  const data = await response.json();
  if (!response.ok) throw Error(`${method} ${path}: ${response.status} ${JSON.stringify(data)}`);
  return data;
}
async function listCollection(path='') {
  const result=[]; let page='';
  do {
    const url=`/${path}${path ? '/' : ''}:listCollectionIds`;
    const data=await api(url,'POST',{pageSize:1000,...(page ? {pageToken:page} : {})});
    result.push(...(data.collectionIds ?? [])); page=data.nextPageToken ?? '';
  } while(page);
  return result;
}
async function listDocs(path) {
  const result=[]; let page='';
  do {
    const data=await api(`/${path}?pageSize=1000${page ? `&pageToken=${encodeURIComponent(page)}` : ''}`);
    result.push(...(data?.documents ?? [])); page=data?.nextPageToken ?? '';
  } while(page);
  return result;
}
const all=new Map();
async function walk(path='') {
  for (const collection of await listCollection(path)) {
    const collectionPath=path ? `${path}/${collection}` : collection;
    for (const doc of await listDocs(collectionPath)) {
      const id=doc.name.slice(root.length+1);
      all.set(id,doc);
      await walk(id);
    }
  }
}
await walk();
const keep=path => path.startsWith('users/') || path.startsWith('usernames/');
const preserved=[...all].filter(([path])=>keep(path));
const previous=[...all].filter(([path])=>!keep(path));
const staff=preserved.filter(([path,doc])=>path.split('/').length===2 && path.startsWith('users/') && doc.fields?.role?.stringValue==='procurement_officer');
const admins=preserved.filter(([path,doc])=>path.split('/').length===2 && path.startsWith('users/') && doc.fields?.role?.stringValue==='admin');
if (!staff.length || !admins.length) throw Error('Need existing officer and admin; no deletion performed.');
const officer=staff.find(([path,doc])=>!doc.fields?.email?.stringValue?.includes('demo')) ?? staff[0];
const actor=officer[0].split('/')[1], actorName=officer[1].fields.name.stringValue;
const admin=admins[0][0].split('/')[1];
const dates={now:new Date(),days(n){return new Date(Date.now()+n*86400000).toISOString()}};
const stamp=n=>({timestampValue:dates.days(n)});
const encode=value=> value?.timestampValue ? value : value===null ? {nullValue:'NULL_VALUE'} :
  Array.isArray(value) ? {arrayValue:{values:value.map(encode)}} :
  typeof value==='string' ? {stringValue:value} : typeof value==='boolean' ? {booleanValue:value} :
  Number.isSafeInteger(value) ? {integerValue:String(value)} :
  typeof value==='number' ? {doubleValue:value} :
  typeof value==='object' ? {mapValue:{fields:Object.fromEntries(Object.entries(value).map(([k,v])=>[k,encode(v)]))}} :
  (()=>{throw Error(`Unsupported ${value}`)})();
const sample=new Map();
function put(path,data){if(sample.has(path))throw Error(`Duplicate ${path}`);sample.set(path,{fields:Object.fromEntries(Object.entries(data).map(([k,v])=>[k,encode(v)]))});}
const suppliers=[['juan','Juan Dela Cruz',true],['maria','Maria Santos',true],['pedro','Pedro Reyes',true],['lina','Lina Mendoza',false]];
for(const [id,name,isRegular] of suppliers)put(`suppliers/${id}`,{name,phone:null,isRegular,currentGrade:null});
for(const [id,name] of [['north','North Route Consolidator'],['south','South Route Consolidator']])put(`consolidators/${id}`,{name,phone:null,isActive:true});
put('cashiers/main',{name:'Cash Desk',isActive:true});
const items=[
 ['wet','Wet beans','bean','fermented','g',0,15000],['fermented','Fermented beans','bean','fermented','g',5800,15000],
 ['dried','Dried beans','bean','dried','g',21000,15000],
 ['ft120','Fermented Tablea 120 g','tablea','fermented_tablea','pcs',38,30,120],
 ['ft75','Fermented Tablea 75 g','tablea','fermented_tablea','pcs',0,30,75],
 ['tb120','Tablea 120 g','tablea','regular_tablea','pcs',55,30,120],
 ['tb75','Tablea 75 g','tablea','regular_tablea','pcs',24,30,75],
 ['pack120','Packaging 120 g','packaging','pouch','pcs',80,150,120],
 ['pack75','Packaging 75 g','packaging','pouch','pcs',235,150,75],
 ['stft120','Stickers: Fermented Tablea 120 g','packaging','sticker','pcs',88,150,120,'fermented_tablea'],
 ['stft75','Stickers: Fermented Tablea 75 g','packaging','sticker','pcs',190,150,75,'fermented_tablea'],
 ['sttb120','Stickers: Tablea 120 g','packaging','sticker','pcs',125,150,120,'regular_tablea'],
 ['sttb75','Stickers: Tablea 75 g','packaging','sticker','pcs',220,150,75,'regular_tablea'],
];
for(const [id,name,category,variant,unit,qty,reorder,sizeG,productVariant] of items)
  put(`inventoryItems/${id}`,{name,category,variant,unit,quantityOnHand:qty,reorderLevel:reorder,
    sizeG:sizeG??null,...(productVariant?{productVariant}:{}),...(qty?{lastMovementId:`opening_${id}`}:{})});
for(const [id,name,,,,qty] of items)if(qty)put(`stockMovements/opening_${id}`,{
  itemId:id,itemName:name,userId:actor,type:'in',quantity:qty,reason:'Example opening stock',receiptPath:null,createdAt:stamp(-14)});
// The count correction moves Packaging 120 g from 82 to 80.
sample.get('stockMovements/opening_pack120').fields.quantity=encode(82);
sample.get('inventoryItems/pack120').fields.lastMovementId=encode('count_pack120');
for(const [id,opening] of [['dried',24000],['pack120',97],['sttb120',140],['tb120',40]])
  sample.get(`stockMovements/opening_${id}`).fields.quantity=encode(opening);
for(const id of ['dried','sttb120','tb120'])
  sample.get(`inventoryItems/${id}`).fields.lastMovementId=encode(`produce_example_${id}`);
const productionIds=['produce_example_dried','produce_example_pack120','produce_example_sttb120','produce_example_tb120'];
put('productionRuns/example_tablea120',{userId:actor,createdAt:stamp(-4),driedBeanItemId:'dried',driedBeanWeightG:3000,
  pouchItemId:'pack120',pouchCount:15,stickerItemId:'sttb120',stickerCount:15,tableaItemId:'tb120',tableaCount:15,
  movementIds:productionIds});
for(const [index,id,qty,type] of [['0','dried',3000,'out'],['1','pack120',15,'out'],
  ['2','sttb120',15,'out'],['3','tb120',15,'in']]){
  const name=items.find(row=>row[0]===id)[1];
  put(`stockMovements/${productionIds[Number(index)]}`,{itemId:id,itemName:name,userId:actor,type,quantity:qty,
    reason:'Production run example_tablea120',receiptPath:null,productionRunId:'example_tablea120',createdAt:stamp(-4)});
}
const batch=(id,supplier,box,wet,offset,duration,status,final)=>put(`fermentationBatches/${id}`,{
  userId:actor,supplier,purchaseRef:`EX-${id}`,boxNumber:box,wetWeightG:wet,
  purchaseWeightG:wet,varianceG:0,startedAt:stamp(offset),durationHours:duration*24,
  endsAt:stamp(offset+duration),status,finalWeightG:final??null,
  completedAt:status==='done'?stamp(offset+duration):null,stockMovementId:null,batchCode:`EX-${id}`});
batch('box1','Juan Dela Cruz','1',8200,-3,7,'fermenting');
batch('box2','Maria Santos','2',6400,-9,7,'fermenting');
batch('box3','Pedro Reyes','3',11000,-20,7,'done',5800);
const day=new Intl.DateTimeFormat('en-CA',{timeZone:'Asia/Manila',year:'numeric',month:'2-digit',day:'2-digit'}).format(dates.now).replaceAll('/','-');
const reqs=[['01','draft','pack120',100],['02','submitted','sttb120',180],['03','approved','dried',18000],
 ['04','purchased','wet',12000],['05','purchased','pack75',100],['06','reconciled','pack120',50]];
for(const [seq,status,itemId,qty] of reqs){
  const id=`REQ-EXAMPLE-${day.replaceAll('-','')}-${seq}`;
  const item=items.find(row=>row[0]===itemId);
  const assignmentIds=['purchased','reconciled'].includes(status)?['delivery']:[];
  put(`requisitions/${id}`,{requisitionNo:id,triggerType:'weekly_schedule',preparedBy:actor,preparedByName:actorName,
    status,notes:'Fictional example for app training.',createdAt:stamp(-Number(seq)),itemIds:['line'],assignmentIds,
    openAssignmentCount:status==='reconciled'?0:assignmentIds.length,lastAssignmentId:assignmentIds.length?'delivery':null,
    revision:status==='draft'?1:status==='submitted'?2:status==='approved'?3:status==='purchased'?5:6});
  put(`requisitions/${id}/items/line`,{itemId,itemName:item[1],quantityRequested:qty,estimatedUnitPrice:item[4]==='g'?18000:200,
    pricingUnit:item[4]==='g'?'kg':'pcs',...(itemId==='wet'?{kind:'wetBeans'}:{})});
  if(['approved','purchased','reconciled'].includes(status))put(`requisitions/${id}/reviews/round-1`,{
    decision:'approved',reviewerName:'Example reviewer',recordedBy:admin,scanIds:[],remarks:'Fictional approval example.',decidedAt:stamp(-Number(seq)+1)});
  if(assignmentIds.length){
    const complete=status==='reconciled',received=complete?qty:Math.floor(qty/2);
    const a=`requisitions/${id}/assignments/delivery`,r=`${a}/receipts/receipt`;
    put(a,{consolidatorId:'north',consolidatorName:'North Route Consolidator',supplierId:'juan',supplierName:'Juan Dela Cruz',
      assignedAt:stamp(-Number(seq)+1),status:complete?'reconciled':'issued',receiptIds:['receipt'],
      reconciledReceiptIds:complete?['receipt']:[],amountIssued:qty*200,issuedByName:'Cash Desk',issuedRecordedBy:admin,
      acknowledgmentReceiptNo:`ACK-EX-${seq}`,issuedAt:stamp(-Number(seq)+2),amountReturned:complete?0:null,
      reconciledByName:complete?'Example reviewer':null,reconciledRecordedBy:complete?admin:null,reconciledAt:complete?stamp(-1):null});
    put(r,{receiptNo:`RCPT-EX-${seq}`,itemId,itemName:item[1],quantity:qty,unitPrice:200,
      pricingUnit:item[4]==='g'?'kg':'pcs',...(itemId==='wet'?{kind:'wetBeans'}:{}),receivedQuantity:received,
      lastReceivingId:'arrival'});
    put(`${r}/receivings/arrival`,{quantity:received,recordedBy:actor,receivedAt:stamp(-1),note:'Fictional delivery.',
      ...(itemId==='wet'?{fermentationBatchId:'box1'}:{})});
  }
}
put('stockCounts/example_pack120',{itemId:'pack120',userId:actor,countedAt:stamp(-2),systemQuantity:82,
  countedQuantity:80,difference:-2,investigationNote:'Two damaged sleeves discarded.',adjustmentMovementId:'count_pack120'});
put('stockMovements/count_pack120',{itemId:'pack120',itemName:'Packaging 120 g',userId:actor,type:'out',quantity:2,
  reason:'Stock count adjustment',receiptPath:null,stockCountId:'example_pack120',createdAt:stamp(-2)});
for(const [id,name] of suppliers.slice(0,3))put(`inspections/example_${id}`,{supplierId:id,supplierName:name,
  inspectedBy:actor,totalWeightG:1000,defectiveWeightG:id==='juan'?30:id==='maria'?70:110,
  grade:id==='juan'?'A':id==='maria'?'B':'C',inspectedAt:stamp(-10)});
for(let m=0;m<3;m++){const dt=new Date(dates.now);dt.setUTCMonth(dt.getUTCMonth()-m);
  const month=`${dt.getUTCFullYear()}-${String(dt.getUTCMonth()+1).padStart(2,'0')}`;
  put(`harvestRecords/example_${month}`,{supplierId:'juan',periodMonth:month,weightG:42000-m*3000,recordedBy:actor,recordedAt:stamp(-m*30)});
  put(`forecasts/${month}`,{calculatedSupplyG:40000-m*3000,predictedSupplyG:40000-m*3000,source:'calculated',
    adjustedBy:null,adjustmentNote:null,expectedDemandG:35000,seasonType:'normal',generatedAt:stamp(-m*30),actualSupplyG:null});
}
put(`alerts/example_low_${actor}`,{userId:actor,type:'low_stock',title:'Packaging 120 g is low',
  message:'80 pieces left. Create a requisition?',targetType:'inventoryItem',targetId:'pack120',isRead:false,createdAt:stamp(0)});
put(`alerts/example_due_${actor}`,{userId:actor,type:'fermentation',title:'Fermentation ready',
  message:'Box 2 is ready to check.',targetType:'fermentationBatch',targetId:'box2',isRead:false,createdAt:stamp(0)});
put('activityLogs/example_reset',{userId:actor,action:'example_seed',entityType:'inventoryItem',entityId:'pack120',
  oldValues:null,newValues:null,description:'Fictional examples loaded for training.',createdAt:stamp(0)});
const backupDir=join(process.env.USERPROFILE,'.codex','backups',`cacao-reset-${new Date().toISOString().replaceAll(':','-')}`);
function stable(v){
  if(Array.isArray(v))return v.map(stable);
  if(v && typeof v==='object')return Object.fromEntries(Object.keys(v).sort().map(k=>[k,stable(v[k])]));
  return v;
}
const hash=v=>createHash('sha256').update(JSON.stringify(stable(v))).digest('hex');
const profileHash=hash(preserved.map(([p,d])=>[p,d.fields]).sort(([a],[b])=>a.localeCompare(b)));
for(const [id,, ,,,qty] of items){
  const movementTotal=[...sample].filter(([p,d])=>p.startsWith('stockMovements/') && d.fields.itemId?.stringValue===id)
    .reduce((sum,[,d])=>sum+(d.fields.type.stringValue==='in'?1:-1)*Number(d.fields.quantity.integerValue),0);
  if(movementTotal!==qty)throw Error(`Example history does not match ${id}: ${movementTotal} != ${qty}`);
}
const manifest={project,backupDir,oldBusinessDocuments:previous.length,preservedDocuments:preserved.length,
  newDocuments:sample.size,preservedHash:profileHash,oldByCollection:Object.fromEntries([...new Set(previous.map(([p])=>p.split('/')[0]))].sort().map(c=>[c,previous.filter(([p])=>p.startsWith(`${c}/`)).length]))};
console.log(JSON.stringify(manifest,null,2));
if(args[0]==='--preview')process.exit(0);
if(args[0]==='--verify'){
  const path=process.env.CACAO_BACKUP_DIR;
  if(!path)throw Error('Set CACAO_BACKUP_DIR to the applied backup directory.');
  const before=new Map(JSON.parse(await readFile(join(path,'firestore-before.json'),'utf8')));
  const beforeKeep=[...before].filter(([p])=>keep(p));
  const beforeHash=hash(beforeKeep.map(([p,d])=>[p,d.fields]).sort(([a],[b])=>a.localeCompare(b)));
  if(beforeHash!==profileHash)throw Error('Preserved user documents differ from backup.');
  if(previous.length!==sample.size || [...sample.keys()].some(p=>!all.has(p)))
    throw Error('Example document count or paths do not match.');
  console.log('Verified preserved user documents and all example paths.');
  process.exit(0);
}
await mkdir(backupDir,{recursive:true});
await writeFile(join(backupDir,'firestore-before.json'),JSON.stringify([...all],null,2));
await writeFile(join(backupDir,'manifest.json'),JSON.stringify(manifest,null,2));
for(const [path,doc] of previous.sort(([a],[b])=>b.split('/').length-a.split('/').length))
  await api(`/${path}?currentDocument.updateTime=${encodeURIComponent(doc.updateTime)}`,'DELETE');
for(const [path,{fields}] of sample)
  await api(`/${path}?currentDocument.exists=false`,'PATCH',{fields});
all.clear();
await walk();
const afterHash=hash([...all].filter(([p])=>keep(p)).map(([p,d])=>[p,d.fields]).sort(([a],[b])=>a.localeCompare(b)));
if(afterHash!==profileHash)throw Error('Preserved user data changed! Check backup.');
if(all.size!==preserved.length+sample.size)throw Error(`Post-reset count mismatch: ${all.size}`);
console.log(`Applied ${previous.length} deletions and ${sample.size} examples. Preserved users verified.`);
