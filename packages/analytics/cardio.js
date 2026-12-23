import {eligible,sportOf} from './history.js';
import {series,numeric} from './archive.js';
import {shift,inRange,bucketKey,grainFor} from './time-range.js';
const mean=v=>v.length?v.reduce((a,b)=>a+b,0)/v.length:null;
const positive=v=>numeric(v)&&v>0;
const nonnegative=v=>numeric(v)&&v>=0;
export const median=v=>{const a=v.filter(numeric).sort((a,b)=>a-b);return !a.length?null:(a[(a.length-1)>>1]+a[a.length>>1])/2;};
// A descriptive session-summary comparison, not a physiological efficiency test.
// Require same exact sport, measured distance and moving time, and positive HR.
export function matchedSessions(activities,range,sport,band,duration){
 if(!sport||sport==='all')return [];
 return eligible(activities).filter(a=>inRange(a.activity_date,range)&&sportOf(a)===sport).flatMap(a=>{
  const m=a.metrics||{};if(!positive(m.distance)||!positive(m.movingDuration)||!positive(m.averageHR)||m.averageHR<band[0]||m.averageHR>band[1]||m.movingDuration/60<duration[0]||m.movingDuration/60>duration[1])return [];
  return [{date:a.activity_date,id:a.activity_id,hr:m.averageHR,speed:m.distance/m.movingDuration*3600/1609.344,minutes:m.movingDuration/60,distance:m.distance/1609.344}];
 }).sort((a,b)=>a.date.localeCompare(b.date)||String(a.id).localeCompare(String(b.id)));
}
export function sessionTrend(rows,range,requested){const grain=grainFor(range,requested),groups=new Map();for(const r of rows){const k=bucketKey(r.date,grain);if(!groups.has(k))groups.set(k,[]);groups.get(k).push(r);}return [...groups].sort(([a],[b])=>a.localeCompare(b)).map(([date,a])=>({date,n:a.length,speed:median(a.map(x=>x.speed)),hr:median(a.map(x=>x.hr))}));}
export function splitComparison(rows,range){const mid=shift(range.from,Math.floor((Date.parse(range.to)-Date.parse(range.from))/86400000/2));const before=rows.filter(r=>r.date<=mid),after=rows.filter(r=>r.date>mid);const summarize=a=>({n:a.length,speed:median(a.map(r=>r.speed)),hr:median(a.map(r=>r.hr))});return {mid,before:summarize(before),after:summarize(after)};}
// Baseline excludes current date and uses previous 28 calendar days, at least 14 valid days.
export function recoveryTrend(observations,category,key,source,range,div=1){
 const all=series(observations,category,key,source,shift(range.from,-28),range.to).filter(p=>nonnegative(p.value)&&((key!=='resting_hr'&&key!=='sleep_s')||positive(p.value)));
 const byDay=new Map(all.map(p=>[p.date,p.value/div]));return all.filter(p=>inRange(p.date,range)).map(p=>{
 const trailing=[];for(let i=1;i<=28;i++){const v=byDay.get(shift(p.date,-i));if(numeric(v))trailing.push(v);}return {date:p.date,value:p.value/div,baseline:trailing.length>=14?median(trailing):null,coverage:trailing.length};});
}
// Total workout minutes by recorded local day. Absent activity day is unknown, not zero.
export function dailyTraining(activities,sport='all'){const days=new Map();for(const a of eligible(activities)){if(sport!=='all'&&sportOf(a)!==sport)continue;const m=a.metrics||{};if(!nonnegative(m.duration))continue;days.set(a.activity_date,(days.get(a.activity_date)||0)+m.duration/60);}return days;}
export function nextDayPairs(activities,recovery,sport='all',lag=1){const days=dailyTraining(activities,sport);return recovery.flatMap(p=>{const date=shift(p.date,-lag),training=days.get(date);return numeric(training)?[{date:p.date,training,value:p.value}]:[];});}
export function pearson(pairs){if(pairs.length<30)return null;const x=pairs.map(p=>p.training),y=pairs.map(p=>p.value),mx=mean(x),my=mean(y);let xx=0,yy=0,xy=0;for(let i=0;i<x.length;i++){const a=x[i]-mx,b=y[i]-my;xx+=a*a;yy+=b*b;xy+=a*b;}return xx>0&&yy>0?Math.max(-1,Math.min(1,xy/Math.sqrt(xx*yy))):null;}
