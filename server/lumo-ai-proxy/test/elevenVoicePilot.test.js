import test from 'node:test';
import assert from 'node:assert/strict';
import {createAdultTutorPilot} from '../src/adultTutorPilot.js';
import {createWebsiteVoicePilot, websiteVoice} from '../internal/elevenVoicePilot.mjs';
const request = {version: 1, exercise: 'times_table', factor: 4, stage: 'practice', observation: 'missed_row'};
const key = 'x'.repeat(30);
const next = () => createAdultTutorPilot().turn(request);
const good = () => new Response(Uint8Array.from([73, 68, 51, 4, 0]), {headers: {'content-type': 'audio/mpeg'}});
test('starts off and only sends locked German website voice and approved content', async () => {
  let called = 0;
  let init;
  const opts = {apiKey: key, fetchImpl: async (url, i) => { called++; init = i; assert.match(url, new RegExp(websiteVoice.voiceId)); return good(); }};
  const turn = {...await next(), childTranscript: 'do not send'};
  assert.equal((await createWebsiteVoicePilot(opts).speak(request, turn)).speech, 'unavailable');
  assert.equal(called, 0);
  const pilot = createWebsiteVoicePilot({...opts, enabled: true});
  const result = await pilot.speak(request, turn);
  assert.equal(result.speech, 'website_voice_test');
  assert.equal(init.redirect, 'error');
  const body = JSON.parse(init.body);
  assert.deepEqual(Object.keys(body), ['text','model_id','language_code']);
  assert.equal(body.model_id, 'eleven_v4');
  assert.equal(body.language_code, 'de');
  assert.match(body.text, /4 Kugeln/);
  assert.doesNotMatch(body.text, /do not send|12/);
  assert.equal(called, 1);
});
test('rejects private input and incorrect board before contacting provider', async () => {
  const pilot = createWebsiteVoicePilot({enabled: true, apiKey: key,
    fetchImpl: () => assert.fail('unexpected network')});
  const turn = await next();
  await assert.rejects(pilot.speak({...request, name: 'sensitive'}, turn), /synthetische/);
  await assert.rejects(pilot.speak(request, {...turn, board: {...turn.board, cols: 5}}), /Tafel/);
  assert.equal(pilot.remaining, 1);
});
test('budget is reserved before awaiting; no retry or substitute voice', async () => {
  let calls = 0;
  const pilot = createWebsiteVoicePilot({enabled: true, apiKey: key, fetchImpl: async () => {
    calls++; return new Response('private response', {status: 429});
  }});
  const turn = await next();
  const results = await Promise.all([pilot.speak(request, turn), pilot.speak(request, turn)]);
  assert.equal(calls, 1);
  assert.ok(results.every(x => x.speech === 'unavailable' && !('audio' in x)));
  assert.ok(results.every(x => !x.text.includes('private response')));
});
test('aborted, oversized and non-audio results cannot play', async () => {
  const turn = await next();
  const stop = new AbortController(); stop.abort();
  const disabled = createWebsiteVoicePilot();
  await assert.rejects(disabled.speak(request, turn, stop.signal), {name: 'AbortError'});
  for (const response of [
    new Response('oops', {headers: {'content-type': 'audio/mpeg'}}),
    new Response(new Uint8Array(525000), {headers: {'content-type': 'audio/mpeg'}}),
  ]) {
    const pilot = createWebsiteVoicePilot({enabled: true, apiKey: key, fetchImpl: async () => response});
    assert.equal((await pilot.speak(request, turn)).speech, 'unavailable');
  }
});
