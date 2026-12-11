import test from 'node:test';
import assert from 'node:assert/strict';
import { createVerifiedAdultCallIntegration } from '../src/adultLiveCallProvider.js';
import { createMemoryBalanceLedger } from '../src/callSessions.js';
import { createLumoServer } from '../src/server.js';

const key = 'fixture-key-not-used-live';
const ask = {speech: [{cue: 0, text: 'Das Verb ist läuft.'}, {cue: 1, text: 'Was macht der Fuchs?'}], boardActions: []};
const output = () => new Response(JSON.stringify({choices: [{finish_reason: 'stop', message: {content: JSON.stringify(ask)}}]}));
const base = {deviceId: 'test-device', audience: 'adult_synthetic', clientRequestId: 'r1'};
const error = async (res, code, name) => {
  assert.equal(res.status, code);
  assert.equal((await res.json()).error, name);
  assert.equal(res.headers.has('x-lumo-voice-id'), false);
};

async function boot(t, {withVoice = true, voiceDelay, invalid = false} = {}) {
  const identities = new Map([
    ['adult', {accountId: 'adult1', parentVerified: true, adultTesterVerified: true,
      callApproved: true, speechConsentVerified: true}],
    ['other', {accountId: 'adult2', parentVerified: true, adultTesterVerified: true,
      callApproved: true, speechConsentVerified: true}],
  ]);
  let billable = 0;
  let consentChecks = 0;
  let providerInput;
  let aborted = false;
  const integration = await createVerifiedAdultCallIntegration({
    enabled: true, authorizeAdultTester: async token => { consentChecks++; return identities.get(token); },
    balance: createMemoryBalanceLedger({adult1: 120, adult2: 90}), model: 'gpt-6-luna',
    apiKey: key, fetchImpl: async () => output(),
    ...(withVoice ? {foxVoiceOptions: {apiKey: key, requestLimit: 12, fetchImpl: async (url, opts) => {
      billable++;
      providerInput = JSON.parse(opts.body);
      assert.match(url, /output_format=pcm_24000$/);
      opts.signal.addEventListener('abort', () => { aborted = true; }, {once: true});
      if (voiceDelay) await voiceDelay.requested();
      const pcm = Buffer.alloc(9600);
      pcm.writeInt16LE(12000, 4);
      return new Response(invalid ? Buffer.alloc(1) : pcm,
        {headers: {'content-type': 'audio/pcm;rate=24000;channels=1'}});
    }}} : {}),
  });
  const server = createLumoServer(integration);
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
  t.after(async () => {
    await new Promise((resolve, reject) => server.close(err => err ? reject(err) : resolve()));
    integration.callSessions.close();
  });
  const post = (path, body, token = 'adult') => fetch(
    `http://127.0.0.1:${server.address().port}/call/session/${path}`, {method: 'POST',
      headers: {authorization: 'Bearer '+token, 'content-type': 'application/json'}, body: JSON.stringify(body)});
  const started = await post('start', base);
  assert.equal(started.status, 201);
  const {sessionId} = await started.json();
  const ref = {sessionId, deviceId: base.deviceId};
  assert.equal((await post('connected', ref)).status, 200);
  const next = async (turnId) => {
    assert.equal((await post('turn', {...ref, turnId, text: 'Was ist das Prädikat?'})).status, 200);
    return {...ref, turnId, cue: 0};
  };
  return {get billable() { return billable; }, get consentChecks() { return consentChecks; },
    get providerInput() { return providerInput; }, get aborted() { return aborted; },
    post, next, ref, identities};
}

test('Privater HTTP-Anruf liefert dieselbe WAV-Datei pro bestätigtem Turn und Cue', async t => {
  const a = await boot(t);
  const request = await a.next('t1');
  const [x,y] = await Promise.all([a.post('speech', request), a.post('speech', request)]);
  assert.equal(a.billable, 1);
  assert.deepEqual(a.providerInput, {text: 'Das Verb ist läuft.', model_id: 'eleven_v4', language_code: 'de'});
  for (const r of [x,y]) {
    assert.equal(r.status, 200);
    assert.equal(r.headers.get('content-type'), 'audio/wav');
    assert.equal(r.headers.get('cache-control'), 'no-store');
    assert.equal(r.headers.get('x-lumo-voice-id'), 'AVYJxaX5Uon5HKPfdVo9');
    assert.equal(r.headers.get('x-lumo-voice-model'), 'eleven_v4');
    assert.equal(r.headers.get('x-lumo-voice-locale'), 'de');
    const bytes = Buffer.from(await r.arrayBuffer());
    assert.equal(bytes.length, 9644);
    assert.equal(bytes.toString('ascii', 0, 4), 'RIFF');
  }
  assert.ok(a.consentChecks >= 7);
  const second = await a.post('speech', {...request, cue: 1});
  assert.equal(second.status, 200);
  assert.equal(a.providerInput.text, 'Was macht der Fuchs?');
  assert.equal(a.billable, 2);
});

test('Keine fremde Sitzung, kein fremdes Gerät, kein freier Text und kein alter Turn', async t => {
  const a = await boot(t);
  const old = await a.next('t1');
  const entry = await a.next('t2');
  await error(await a.post('speech', entry, 'unverified'), 401, 'parent_authorization_required');
  await error(await a.post('speech', entry, 'other'), 404, 'session_not_found');
  await error(await a.post('speech', {...entry, deviceId: 'other-device'}), 409, 'session_active_other_device');
  await error(await a.post('speech', {...entry, text: 'Fremder Text'}), 400, 'invalid_request');
  await error(await a.post('speech', old), 404, 'speech_cue_not_available');
  await error(await a.post('speech', {...entry, cue: 3}), 404, 'speech_cue_not_available');
  a.identities.get('adult').speechConsentVerified = false;
  await error(await a.post('speech', entry), 403, 'speech_approval_required');
  assert.equal(a.billable, 0);
});

test('Pause bricht laufende Synthese ab und lässt keine alte Antwort durch', async t => {
  let release, started;
  const requested = new Promise(resolve => { started = resolve; });
  const wait = new Promise(resolve => { release = resolve; });
  const a = await boot(t, {voiceDelay: {requested: () => { started(); return wait; }}});
  const entry = await a.next('t1');
  const inFlight = a.post('speech', entry);
  await requested;
  assert.equal((await a.post('heartbeat', {...a.ref, seq: 1, phase: 'paused'})).status, 200);
  await error(await inFlight, 409, 'session_not_active');
  assert.equal(a.aborted, true);
  release();
  await error(await a.post('speech', entry), 409, 'session_not_active');
  assert.equal(a.billable, 1);
});

test('Frische Autorisierung gilt vor der Auslieferung, nicht nur vor dem Sprachaufruf', async t => {
  let release, started;
  const requested = new Promise(resolve => { started = resolve; });
  const wait = new Promise(resolve => { release = resolve; });
  const a = await boot(t, {voiceDelay: {requested: () => { started(); return wait; }}});
  const inFlight = a.post('speech', await a.next('t1'));
  await requested;
  a.identities.get('adult').speechConsentVerified = false;
  release();
  await error(await inFlight, 403, 'speech_approval_required');
  assert.equal(a.billable, 1);
});

test('Fehler nicht automatisch neu abrechnen; nach Auflegen oder ohne Sprachkonfiguration geschlossen', async t => {
  const configured = await boot(t, {invalid: true});
  const entry = await configured.next('t1');
  await error(await configured.post('speech', entry), 502, 'speech_unavailable');
  await error(await configured.post('speech', entry), 502, 'speech_unavailable');
  assert.equal(configured.billable, 1);
  assert.equal((await configured.post('stop', configured.ref)).status, 200);
  await error(await configured.post('speech', entry), 410, 'session_ended');
  const plain = await boot(t, {withVoice: false});
  await error(await plain.post('speech', await plain.next('t1')), 503, 'speech_not_configured');
});
