import {summary} from './history.js';
const DAY=86400000;
export const iso=d=>new Date(d).toISOString().slice(0,10);
export const validDate=d=>typeof d==='string'&&/^\d{4}-\d{2}-\d{2}$/.test(d)&&Number.isFinite(Date.parse(d))&&iso(Date.parse(d))===d;
export const shift=(d,n)=>iso(Date.parse(d)+n*DAY);
export const inRange=(d,r)=>validDate(d)&&d>=r.from&&d<=r.to;
export const presets=[['1','Today'],['7','7 days'],['30','30 days'],['90','90 days'],['180','180 days'],['365','365 days'],['730','2 years (730 days)'],['1825','5 years (1,825 days)'],['ytd','Year to date'],['year','Calendar year'],['all','Max history'],['custom','Custom dates']];
export function rangeFor({preset='ytd',year,from,to},today,earliest=today){
 if(!validDate(today))throw Error('Invalid current date');
 if(preset==='custom'){if(!validDate(from)||!validDate(to)||from>to||to>today||from<'1900-01-01')throw Error('Choose valid dates through today, start before end.');return {from,to};}
 if(preset==='all')return {from:validDate(earliest)&&earliest<today?earliest:today,to:today};
 if(preset==='year'){if(!/^\d{4}$/.test(String(year))||year>today.slice(0,4)||Number(year)<1900)throw Error('Invalid year');return {from:year+'-01-01',to:year===today.slice(0,4)?today:year+'-12-31'};}
 if(preset==='ytd')return {from:today.slice(0,4)+'-01-01',to:today};
 if(!presets.some(([k])=>k===preset))throw Error('Invalid preset');
 return {from:shift(today,1-Number(preset)),to:today};
}
export function grainFor(r,requested='auto'){
 const days=(Date.parse(r.to)-Date.parse(r.from))/DAY+1;
 if(requested!=='auto'&&['day','week','month','year'].includes(requested))return requested;
 return days<=45?'day':days<=185?'week':days<=365*6?'month':'year';
}
export function bucketKey(date,grain){if(grain==='day')return date;if(grain==='week')return shift(date,-((new Date(date).getUTCDay()+6)%7));if(grain==='month')return date.slice(0,7);return date.slice(0,4);}
export function bucketHistory(rows,range,requested='auto',events=[]){
 const grain=grainFor(range,requested),map=new Map();
 // Bound the browser rendering cost. Explicit overly dense selections are rejected by the scope controller, not silently truncated.
 for(let d=range.from;d<=range.to;d=shift(d,1)){const key=bucketKey(d,grain);if(!map.has(key))map.set(key,{rows:[],records:0});}
 for(const a of rows){if(inRange(a.activity_date,range))map.get(bucketKey(a.activity_date,grain))?.rows.push(a);}
 for(const e of events){if(inRange(e.date,range)){const b=map.get(bucketKey(e.date,grain));if(b)b.records++;}}
 return {grain,bins:[...map].map(([key,b])=>({month:key,...summary(b.rows),records:b.records}))};
}
export function createScope(today){let config={preset:'ytd',year:today.slice(0,4),grain:'auto'},bounds=new Map(),listeners=new Set();const earliest=()=>[today,...bounds.values()].sort()[0];
 const get=()=>({...config,...rangeFor(config,today,earliest())});
 const emit=()=>{for(const fn of listeners)fn(get());};
 return {get,subscribe(fn){listeners.add(fn);return ()=>listeners.delete(fn);},set(next){const c={...config,...next};const r=rangeFor(c,today,earliest());if(c.grain==='day'&&(Date.parse(r.to)-Date.parse(r.from))/DAY>=730)throw Error('Daily chart detail is limited to 730 days. Choose Auto, Week, Month or Year.');config=c;emit();},bound(key,dates){const min=dates.filter(d=>validDate(d)&&d<=today&&d>='1900-01-01').sort()[0];const old=earliest();if(min)bounds.set(key,min);else bounds.delete(key);if(earliest()!==old){if(config.preset==='all'&&config.grain==='day'&&(Date.parse(today)-Date.parse(earliest()))/DAY>=730)config.grain='auto';emit();}},years(){return Array.from({length:Number(today.slice(0,4))-Number(earliest().slice(0,4))+1},(_,i)=>String(Number(today.slice(0,4))-i));}};
}
