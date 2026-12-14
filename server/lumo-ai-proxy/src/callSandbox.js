// Separate loopback-only contract test. No provider, free text or child data.
import {createServer} from 'node:http';
import {timingSafeEqual} from 'node:crypto';
import {pathToFileURL} from 'node:url';
import {createAdultTutorPilot, createOpenAiStrategySelector, parsePilotTurn} from './adultTutorPilot.js';

const lessons = new Set(['bridge13', 'array24']);
export function createCallSandbox({token, respond = async id => id, timeoutMs = 1500,
  pilot = createAdultTutorPilot()}) {
  if (!/^[a-zA-Z0-9_-]{32,128}$/.test(token ?? '')) throw Error('Testzugang fehlt');
  const expected = Buffer.from('Bearer ' + token);
  return createServer({maxHeaderSize:4096,requestTimeout:3000}, async (req,res)=>{
    function send(status, body) {
      if (res.destroyed || res.writableEnded) return;
      res.writeHead(status, {'content-type':'application/json; charset=utf-8','cache-control':'no-store','connection':'close'});
      res.end(JSON.stringify(body));
    }
    const auth=Buffer.from(req.headers.authorization ?? '');
    if(auth.length!==expected.length || !timingSafeEqual(auth,expected))return send(401,{error:'Testzugang verweigert'});
    const adultTurn = req.url === '/internal/adult-tutor/turn';
    if(req.method!=='POST'||(!adultTurn && req.url!=='/internal/call'))return send(404,{error:'Unbekannter Testpfad'});
    if (adultTurn && (!['127.0.0.1','::1','::ffff:127.0.0.1'].includes(req.socket.localAddress)
      || req.headers['content-type']?.split(';')[0] !== 'application/json')) {
      return send(403,{error:'Nur lokaler synthetischer JSON-Test.'});
    }
    const controller=new AbortController();
    const {signal}=controller;
    res.once('close',()=>controller.abort());
    const timer=setTimeout(()=>{send(504,{error:'Zeit abgelaufen'});controller.abort();},timeoutMs);
    try {
      const chunks=[];
      let bytes=0;
      for await(const chunk of req){
        bytes+=chunk.length;
        if(bytes>(adultTurn ? 512 : 64))return send(413,{error:'Eingabe zu groß'});
        chunks.push(chunk);
      }
      const body=Buffer.concat(chunks).toString('utf8');
      if (adultTurn) {
        let exercise;
        try { exercise=parsePilotTurn(JSON.parse(body)); }
        catch {return send(400,{error:'Nur synthetische Aufgaben erlaubt'});}
        if (signal.aborted) return;
        const result=await pilot.turn(exercise,signal);
        if (signal.aborted) return;
        return send(200,result);
      }
      if(!lessons.has(body))return send(400,{error:'Nur synthetische Aufgaben erlaubt'});
      if(signal.aborted)return;
      const id=await respond(body,signal);
      if(signal.aborted)return;
      if(id!==body)return send(502,{error:'Ungültige Antwort'});
      send(200,{lesson:id,synthetic:true});
    }catch{
      if(!signal.aborted)send(503,{error:'Testdienst nicht verfügbar'});
    }finally{clearTimeout(timer);}
  });
}
if(process.argv[1] && import.meta.url===pathToFileURL(process.argv[1]).href){
  const withProvider = process.env.LUMO_ADULT_PILOT_WITH_PROVIDER === '1';
  const pilot = createAdultTutorPilot({
    select: withProvider ? createOpenAiStrategySelector({apiKey: process.env.LUMO_ADULT_PILOT_OPENAI_API_KEY}) : undefined,
    limit: withProvider ? Number(process.env.LUMO_ADULT_PILOT_LIMIT ?? 12) : 0,
  });
  createCallSandbox({token:process.env.LUMO_SYNTHETIC_TOKEN, pilot,
    timeoutMs: withProvider ? 5000 : 1500}).listen(8791,'127.0.0.1');
}
