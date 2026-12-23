# Optional: python -m pip install playwright; python -m playwright install chromium
# Runs with fictional in-memory records, no real database or Garmin requests.
from pathlib import Path
import re,json,shutil,tempfile
from datetime import datetime, timezone
from playwright.sync_api import sync_playwright
root=Path(__file__).resolve().parents[1]; ordered=[]; seen=set()
pattern=re.compile(r"(\b(?:import|export)\s+[^;\n]*?\sfrom\s*)(['\"])([^'\"]+)\2")
mock='''export function createClient(){
const uid='mock-user';const session={user:{id:uid,email:'demo@example.test'},access_token:'mock'};
const a=(id,date,sport,dist,duration)=>({activity_id:id,activity_date:date,activity_name:sport+' session',sport,start_local:date+'T08:00:00',start_gmt:date+'T15:00:00Z',is_parent:false,garmin_pr:false,metrics:{distance:dist,duration,movingDuration:duration,averageHR:130,moderateIntensityMinutes:20,vigorousIntensityMinutes:12,hrTimeInZone_4:720,exercise_groups:[{category:'BENCH_PRESS',sets:3,reps:24}]}});
const activities=[a('a','2023-07-13','cycling',16093.44,3600),a('b','2025-06-12','cycling',32186.88,5400),a('c','2026-12-20','cycling',48280.32,7200),a('d','2026-12-21','strength_training',0,1800)];
const db={garmin_activities:activities,manual_measurements:[{metric_id:'weight',measured_on:'2023-07-13',value:190},{metric_id:'weight',measured_on:'2026-12-20',value:185}],garmin_observations:[{category:'wellness',record_key:'a',observed_on:'2023-07-12',source_series:'daily',metrics:{resting_hr:65}},{category:'wellness',record_key:'b',observed_on:'2026-12-20',source_series:'daily',metrics:{resting_hr:60}}],garmin_activity_details:[{activity_id:'c',sample_count:3,points:[[0,120,null,null,null,null,null,null,null],[60,150,null,null,null,null,null,null,null],[120,130,null,null,null,null,null,null,null]],laps:[],session:{timer_s:120}}]};
function query(name){let data=[...(db[name]||[])],start=0,end=Infinity;const q={select(){return q},eq(k,v){if(k!=='user_id')data=data.filter(r=>r[k]===v);return q},gte(k,v){data=data.filter(r=>r[k]>=v);return q},lte(k,v){data=data.filter(r=>r[k]<=v);return q},in(k,v){data=data.filter(r=>v.includes(r[k]));return q},order(k,o){data.sort((a,b)=>String(a[k]??'').localeCompare(String(b[k]??''))*(o?.ascending===false?-1:1));return q},range(a,b){start=a;end=b+1;return q},limit(n){end=n;return q},then(ok){return Promise.resolve({data:data.slice(start,end),count:data.length,error:null}).then(ok)}};return q;}
return {from:query,auth:{onAuthStateChange(fn){setTimeout(()=>fn('INITIAL_SESSION',session),0)},getSession:async()=>({data:{session}}),signOut:async()=>({error:null})}};}
'''
def add(p):
 k=str(p)
 if k in seen:return
 seen.add(k)
 if k=='@supabase/supabase-js':ordered.append([k,mock,[]]);return
 txt=p.read_text(); deps=[]
 def sub(m):
  dep=m.group(3); path=dep if not dep.startswith('.') else (p.parent/dep).resolve(); add(path); token='__MOD_'+str(len(deps))+'__';deps.append([token,str(path)]);return m.group(1)+m.group(2)+token+m.group(2)
 txt=pattern.sub(sub,txt);ordered.append([k,txt,deps])
add(root/'apps/account/account.js')
html=(root/'apps/account/index.html').read_text();html=re.sub(r'<link[^>]*>','',html);html=re.sub(r'<script[^>]*></script>','',html);html=html.replace('</head>','<style>'+ (root/'apps/web/style.css').read_text()+(root/'apps/account/account.css').read_text()+'</style></head>');
with sync_playwright() as p:
 b=p.chromium.launch(executable_path=shutil.which('chromium') or shutil.which('google-chrome'),headless=True,args=['--no-sandbox','--disable-dev-shm-usage']);page=b.new_page(viewport={'width':1440,'height':1000});errors=[];page.on('pageerror',lambda e:errors.append(str(e)))
 page.clock.install(time=datetime(2026,12,22,12,0,tzinfo=timezone.utc));page.set_content(html);page.evaluate('''async ([mods,entry])=>{window.fetch=async()=>({ok:true,json:async()=>({enabled:true,configured:true})});const urls={};for(const [key,raw,deps] of mods){let code=raw;for(const [token,dep] of deps)code=code.replaceAll(token,urls[dep]);urls[key]=URL.createObjectURL(new Blob([code],{type:'text/javascript'}));}await import(urls[entry]);}''',[ordered,str(root/'apps/account/account.js')]);page.wait_for_selector('text=Performance overview');page.wait_for_timeout(300);print('initial',errors)
 for v in ['overview','activities','workouts','intensity','health','strength','body','records','challenges','explore','import']:
  page.locator(f'[data-nav="{v}"]').click();assert page.locator('#workspace').get_attribute('data-view')==v; visible=page.locator('.view-block:visible').count();assert visible>0,(v,visible); print(v,visible)
 page.locator('[data-nav="overview"]').click();page.select_option('#range-preset','all');page.wait_for_timeout(200);assert '2023-07-12' in page.locator('#range-bar').inner_text();assert '4' in page.locator('.hist-kpi:visible').first.inner_text();page.evaluate("window.scrollTo(0,0)");page.screenshot(path=str(Path(tempfile.gettempdir())/'vyg-smoke-desktop.png'));
 page.select_option('#range-preset','7');page.wait_for_timeout(200);assert '2' in page.locator('.hist-kpi:visible').first.inner_text();page.locator('[data-nav="activities"]').click();page.wait_for_timeout(100);assert '2 saved activity summaries in range' in page.locator('#garmin-summary').inner_text();page.locator('[data-nav="workouts"]').click();page.locator('#fit-load').click();page.locator('#fit-chart h4').filter(has_text='Heart rate (bpm)').wait_for(timeout=4000);page.locator('[data-nav="health"]').click();page.select_option('#range-preset','all');assert '2' in page.locator('.hist-kpi:visible').first.inner_text();page.locator('[data-nav="intensity"]').click();assert page.locator('#cardio-sport').is_visible();page.select_option('#cardio-band','120-150');assert page.get_by_text('Comparable cardiovascular sessions').is_visible();page.locator('[data-nav="health"]').click();page.select_option('#cardio-lag','7');assert page.get_by_text('Recovery baseline explorer').is_visible();page.locator('[data-nav="body"]').click();assert '2 readings' in page.locator('#body-panel').inner_text();page.locator('[data-nav="import"]').click();assert not page.locator('#range-bar').is_visible();assert page.locator('#archive-files').is_visible();assert page.locator('#fit-files').is_visible();
 page.set_viewport_size({'width':390,'height':844});page.select_option('#mobile-view','overview');assert page.locator('#view-title').inner_text()=='Overview';page.select_option('#range-preset','30');page.screenshot(path=str(Path(tempfile.gettempdir())/'vyg-smoke-mobile.png'));print('overflow',page.evaluate('document.documentElement.scrollWidth>innerWidth'));print('errors',errors);assert not errors;print('Browser smoke passed');b.close()
