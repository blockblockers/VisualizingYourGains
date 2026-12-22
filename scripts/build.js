import {cpSync,mkdirSync,rmSync,readFileSync,writeFileSync} from 'node:fs';
rmSync('dist',{recursive:true,force:true});mkdirSync('dist/demo',{recursive:true});cpSync('apps/web','dist/demo',{recursive:true});for(const p of ['domain','analytics','geo','providers'])cpSync('packages/'+p,'dist/demo/packages/'+p,{recursive:true});cpSync('fixtures','dist/demo/fixtures',{recursive:true});
// Root private workspace, separate from demo. No health data or auth responses are cached.
for(const f of ['style.css','icon.svg','icon-192.png','icon-512.png','manifest.webmanifest'])cpSync('apps/web/'+f,'dist/'+f);
for(const f of ['index.html','account.css','activity-import-template.csv'])cpSync('apps/account/'+f,'dist/'+f);
cpSync('apps/account/sw.js','dist/sw.js');
// Disable prior demo worker; prevent old local measurement storage from appearing in the public demo.
cpSync('apps/account/sw.js','dist/demo/sw.js');
let demo=readFileSync('dist/demo/index.html','utf8').replace('Demo workspace','Fictional demo workspace').replace('v0.1.2 design prototype · Demo values and people are fictional; manual measurements are local only.','v0.2.0 · Fictional demo only. <a href="/">Return to private account</a>');writeFileSync('dist/demo/index.html',demo);
const {build}=await import('esbuild');await build({entryPoints:['apps/account/account.js'],bundle:true,format:'esm',platform:'browser',outfile:'dist/account.js',minify:true});
console.log('Static deployment ready: dist/ (account + isolated demo)');
