// Founder-only adapter. No credential or full vendor payload persistence.
export const GARMIN_BASE='https://personal.connectapi.garmin.com';
export const PAGE_SIZE=50;
export const validDate=s=>typeof s==='string'&&/^\d{4}-\d{2}-\d{2}$/.test(s)&&Number.isFinite(Date.parse(s))&&new Date(s+'T00:00:00Z').toISOString().slice(0,10)===s;
export function validRange(from,to,offset){return validDate(from)&&validDate(to)&&from<=to&&Number.isInteger(offset)&&offset>=0&&offset<=100000&&offset%PAGE_SIZE===0;}
const number=(v,max=1e9)=>typeof v==='number'&&Number.isFinite(v)&&v>=0&&v<=max?v:null;
const str=(v,max)=>typeof v==='string'?v.slice(0,max):null;
export function normalizeActivity(a,userId,from,to){
 if(!a||typeof a!=='object')return null;
 const id=typeof a.activityId==='number'&&Number.isSafeInteger(a.activityId)?String(a.activityId):typeof a.activityId==='string'?a.activityId:'';
 const day=typeof a.startTimeLocal==='string'?a.startTimeLocal.slice(0,10):'';
 if(!/^\d{1,24}$/.test(id)||!validDate(day)||day<from||day>to)return null;
 const metrics={};
 for(const k of ['distance','duration','movingDuration','elapsedDuration','averageHR','maxHR','moderateIntensityMinutes','vigorousIntensityMinutes','hrTimeInZone_1','hrTimeInZone_2','hrTimeInZone_3','hrTimeInZone_4','hrTimeInZone_5','fastestSplit_1000','fastestSplit_1609','fastestSplit_5000','aerobicTrainingEffect','anaerobicTrainingEffect','averageSpeed','maxSpeed','elevationGain','avgPower','maxPower','steps','calories'])metrics[k]=number(a[k]);
 return {user_id:userId,activity_id:id,activity_date:day,activity_name:str(a.activityName,200),sport:str(a.activityType?.typeKey,100),start_local:str(a.startTimeLocal,40),start_gmt:str(a.startTimeGMT,40),is_parent:typeof a.isParent==='boolean'?a.isParent:typeof a.parent==='boolean'?a.parent:null, is_manual:typeof a.isManualActivity==='boolean'?a.isManualActivity:typeof a.manualActivity==='boolean'?a.manualActivity:null,garmin_pr:typeof a.isPR==='boolean'?a.isPR:typeof a.pr==='boolean'?a.pr:null,metrics,imported_at:new Date().toISOString()};
}
export function normalizePage(data,userId,from,to){if(!Array.isArray(data)||data.length>PAGE_SIZE)throw new Error('Unexpected activity response.');const map=new Map();for(const a of data){const row=normalizeActivity(a,userId,from,to);if(row)map.set(row.activity_id,row);}return [...map.values()];}
