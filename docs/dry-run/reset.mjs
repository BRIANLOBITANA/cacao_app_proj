// Scoped Firestore preparation for the approved isolated dev/test project.
// No Auth, users, or usernames writes occur in this script.
import {createRequire} from 'node:module';
import {createHash} from 'node:crypto';
import {mkdir, readFile, writeFile} from 'node:fs/promises';
import {join} from 'node:path';

const project = 'cacao-app-9e4c8';
const root = `projects/${project}/databases/(default)/documents`;
const backup = join('docs', 'dry-run', 'backup');
const [mode] = process.argv.slice(2);
if (!['inspect', 'backup', 'wipe', 'seed', 'sync-seed-catalog', 'sync-seed-activity', 'verify-seed', 'restore'].includes(mode) || process.argv.length !== 3) {
  throw Error('Use exactly one mode: inspect, backup, wipe, seed, sync-seed-catalog, sync-seed-activity, verify-seed, or restore');
}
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
  const result = await response.json();
  if (!response.ok) throw Error(`${method} ${path}: HTTP ${response.status} ${JSON.stringify(result)}`);
  return result;
}
async function listCollections(parent='') {
  const ids=[]; let page='';
  do {
    const result=await api(`/${parent}${parent ? '/' : ''}:listCollectionIds`, 'POST', {pageSize:1000,...(page ? {pageToken:page} : {})});
    ids.push(...(result.collectionIds ?? [])); page=result.nextPageToken ?? '';
  } while(page);
  return ids;
}
async function listDocs(collection) {
  const docs=[]; let page='';
  do {
    const result=await api(`/${collection}?pageSize=1000${page ? `&pageToken=${encodeURIComponent(page)}` : ''}`);
    docs.push(...(result?.documents ?? [])); page=result?.nextPageToken ?? '';
  } while(page);
  return docs;
}
async function walk(parent='', found=new Map()) {
  for(const collection of await listCollections(parent)) {
    const cp=parent ? `${parent}/${collection}` : collection;
    for(const doc of await listDocs(cp)) {
      const path=doc.name.slice(root.length+1);
      found.set(path, doc);
      await walk(path, found);
    }
  }
  return found;
}
const protectedPath=path => path.startsWith('users/') || path.startsWith('usernames/');
function stable(value) {
  if(Array.isArray(value)) return value.map(stable);
  if(value && typeof value==='object') return Object.fromEntries(Object.keys(value).sort().map(key=>[key,stable(value[key])]));
  return value;
}
const digest=entries => createHash('sha256').update(JSON.stringify(stable(entries.map(([path,doc])=>[path,doc.fields]).sort(([a],[b])=>a.localeCompare(b))))).digest('hex');
const current=await walk();
const keep=[...current].filter(([path])=>protectedPath(path));
const business=[...current].filter(([path])=>!protectedPath(path));
const profileHash=digest(keep);
const manifest={project, generatedAt:new Date().toISOString(), preserve:keep.map(([path,doc])=>({path, role:doc.fields?.role?.stringValue ?? null})), preserveHash:profileHash, remove:business.map(([path])=>path).sort()};
await mkdir(backup,{recursive:true});
if(mode==='inspect') {
  await writeFile(join(backup,'pending-manifest.json'),JSON.stringify(manifest,null,2));
  console.log(JSON.stringify({project, removeCount:manifest.remove.length, preserve:manifest.preserve, manifest:join(backup,'pending-manifest.json')},null,2));
  process.exit(0);
}
const approved=JSON.parse(await readFile(join(backup,'approved-manifest.json'),'utf8'));
if(approved.project!==project || approved.preserveHash!==profileHash) throw Error('Project or preserved profiles changed since approval.');
if(['backup','wipe'].includes(mode) && JSON.stringify(approved.remove)!==JSON.stringify(manifest.remove)) throw Error('Live business paths changed since approval. Run inspect and seek new approval.');
if(mode==='backup') {
  await writeFile(join(backup,'firestore-before.json'),JSON.stringify([...current],null,2));
  console.log(`Backed up ${current.size} Firestore documents under ${backup}`);
  process.exit(0);
}
const before=new Map(JSON.parse(await readFile(join(backup,'firestore-before.json'),'utf8')));
if(digest([...before].filter(([path])=>protectedPath(path)))!==profileHash) throw Error('Backup profile hash mismatch.');
if(mode==='wipe') {
  for(const path of [...approved.remove].sort((a,b)=>b.split('/').length-a.split('/').length)) {
    if(protectedPath(path)) throw Error(`Protected path in removal list: ${path}`);
    const doc=current.get(path);
    if(!doc) throw Error(`Missing approved path: ${path}`);
    await api(`/${path}?currentDocument.updateTime=${encodeURIComponent(doc.updateTime)}`,'DELETE');
  }
  console.log(`Deleted exactly ${approved.remove.length} approved Firestore business documents.`);
}
if(mode==='seed') {
  if(business.length) throw Error('Business documents remain. Seed requires an empty business database.');
  const seed=JSON.parse(await readFile(join('docs','dry-run','data','seed-records.json'),'utf8'));
  if(seed.project!==project || seed.records.some(record=>protectedPath(record.path))) throw Error('Seed project or path invalid.');
  const encode=value => value===null ? {nullValue:'NULL_VALUE'} : Array.isArray(value) ? {arrayValue:{values:value.map(encode)}} : typeof value==='string' ? {stringValue:value} : typeof value==='boolean' ? {booleanValue:value} : Number.isSafeInteger(value) ? {integerValue:String(value)} : typeof value==='number' ? {doubleValue:value} : {mapValue:{fields:Object.fromEntries(Object.entries(value).map(([key,v])=>[key,encode(v)]))}};
  for(const {path,data} of seed.records) {
    const fields=Object.fromEntries(Object.entries(data).map(([key,value])=>[key,key==='createdAt' ? {timestampValue:new Date(value).toISOString()} : encode(value)]));
    await api(`/${path}?currentDocument.exists=false`,'PATCH',{fields});
  }
  console.log(`Seeded ${seed.records.length} fictional business documents.`);
}
if(mode==='sync-seed-catalog') {
  const seed=JSON.parse(await readFile(join('docs','dry-run','data','seed-records.json'),'utf8'));
  const allowed=new Set(seed.records.map(record=>record.path));
  if(seed.project!==project || business.length!==allowed.size || business.some(([path])=>!allowed.has(path))) throw Error('Current business paths differ from the seed snapshot.');
  const encode=value => value===null ? {nullValue:'NULL_VALUE'} : Array.isArray(value) ? {arrayValue:{values:value.map(encode)}} : typeof value==='string' ? {stringValue:value} : typeof value==='boolean' ? {booleanValue:value} : Number.isSafeInteger(value) ? {integerValue:String(value)} : typeof value==='number' ? {doubleValue:value} : {mapValue:{fields:Object.fromEntries(Object.entries(value).map(([key,v])=>[key,encode(v)]))}};
  for(const {path,data} of seed.records.filter(record=>record.path.startsWith('inventoryItems/'))) {
    const doc=current.get(path);
    await api(`/${path}?currentDocument.updateTime=${encodeURIComponent(doc.updateTime)}`,'PATCH',{fields:Object.fromEntries(Object.entries(data).map(([key,value])=>[key,encode(value)]))});
  }
  console.log('Synchronized 11 seed catalog documents.');
}
if(mode==='sync-seed-activity') {
  const seed=JSON.parse(await readFile(join('docs','dry-run','data','seed-records.json'),'utf8'));
  const allowed=new Set(seed.records.map(record=>record.path));
  if(seed.project!==project || business.length!==allowed.size || business.some(([path])=>!allowed.has(path))) throw Error('Current business paths differ from the seed snapshot.');
  const owners=new Set(seed.existingUserRoles.map(user=>user.uid));
  for(const {path,data} of seed.records.filter(record=>record.path.startsWith('activityLogs/'))) {
    if(!owners.has(data.userId)) throw Error(`Unknown seed activity owner at ${path}`);
    const doc=current.get(path);
    await api(`/${path}?currentDocument.updateTime=${encodeURIComponent(doc.updateTime)}`,'PATCH',{fields:{...doc.fields,userId:{stringValue:data.userId}}});
  }
  console.log('Synchronized 60 seed activity owners.');
}
if(mode==='verify-seed') {
  const seed=JSON.parse(await readFile(join('docs','dry-run','data','seed-records.json'),'utf8'));
  const allowed=new Set(seed.records.map(record=>record.path));
  if(seed.project!==project || business.length!==allowed.size || business.some(([path])=>!allowed.has(path))) throw Error('Seed path inventory mismatch.');
  let checked=0;
  for(const {path,data} of seed.records) {
    const fields=current.get(path)?.fields;
    if(!fields) throw Error(`Missing seed document: ${path}`);
    for(const [key,value] of Object.entries(data)) {
      const field=fields[key];
      const actual=key==='createdAt' && field?.timestampValue ? new Date(field.timestampValue).toISOString() : field?.stringValue ?? field?.booleanValue ?? (field?.integerValue===undefined ? undefined : Number(field.integerValue)) ?? field?.timestampValue ?? (field?.nullValue!==undefined ? null : undefined);
      const expected=key==='createdAt' ? new Date(value).toISOString() : value;
      if(actual!==expected) throw Error(`Seed mismatch: ${path}.${key}`);
      checked++;
    }
  }
  console.log(`Verified ${seed.records.length} seeded paths and ${checked} field values; protected profiles unchanged.`);
}
if(mode==='restore') {
  const seed=JSON.parse(await readFile(join('docs','dry-run','data','seed-records.json'),'utf8'));
  const allowed=new Set(seed.records.map(record=>record.path));
  if(business.some(([path])=>!allowed.has(path))) throw Error('Unrecognized business documents exist; review before restore.');
  for(const [path,doc] of business.sort(([a],[b])=>b.split('/').length-a.split('/').length)) await api(`/${path}?currentDocument.updateTime=${encodeURIComponent(doc.updateTime)}`,'DELETE');
  for(const [path,doc] of before) if(!protectedPath(path)) await api(`/${path}?currentDocument.exists=false`,'PATCH',{fields:doc.fields});
  console.log(`Restored ${before.size-keep.length} business documents from backup.`);
}
if(mode!=='backup') {
  const after=await walk();
  if(digest([...after].filter(([path])=>protectedPath(path)))!==profileHash) throw Error('Preserved profile hash changed. Stop and restore from backup.');
}
