import {PAGE_SIZE,validRange} from '../../packages/providers/garmin-personal.js';
import {getToken,getActivities,normalizedSyncRows,saveRows,SyncError,SYNC_BUILD,validPersonalKey} from '../lib/garmin-sync.js';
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
   if(body.action==='status')return json(200,{enabled,configured:!!owner(),action:'status',build:SYNC_BUILD,scheduledEnabled:enabled&&process.env.GARMIN_AUTO_SYNC_ENABLED==='true'});
   if(!enabled)return json(403,{error:'Personal API testing is restricted to the founder account.'});
   if(!['test','import'].includes(body.action))return json(400,{code:'ACTION_FORMAT',error:'Unknown action.'});
   const key=body.key;
   if(!validPersonalKey(key))return json(400,{code:'KEY_FORMAT',error:'Key validation: enter the original Garmin Personal API key (no internal spaces).'});
   if(body.action==='import'&&!validRange(body.from,body.to,body.offset))return json(400,{code:'DATE_RANGE',error:'Invalid date range or page.'});
   stage='garmin_token';const token=await getToken(key,fetcher);
   const q=body.action==='test'?{start:'0',limit:'5'}:{start:String(body.offset),limit:String(PAGE_SIZE),startDate:body.from,endDate:body.to};
   stage='garmin_activities';const data=await getActivities(token,q,fetcher);
   if(body.action==='test')return json(200,{ok:true,found:data.length});
   const rows=normalizedSyncRows(data,user.id,body.from,body.to);
   stage='database_write';await saveRows(rows,authHeaders,fetcher);
   return json(200,{ok:true,received:data.length,saved:rows.length,skipped:data.length-rows.length,nextOffset:data.length===PAGE_SIZE?body.offset+PAGE_SIZE:null});
  }catch(e){if(e instanceof SyncError)return json(e.upstreamStatus===429?429:502,{code:e.code,stage:e.stage,upstreamStatus:e.upstreamStatus,build:SYNC_BUILD,error:`${e.code} at ${e.stage}${e.upstreamStatus?' (upstream HTTP '+e.upstreamStatus+')':''}. No credentials returned.`});return json(502,{code:'NETWORK_OR_TIMEOUT',stage,build:SYNC_BUILD,error:`Request failed or timed out at ${stage}. No credentials returned.`});}
 };
}
export default createHandler();
