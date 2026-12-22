import {GARMIN_BASE,PAGE_SIZE,validRange,normalizePage} from '../../packages/providers/garmin-personal.js';
const SUPABASE='https://yrmeepztypfwoddmcqqt.supabase.co';
const PUBLIC_KEY='sb_publishable_OVSvzOywyTZPeSwsO5yQVg_1yGGp1Kj';
const ORIGIN='https://visualizingyourgains.netlify.app';
const json=(status,body)=>Response.json(body,{status,headers:{'Cache-Control':'no-store','X-Content-Type-Options':'nosniff'}});
// Dependency injection for offline tests. All upstream destinations fixed. No logging of keys or data.
export function createHandler({fetcher=fetch,owner=()=>process.env.GARMIN_FOUNDER_USER_ID}={}){
 const request=(url,options={})=>fetcher(url,{...options,redirect:'error',signal:AbortSignal.timeout(8000)});
 return async req=>{
  let stage="request";
  try{
   if(req.method!=='POST')return json(405,{error:'POST required.'});
   if(req.headers.get('origin')!==ORIGIN)return json(403,{error:'Use the production website.'});
   if(!req.headers.get('content-type')?.startsWith('application/json'))return json(415,{error:'JSON required.'});
   const bearer=req.headers.get('authorization')||'';
   if(!/^Bearer [A-Za-z0-9_.-]{20,8192}$/.test(bearer))return json(401,{error:'Sign in again.'});
   const authHeaders={apikey:PUBLIC_KEY,Authorization:bearer};
   stage='supabase_auth';const auth=await request(SUPABASE+'/auth/v1/user',{headers:authHeaders});
   if(!auth.ok)return json(401,{error:'Sign in again.'});
   const user=await auth.json();
   const enabled=!!owner()&&user.id===owner();
   const text=await req.text();if(text.length>8192)return json(413,{error:'Request too large.'});
   let body;try{body=JSON.parse(text);}catch{return json(400,{code:'REQUEST_FORMAT',error:'Invalid request.'});}
   if(!body||typeof body!=='object')return json(400,{code:'REQUEST_FORMAT',error:'Invalid request.'});
   if(body.action==='status')return json(200,{enabled,configured:!!owner(),action:'status'});
   if(!enabled)return json(403,{error:'Personal API testing is restricted to the founder account.'});
   if(!['test','import'].includes(body.action))return json(400,{code:'ACTION_FORMAT',error:'Unknown action.'});
   const key=body.key;
   if(typeof key!=='string'||key.length<20||key.length>2048||/\s/.test(key))return json(400,{code:'KEY_FORMAT',error:'Key validation: enter the original Garmin Personal API key (no internal spaces).'});
   if(body.action==='import'&&!validRange(body.from,body.to,body.offset))return json(400,{code:'DATE_RANGE',error:'Invalid date range or page.'});
   stage='garmin_token';const tokenRes=await request(GARMIN_BASE+'/personalapitoken-service/personal-api/personal-api-key/token',{method:'POST',headers:{Authorization:'ApiKey '+key}});
   if(!tokenRes.ok)return json(tokenRes.status===429?429:502,{code:'GARMIN_TOKEN',upstreamStatus:tokenRes.status,error:`Garmin token exchange rejected (upstream HTTP ${tokenRes.status}). Retest the same key locally; if local test works, report this code.`});
   const raw=await tokenRes.text();let token;try{const t=JSON.parse(raw);token=typeof t==='string'?t:t.access_token||t.accessToken;}catch{token=raw.trim();}
   if(typeof token==='string')token=token.trim();
   if(typeof token!=='string'||!/^[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+$/.test(token))return json(502,{code:'GARMIN_TOKEN_FORMAT',error:'Garmin returned an unexpected token format.'});
   const q=body.action==='test'?new URLSearchParams({start:'0',limit:'1'}):new URLSearchParams({start:String(body.offset),limit:String(PAGE_SIZE),startDate:body.from,endDate:body.to});
   stage='garmin_activities';const result=await request(GARMIN_BASE+'/activitylist-service/activities/search/activities?'+q,{headers:{Authorization:'Bearer '+token,Accept:'application/json'}});
   if(!result.ok)return json(result.status===429?429:502,{code:'GARMIN_ACTIVITY',upstreamStatus:result.status,error:`Garmin activity request failed (upstream HTTP ${result.status}).`});
   const data=await result.json();if(!Array.isArray(data))return json(502,{error:'Unexpected Garmin activity response.'});
   if(body.action==='test')return json(200,{ok:true,found:data.length});
   const rows=normalizePage(data,user.id,body.from,body.to);for(const row of rows){row.metrics.source='garmin_api';row.metrics.date_basis='source_local';}
   if(rows.length){stage='database_write';const saved=await request(SUPABASE+'/rest/v1/garmin_activities?on_conflict=user_id,activity_id',{method:'POST',headers:{...authHeaders,'Content-Type':'application/json',Prefer:'resolution=merge-duplicates,return=minimal'},body:JSON.stringify(rows)});if(!saved.ok)return json(502,{code:'DATABASE_WRITE',upstreamStatus:saved.status,error:`Database write failed (${saved.status}). Apply migration 0004 and verify access.`});}
   return json(200,{ok:true,received:data.length,saved:rows.length,skipped:data.length-rows.length,nextOffset:data.length===PAGE_SIZE?body.offset+PAGE_SIZE:null});
  }catch{return json(502,{code:'NETWORK_OR_TIMEOUT',error:`Request failed or timed out at ${stage}. No credentials returned. Retry the same batch.`});}
 };
}
export default createHandler();
