import test from 'node:test';
import assert from 'node:assert/strict';
import {randomBytes} from 'node:crypto';
import {once} from 'node:events';
import {createCallSandbox} from '../src/callSandbox.js';
async function setup(t,options={}){
 const token=randomBytes(32).toString('hex');
 const server=createCallSandbox({token,...options}).listen(0,'127.0.0.1');
 await once(server,'listening');
 t.after(()=>{server.closeAllConnections();server.close();});
 return (body,signal,auth=token)=>fetch('http://127.0.0.1:'+server.address().port+'/internal/call',{method:'POST',headers:{authorization:'Bearer '+auth},body,signal});
}
test('Nur autorisierte synthetische Aufgaben',async t=>{
 assert.throws(()=>createCallSandbox({}));
 const post=await setup(t);
 assert.equal((await post('bridge13',undefined,'wrong')).status,401);
 assert.equal((await post('Freitext')).status,400);
 assert.equal((await post('x'.repeat(65))).status,413);
 for(const lesson of ['bridge13','array24'])assert.deepEqual(await (await post(lesson)).json(),{lesson,synthetic:true});
});
test('Keine beliebigen Ausgaben',async t=>{
 const post=await setup(t,{respond:async()=> 'x'.repeat(5000)});
 assert.equal((await post('array24')).status,502);
});
test('Zeitlimit beendet Verarbeitung',async t=>{
 let stopped=false;
 const post=await setup(t,{timeoutMs:60,respond:async (_,signal)=>{await once(signal,'abort');stopped=true;}});
 assert.equal((await post('array24')).status,504);
 assert.ok(stopped);
});
test('Abbruch des Clients erreicht die Verarbeitung',{timeout:2500},async t=>{
 function deferred(){
   let resolve;
   const promise=new Promise(done=>{resolve=done;});
   return {promise,resolve};
 }
 const started=deferred(), stopped=deferred();
 const post=await setup(t,{respond:async (_,signal)=>{started.resolve();await once(signal,'abort');stopped.resolve();}});
 const c=new AbortController();
 const pending=post('bridge13',c.signal);
 await started.promise;c.abort();await assert.rejects(pending);await stopped.promise;
});
