import test from 'node:test';
import assert from 'node:assert/strict';
import { createPrivateAdultQaServer } from '../src/privateAdultQaServer.js';
import { createLumoServer } from '../src/server.js';

const a = 'adultqa_parent_fixture';
const dev = 'fold_fixture';
const startModel = {audience: 'adult_synthetic', deviceId: dev, clientRequestId: 'private_call_1'};
const response = () => new Response(JSON.stringify({choices: [{finish_reason: 'stop', message: {content: JSON.stringify({
  speech: [{cue: 0, text: 'Das Verb ist läuft.'}, {cue: 1, text: 'Was macht der Fuchs?'}],
  boardActions: [{type: 'write', id: 'verb', cue: 0, content: {kind: 'text', text: 'läuft'}}],
})}}]}));
const options = {testBalances: {[a]: 120}, providerOptions: {
  apiKey: 'fixture-only-123456789012345', model: 'gpt-6-luna',
}, grantOptions: {inviteTtlMs: 1000, grantTtlMs: 5000}};

async function boot(t, extra = {}) {
  let ms = Date.now();
  const calls = {text: 0, voice: 0};
  const runtime = await createPrivateAdultQaServer({...options, enabled: true,
    grantOptions: {...options.grantOptions, now: () => ms},
    providerOptions: {...options.providerOptions, fetchImpl: async (url, opts) => {
      calls.text++;
      if (extra.text) await extra.text(opts.signal);
      return response();
    }},
    foxVoiceOptions: {apiKey: 'fixture-only-123456789012345', fetchImpl: async (url, opts) => {
      calls.voice++;
      if (extra.voice) await extra.voice(opts.signal);
      const pcm = Buffer.alloc(2400);
      pcm.writeInt16LE(12000, 4);
      return new Response(pcm, {headers: {'content-type': 'audio/pcm;rate=24000;channels=1'}});
    }},
  });
  const result = await listen(runtime.server);
  t.after(() => runtime.close());
  function invite(consent = true) {
    return runtime.operator.issueInvite({accountId: a, deviceId: dev, speechConsentVerified: consent});
  }
  async function redeem(i) {
    return result.post('/call/private-adult/redeem',
      {inviteCode: i.code, deviceId: dev, audience: 'adult_synthetic'});
  }
  async function session(g) {
    const started = await result.post('/call/session/start', startModel, g);
    assert.equal(started.status, 201);
    const {sessionId} = await started.json();
    const ref = {sessionId, deviceId: dev};
    assert.equal((await result.post('/call/session/connected', ref, g)).status, 200);
    return ref;
  }
  return {...result, runtime, invite, redeem, session, calls, tick: n => { ms += n; }};
}

async function listen(server) {
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
  const origin = 'http://127.0.0.1:'+server.address().port;
  return {origin, post: (path, body, bearer) => fetch(origin+path, {method: 'POST',
    headers: {'content-type': 'application/json', ...(bearer ? {authorization: 'Bearer '+bearer} : {})}, body: JSON.stringify(body)})};
}

test('isolation: no redeem on default server; QA has no billing, child, admin or ordinary AI endpoints', async t => {
  await assert.rejects(() => createPrivateAdultQaServer(options), /adult_qa_disabled/);
  const old = createLumoServer({apiKey: '', authorizeCall: async () => ({accountId: a, parentVerified: true}),
    callSessions: {start: async () => ({unsafe: true})}});
  const base = await listen(old);
  t.after(() => new Promise(resolve => old.close(resolve)));
  assert.equal((await base.post('/call/private-adult/redeem', {})).status, 404);
  assert.equal((await base.post('/call/session/start', startModel, 'lumoqa1.'+'a'.repeat(43))).status, 401);
  const q = await boot(t);
  const i = q.invite();
  const g = await q.redeem(i).then(x => x.json()).then(x => x.bearer);
  for (const endpoint of ['/v1/billing', '/chat', '/speech', '/admin/invite', '/call/private-adult/issue']) {
    assert.equal((await q.post(endpoint, {}, g)).status, 404);
  }
  assert.equal((await q.post('/call/session/start', {...startModel, audience: 'child'}, g)).status, 401);
  assert.equal(q.calls.text + q.calls.voice, 0);
});

test('one-use redeem → concurrent idempotent bind → two live turns → pinned WAV → end', async t => {
  const q = await boot(t);
  const i = q.invite();
  const redeemed = await q.redeem(i);
  assert.equal(redeemed.status, 200);
  assert.equal(redeemed.headers.get('cache-control'), 'no-store');
  const g = (await redeemed.json()).bearer;
  assert.equal((await q.redeem(i)).status, 401);
  const responses = await Promise.all([q.post('/call/session/start', startModel, g),
    q.post('/call/session/start', startModel, g)]);
  assert.deepEqual(responses.map(r => r.status), [201,201]);
  const ids = await Promise.all(responses.map(r => r.json().then(x => x.sessionId)));
  assert.equal(ids[0], ids[1]);
  const ref = {sessionId: ids[0], deviceId: dev};
  assert.equal((await q.post('/call/session/start', {...startModel, clientRequestId: 'second'}, g)).status, 401);
  assert.equal((await q.post('/call/session/connected', {...ref, deviceId: 'other'}, g)).status, 401);
  assert.equal((await q.post('/call/session/connected', {...ref, sessionId: 'other'}, g)).status, 401);
  assert.equal((await q.post('/call/session/connected', ref, g)).status, 200);
  for (const [turnId,text] of [['t1','Was ist das Prädikat?'], ['t2','Blau ist das Prädikat.']]) {
    const r = await q.post('/call/session/turn', {...ref, turnId, text}, g);
    assert.equal(r.status, 200);
    assert.equal((await r.json()).boardActions[0].id, 'verb');
  }
  assert.equal(q.calls.text, 2);
  const wav = await q.post('/call/session/speech', {...ref, turnId: 't2', cue: 0}, g);
  assert.equal(wav.status, 200);
  assert.equal(wav.headers.get('content-type'), 'audio/wav');
  assert.equal(wav.headers.get('x-lumo-voice-id'), 'AVYJxaX5Uon5HKPfdVo9');
  assert.equal((await wav.arrayBuffer()).byteLength, 2444);
  assert.equal(q.calls.voice, 1);
  assert.equal((await q.post('/call/session/stop', ref, g)).status, 200);
  assert.equal((await q.post('/call/session/speech', {...ref, turnId: 't2', cue: 0}, g)).status, 401);
});

test('expiry and operator revocation abort active providers and no response crosses the gate', async t => {
  let started;
  const wait = new Promise(resolve => { started = resolve; });
  let aborted = false;
  const q = await boot(t, {voice: signal => new Promise(resolve => {
    signal.addEventListener('abort', () => { aborted = true; resolve(); }, {once: true});
    started();
  })});
  const i = q.invite();
  const g = (await q.redeem(i).then(x => x.json())).bearer;
  const ref = await q.session(g);
  assert.equal((await q.post('/call/session/turn', {...ref, turnId: 't1', text: 'Was ist das Prädikat?'}, g)).status, 200);
  const pending = q.post('/call/session/speech', {...ref, turnId: 't1', cue: 0}, g);
  await wait;
  assert.equal(q.runtime.operator.revoke(i.inviteId), true);
  const out = await pending;
  assert.notEqual(out.status, 200);
  assert.equal(out.headers.has('x-lumo-voice-id'), false);
  assert.equal(aborted, true);
  const i2 = q.invite();
  const g2 = (await q.redeem(i2).then(x => x.json())).bearer;
  q.tick(5000);
  assert.equal((await q.post('/call/session/start', startModel, g2)).status, 401);
});

test('redeem is exact bounded JSON; invalid attempts are generic and leave invite intact', async t => {
  const q = await boot(t);
  const i = q.invite();
  const exact = {inviteCode: i.code, deviceId: dev, audience: 'adult_synthetic'};
  assert.equal((await q.post('/call/private-adult/redeem', {...exact, accountId: a})).status, 401);
  assert.equal((await q.post('/call/private-adult/redeem', {...exact, inviteCode: 'a'.repeat(2500)})).status, 413);
  const unknown = await q.post('/call/private-adult/redeem', {...exact, deviceId: 'other'});
  assert.equal(unknown.status, 401);
  assert.equal((await unknown.json()).error, 'adult_qa_invite_unavailable');
  assert.equal((await q.redeem(i)).status, 200);
});

test('expiry during text turn cancels model; status and payload are never delivered', async t => {
  let began;
  const waiting = new Promise(resolve => { began = resolve; });
  let aborted = false;
  const q = await boot(t, {text: signal => new Promise(resolve => {
    signal.addEventListener('abort', () => { aborted = true; resolve(); }, {once: true});
    began();
  })});
  const g = await q.redeem(q.invite()).then(x => x.json()).then(x => x.bearer);
  const ref = await q.session(g);
  const pending = q.post('/call/session/turn', {...ref, turnId: 't1', text: 'Was ist das Prädikat?'}, g);
  await waiting;
  q.tick(5000);
  const status = await fetch(q.origin+'/call/session/status?sessionId='+ref.sessionId+'&deviceId='+ref.deviceId,
    {headers: {authorization: 'Bearer '+g}});
  assert.equal(status.status, 401);
  const r = await pending;
  assert.notEqual(r.status, 200);
  assert.doesNotMatch(await r.text(), /Prädikat|läuft/);
  assert.equal(aborted, true);
});
