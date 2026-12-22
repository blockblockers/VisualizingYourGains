import {normalizeActivity,validDate} from './garmin-personal.js';
// Account archive summary fields use a different schema from the Personal API.
// Only map fields with known/explicit units. Unknown fields are deliberately omitted.
const num=(v,d=1)=>typeof v==='number'&&Number.isFinite(v)&&v>=0?v/d:null;
function localStart(ms,zone){if(typeof ms!=='number'||!Number.isFinite(ms)||ms<0||ms>4102444800000)return null;const parts=Object.fromEntries(new Intl.DateTimeFormat('en-CA',{timeZone:zone,year:'numeric',month:'2-digit',day:'2-digit',hour:'2-digit',minute:'2-digit',second:'2-digit',hourCycle:'h23'}).formatToParts(new Date(ms)).map(p=>[p.type,p.value]));return `${parts.year}-${parts.month}-${parts.day} ${parts.hour}:${parts.minute}:${parts.second}`;}
function archiveActivity(a,zone){const local=typeof a.startTimeLocal==='string'&&validDate(a.startTimeLocal.slice(0,10))?a.startTimeLocal:localStart(a.beginTimestamp,zone);return {activityId:a.activityId,activityName:a.name??a.activityName,activityType:{typeKey:typeof a.activityType==='string'?a.activityType:a.activityType?.typeKey??a.sportType},startTimeLocal:local,startTimeGMT:typeof a.beginTimestamp==='number'&&localStart(a.beginTimestamp,'UTC')?new Date(a.beginTimestamp).toISOString():null,distance:num(a.distance,100),duration:num(a.duration,1000),elapsedDuration:num(a.elapsedDuration,1000),movingDuration:num(a.movingDuration,1000),averageHR:num(a.avgHr??a.averageHR),maxHR:num(a.maxHr??a.maxHR),steps:num(a.steps),isParent:typeof a.isParent==='boolean'?a.isParent:a.parent,isManualActivity:a.manualActivity};}
export function parseExtract(text,userId,zone='UTC'){
 if(typeof text!=='string'||text.length>25_000_000)throw Error('File exceeds the 25 MB limit. Split it into smaller summary files.');
 let data;try{data=JSON.parse(text.replace(/^\uFEFF/,''));}catch{throw Error('Invalid JSON. Extract the summarizedActivities.json file from the Garmin ZIP first.');}
 // Validate timezone before parsing; do not silently use the device's timezone.
 try{new Intl.DateTimeFormat('en-US',{timeZone:zone}).format();}catch{throw Error('Enter a valid IANA timezone, e.g. America/Phoenix.');}
 const wrappers=Array.isArray(data)?data:[data];
 const archive=wrappers.length>0&&wrappers.every(w=>Array.isArray(w?.summarizedActivitiesExport));
 const raw=archive?wrappers.flatMap(w=>w.summarizedActivitiesExport):Array.isArray(data)&&data.every(a=>a&&typeof a.startTimeLocal==='string'&&a.activityType&&typeof a.activityType==='object')?data:null;
 if(!raw)throw Error('Unsupported format. Choose Garmin summarizedActivities.json or a Personal API activity-list JSON array. CSV, ZIP and FIT are not supported yet.');
 if(raw.length>50000)throw Error('Too many records in one file (limit 50,000).');
 const rows=new Map();let invalid=0,duplicates=0;
 for(const a of raw){if(!a||typeof a!=='object'){invalid++;continue;}const row=normalizeActivity(archive?archiveActivity(a,zone):a,userId,'1970-01-01','2099-12-31');if(!row){invalid++;continue;}if(rows.has(row.activity_id)){duplicates++;continue;}row.metrics.source=archive?'garmin_archive':'garmin_api_extract';row.metrics.date_basis=archive?(typeof a.startTimeLocal==='string'&&validDate(a.startTimeLocal.slice(0,10))?'source_local':`converted:${zone}`):'source_local';rows.set(row.activity_id,row);}
 const fields=Object.create(null);for(const a of raw){if(a&&typeof a==='object'){for(const [k,v] of Object.entries(a)){if(v!==null&&v!==undefined){fields[k]=(fields[k]||0)+1;}}}}
 return {fields,rows:[...rows.values()].sort((a,b)=>b.activity_date.localeCompare(a.activity_date)),total:raw.length,invalid,duplicates,format:archive?'Garmin account archive':'API activity list'};
}
