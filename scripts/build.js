import {cpSync,mkdirSync,rmSync} from 'node:fs';
rmSync('dist',{recursive:true,force:true});mkdirSync('dist');cpSync('apps/web','dist',{recursive:true});for(const p of ['domain','analytics','geo','providers'])cpSync('packages/'+p,'dist/packages/'+p,{recursive:true});cpSync('fixtures','dist/fixtures',{recursive:true});console.log('Static deployment ready: dist/');
