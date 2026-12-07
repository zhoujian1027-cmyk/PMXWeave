import fs from 'node:fs';
import path from 'node:path';
import {createHash} from 'node:crypto';
import {fileURLToPath} from 'node:url';

const profiles = JSON.parse(fs.readFileSync(new URL('../../word-report/analysis_profiles.json', import.meta.url)));
const analyses = fileURLToPath(new URL('../', import.meta.url));
export function analysisProfile(id) {
  if (!Object.hasOwn(profiles, id)) throw new Error('PMX_PROFILE_UNKNOWN: ' + id);
  return profiles[id];
}
export function isAnalysisType(id, type) {
  return Object.hasOwn(profiles, id) && profiles[id].type === type;
}
function normalized(file) {
  return fs.readFileSync(file,'utf8').replace(/^\uFEFF/,'').replaceAll('\r\n','\n').replace(/\n+$/,'');
}
function fingerprint(text) {
  return createHash('sha256').update(text).digest('hex');
}
function baseFingerprint(file) {
  const records=[];
  for (const line of normalized(file).split('\n')) {
    const code=line.split(';',1)[0].trim().toUpperCase();
    if (!code) continue;
    if (code.startsWith('$')) records.push(code);
    else if (records.length) records[records.length-1]+=' '+code;
  }
  return fingerprint(records.filter(r=>!/^\$(?:PROBLEM|TABLE)\b/.test(r)).map(r=>{
    const parts=r.split(/\s+/);
    if (parts[0]==='$INPUT') return parts.filter(v=>!/^WTBL(?:=(?:DROP|SKIP))?$/.test(v)).join('');
    if (parts[0]==='$DATA') return ['$DATA',...parts.slice(2)].join('');
    return parts.join('');
  }).join('\n'));
}
export function publishedProfile(dataset, base) {
  if (!dataset || !fs.existsSync(dataset)) return null;
  const data = fingerprint(normalized(dataset));
  return Object.entries(profiles).find(([,p]) =>
    p.published_data?.includes(data) &&
    (!p.published_base || (base && fs.existsSync(base) && p.published_base===baseFingerprint(base)))
  )?.[0] ?? null;
}
export function resolveNlmeProfile(id,dataset,base) {
  if (id!=='auto') return id;
  const preset=publishedProfile(dataset,base);
  return isAnalysisType(preset,'nlme') ? preset : 'nlme';
}
function inputFiles(dir) {
  const excluded=new Set(['data_spec.csv','covariates.csv','ladder_table.csv','nca_initials.csv']);
  return fs.readdirSync(dir,{withFileTypes:true}).filter(e=>e.isFile() && /\.(csv|dat|txt|tab)$/i.test(e.name) &&
    !e.name.startsWith('.') && !excluded.has(e.name.toLowerCase())).map(e=>path.join(dir,e.name));
}
function dataFiles(dir,dataset) {
  return dataset ? [path.resolve(dir,dataset)] : inputFiles(dir);
}
function presetForRegression(dir,dataset) {
  const preset=dataFiles(dir,dataset).map(f=>publishedProfile(f)).filter(k=>isAnalysisType(k,'regression'));
  return preset.length===1 ? preset[0] : 'regression';
}
function preparePublished(id,dataset) {
  const dir=path.dirname(dataset);
  if (publishedProfile(dataset,path.join(dir,'base_model.ctl'))!==id) return;
  console.log('PUBLISHED_PROFILE '+id);
  const files=['pmx_config.R', ...(isAnalysisType(id,'nlme') ? ['covariates.csv'] : [])];
  for (const file of files) {
    const dest=path.join(dir,file);
    const candidate=fs.readFileSync(path.join(analyses,id,'published',file));
    const existing=fs.lstatSync(dest,{throwIfNoEntry:false});
    if (existing && !existing.isFile()) throw new Error('PMX_PUBLISHED_CONFIG_INVALID: '+dest);
    if (existing && fs.readFileSync(dest).equals(candidate)) continue;
    const temp=fs.mkdtempSync(path.join(dir,'.pmx-published-'));
    try {
      const staged=path.join(temp,file);
      fs.writeFileSync(staged,candidate,{mode:existing?.mode ?? 0o644});
      fs.renameSync(staged,dest);
    } finally {
      fs.rmSync(temp,{recursive:true,force:true});
    }
    console.log('PUBLISHED_SETTINGS '+id+' '+file);
  }
}
if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try {
    const [requested,type,dataset,base] = process.argv.slice(2);
    if (requested==='--prepare-published') preparePublished(type,dataset);
    else if (requested==='--regression') console.log(presetForRegression(type,dataset));
    else if (requested==='--list') {
      for (const entry of fs.readdirSync(type,{withFileTypes:true}).sort((a,b)=>a.name.localeCompare(b.name))) {
        if (!entry.isDirectory() || entry.name.startsWith('.')) continue;
        const dir=path.join(type,entry.name), model=path.join(dir,'base_model.ctl');
        for (const f of inputFiles(dir)) {
          const profile=publishedProfile(f,model);
          console.log(JSON.stringify({study:entry.name,data:path.basename(f),
            workflow:profile ? profiles[profile].type : fs.existsSync(model) ? 'nlme' : 'regression',profile}));
        }
      }
    } else {
      const id=type==='nlme' ? resolveNlmeProfile(requested,dataset,base) : requested;
      const profile=analysisProfile(id);
      if (type && profile.type!==type) throw new Error('PMX_PROFILE_TYPE: '+id+' requires '+profile.type);
      console.log([profile.type,profile.template,profile.html,id.toUpperCase(),id].join(' '));
    }
  } catch (error) {
    console.error(error.message);
    process.exitCode=2;
  }
}
