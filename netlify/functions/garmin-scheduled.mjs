import {runScheduled,SYNC_BUILD} from '../lib/garmin-sync.js';
// Not an HTTP endpoint in production. Scheduled runs are opt-in using server secrets.
export const config={schedule:'15 */6 * * *'};
export default async function(){const result=await runScheduled(process.env);console.log(JSON.stringify({job:'garmin-scheduled',build:SYNC_BUILD,...result}));}
