import {bodyMetrics,validBodyEntry} from '../../packages/analytics/body.js';
export const escapeHtml = value => String(value??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
export function localToday(now=new Date()){return `${now.getFullYear()}-${String(now.getMonth()+1).padStart(2,'0')}-${String(now.getDate()).padStart(2,'0')}`;}
export function measurementPayload(userId,entry,today=localToday()){
 if(!userId||!validBodyEntry(entry)||entry.date>today)throw Error('Enter a valid date and value for the selected measurement.');
 return {user_id:userId,metric_id:entry.metric,measured_on:entry.date,value:entry.value,unit:bodyMetrics[entry.metric].unit};
}
export function normalizeRows(rows){return rows.map(r=>({metric:r.metric_id,date:r.measured_on,value:r.value})).filter(validBodyEntry);}
export function chartPoints(entries,metric,days,today=localToday()){
 const start=new Date(Date.parse(today+'T00:00:00Z')-(days-1)*86400000).toISOString().slice(0,10);
 return entries.filter(e=>e.metric===metric&&e.date>=start&&e.date<=today).sort((a,b)=>a.date.localeCompare(b.date));
}
