// Migration worker: remove legacy cache-first shell, do not cache any requests.
self.addEventListener('install',()=>self.skipWaiting());
self.addEventListener('activate',e=>e.waitUntil((async()=>{for(const k of await caches.keys())if(k.startsWith('visualizingyourgains-demo-')||k.startsWith('pulseatlas-demo-'))await caches.delete(k);await self.clients.claim();})()));
