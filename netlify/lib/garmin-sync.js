import {GARMIN_BASE,PAGE_SIZE,normalizePage} from '../../packages/providers/garmin-personal.js';
export const SYNC_BUILD='0.2.7';
export const SUPABASE_URL='https://yrmeepztypfwoddmcqqt.supabase.co';
export const validPersonalKey=key=>typeof key==='string'&&key.length>=20&&key.length<=2048&&!/\s/.test(key);
export class SyncError extends Error{constructor(code,stage,status=null){super(code);this.code=code;this.stage=stage;this.upstreamStatus=status;}}
export function parseToken(raw){let token;try{const v=JSON.parse(raw);token=typeof v==='string'?v:v?.access_token||v?.accessToken;}catch{token=raw;}if(typeof token==='string')token=token.trim();if(!/^[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+$/.test(token||''))throw new SyncError('GARMIN_TOKEN_FORMAT','garmin_token');return token;}
// Bounded requests, no upstream response bodies or secrets in errors/logs.
async function request(fetcher,url,opts,stage,code,timeout){let r;try{r=await fetcher(url,{...opts,redirect:'error',signal:AbortSignal.timeout(timeout)});}catch{throw new SyncError('NETWORK_OR_TIMEOUT',stage);}if(!r.ok)throw new SyncError(code,stage,r.status);return r;}
export async function getToken(key,fetcher=fetch,timeout=8000){if(!validPersonalKey(key))throw new SyncError('KEY_FORMAT','key_validation');const r=await request(fetcher,GARMIN_BASE+'/personalapitoken-service/personal-api/personal-api-key/token',{method:'POST',headers:{Authorization:'ApiKey '+key}},'garmin_token','GARMIN_TOKEN',timeout);let raw;try{raw=await r.text();}catch{throw new SyncError('NETWORK_OR_TIMEOUT','garmin_token');}return parseToken(raw);}
export async function getActivities(token,query,fetcher=fetch,timeout=8000){const r=await request(fetcher,GARMIN_BASE+'/activitylist-service/activities/search/activities?'+new URLSearchParams(query),{headers:{Authorization:'Bearer '+token,Accept:'application/json'}},'garmin_activities','GARMIN_ACTIVITY',timeout);let data;try{data=await r.json();}catch{throw new SyncError('GARMIN_ACTIVITY_FORMAT','garmin_activities');}if(!Array.isArray(data)||data.length>Number(query.limit))throw new SyncError('GARMIN_ACTIVITY_FORMAT','garmin_activities');return data;}
export function recentWindow(now=new Date()){const end=new Date(now);end.setUTCDate(end.getUTCDate()+1);const start=new Date(now);start.setUTCDate(start.getUTCDate()-7);return {from:start.toISOString().slice(0,10),to:end.toISOString().slice(0,10)};}
export function normalizedSyncRows(data,uid,from,to){const rows=normalizePage(data,uid,from,to);for(const row of rows){row.metrics.source='garmin_api';row.metrics.date_basis='source_local';}return rows;}
export async function saveRows(rows,headers,fetcher=fetch,timeout=8000){if(!rows.length)return;await request(fetcher,SUPABASE_URL+'/rest/v1/garmin_activities?on_conflict=user_id,activity_id',{method:'POST',headers:{...headers,'Content-Type':'application/json',Prefer:'resolution=merge-duplicates,return=minimal'},body:JSON.stringify(rows)},'database_write','DATABASE_WRITE',timeout);}
// Experimental founder-only personal cloud sync. No browser inputs; fixed account and URL.
// Disabled by default. Never uses this credential for multi-user integration.
export async function runScheduled(env,fetcher=fetch,now=new Date()){
 if(env.GARMIN_AUTO_SYNC_ENABLED!=='true')return {status:'disabled'};
 // Require administrator to opt in after manual test and verify key ownership.
 const uid=env.GARMIN_FOUNDER_USER_ID,key=env.GARMIN_PERSONAL_SYNC_KEY,secret=env.SUPABASE_SYNC_SECRET;
 if(!/^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$/i.test(uid||'')||!validPersonalKey(key)||!/^sb_secret_[A-Za-z0-9_-]{20,}$/.test(secret||''))return {status:'configuration_required'};
 try{const {from,to}=recentWindow(now),token=await getToken(key,fetcher,5000);const first=await getActivities(token,{start:'0',limit:String(PAGE_SIZE),startDate:from,endDate:to},fetcher,5000);let all=first;if(first.length===PAGE_SIZE){const second=await getActivities(token,{start:String(PAGE_SIZE),limit:String(PAGE_SIZE),startDate:from,endDate:to},fetcher,5000);if(second.length===PAGE_SIZE)return {status:'window_limit',received:first.length+second.length};all=[...first,...second];}
 const map=new Map();for(let i=0;i<all.length;i+=PAGE_SIZE)for(const r of normalizedSyncRows(all.slice(i,i+PAGE_SIZE),uid,from,to))map.set(r.activity_id,r);const rows=[...map.values()];if(all.length&&!rows.length)return {status:'no_valid_rows',received:all.length};await saveRows(rows,{apikey:secret},fetcher,5000);return {status:'ok',received:all.length,saved:rows.length,skipped:all.length-rows.length};
 }catch(e){return {status:'failed',code:e instanceof SyncError?e.code:'UNEXPECTED',stage:e instanceof SyncError?e.stage:'internal',upstreamStatus:e instanceof SyncError?e.upstreamStatus:null};}
}
