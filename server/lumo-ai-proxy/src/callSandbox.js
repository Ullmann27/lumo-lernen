// Separate loopback-only contract test. No provider, free text or child data.
import {createServer} from 'node:http';
import {timingSafeEqual} from 'node:crypto';
import {pathToFileURL} from 'node:url';

const lessons = new Set(['bridge13', 'array24']);
export function createCallSandbox({token, respond = async id => id, timeoutMs = 1500}) {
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
    if(req.method!=='POST'||req.url!=='/internal/call')return send(404,{error:'Unbekannter Testpfad'});
    const controller=new AbortController();
    const {signal}=controller;
    res.once('close',()=>controller.abort());
    const timer=setTimeout(()=>{send(504,{error:'Zeit abgelaufen'});controller.abort();},timeoutMs);
    try {
      let body='';
      for await(const chunk of req){
        if(chunk.length+Buffer.byteLength(body)>64)return send(413,{error:'Eingabe zu groß'});
        body+=chunk.toString('utf8');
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
  createCallSandbox({token:process.env.LUMO_SYNTHETIC_TOKEN}).listen(8791,'127.0.0.1');
}
