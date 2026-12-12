import {readFileSync,writeFileSync} from 'node:fs';
const read=p=>readFileSync(p,'utf8');
const files=['packages/analytics/metrics.js','packages/geo/route.js','packages/geo/journeys.js','packages/geo/us-outline.js','packages/analytics/records.js','fixtures/demo.js','packages/analytics/body.js','apps/web/body-view.js','apps/web/app.js'];
const js=files.map(f=>read(f).replace(/\bexport\s+(?=(?:const|function)\b)/g,'').replace(/^import .*?;\s*/gm,'')).join('\n');
const html=read('apps/web/index.html').replace(/<link rel="manifest"[^>]*>/g,'').replace(/<link rel="icon"[^>]*>/g,'').replace('<link rel="stylesheet" href="style.css">',()=>'<style>'+read('apps/web/style.css')+'</style>').replace('<script type="module" src="app.js"></script>',()=>'<script type="module">'+js+'</script>');
writeFileSync('preview.html',html);
