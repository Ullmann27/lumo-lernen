import test from 'node:test';
import assert from 'node:assert/strict';
import { runPrivateAdultQaSmoke } from '../internal/privateAdultQaSmoke.js';

test('live QA refuses to boot without explicit opt-in and both existing keys', async () => {
  let opened = 0;
  const makeServer = async () => { opened++; throw new Error('must not start'); };
  await assert.rejects(runPrivateAdultQaSmoke({}, {makeServer}), /qa_not_authorized/);
  await assert.rejects(runPrivateAdultQaSmoke({
    LUMO_APPROVED_PRIVATE_SMOKE: '1', OPENAI_API_KEY: 'synthetic-key-will-not-be-used',
    LUMO_APPROVED_QA_MODEL: 'gpt-test',
  }, {makeServer}), /qa_credentials_missing/);
  assert.equal(opened, 0);
});

test('acceptance uses two fixed turns, original WAV, and no retry on failed proof', async () => {
  const calls = [];
  let stopCalled = false;
  const pcm = Buffer.alloc(60);
  pcm.write('RIFF', 0); pcm.write('WAVE', 8);
  pcm.writeUInt16LE(1, 20); pcm.writeUInt16LE(1, 22);
  pcm.writeUInt32LE(24000, 24); pcm.writeUInt16LE(16, 34);
  const post = async (path, body) => {
    calls.push({path, body});
    if (path.endsWith('/redeem')) return Response.json({bearer: 'fixture'});
    if (path.endsWith('/start')) return Response.json({sessionId: 'session'}, {status: 201});
    if (path.endsWith('/turn')) return Response.json({
      speech: [{cue: 0, text: body.turnId === 't1'
        ? '„malt“ ist das Prädikat. Was beschreibt den Fuchs?'
        : '„blau“ beschreibt etwas. „malt“ ist das Prädikat.'}],
      boardActions: [{type: 'pointAt', target: 'satz', part: 3}],
    });
    if (path.endsWith('/speech')) return new Response(pcm, {headers: {
      'content-type': 'audio/wav', 'x-lumo-voice-id': 'AVYJxaX5Uon5HKPfdVo9',
      'x-lumo-voice-model': 'eleven_v4', 'x-lumo-voice-locale': 'de',
    }});
    return Response.json({});
  };
  const makeServer = async options => {
    assert.equal(options.providerOptions.requestBudget, 2);
    assert.equal(options.foxVoiceOptions.requestLimit, 2);
    return {
      operator: {issueInvite: () => ({code: 'fixture-invite', inviteId: 'id'}), revoke() {}},
      close: async () => {stopCalled = true;},
    };
  };
  const env = {
    LUMO_APPROVED_PRIVATE_SMOKE: '1', LUMO_APPROVED_QA_MODEL: 'gpt-test',
    OPENAI_API_KEY: 'synthetic-key-will-not-be-used',
    ELEVENLABS_API_KEY: 'synthetic-key-will-not-be-used',
  };
  const smoke = await runPrivateAdultQaSmoke(env, {makeServer, connect: async () => post});
  assert.equal(stopCalled, true);
  assert.deepEqual(smoke, {turns: 2, audioCues: 2, correction: true});
  assert.equal(calls.find(x => x.body.turnId === 't2').body.text, 'Blau ist das Prädikat.');
  const failed = async (path, body, bearer) => path.endsWith('/speech')
    ? new Response('unavailable', {status: 503})
    : post(path, body, bearer);
  await assert.rejects(runPrivateAdultQaSmoke(env, {makeServer, connect: async () => failed}),
    /qa_no_original_wav/);
});

test('real local HTTP router carries the fixed dialogue to both mocked providers', async () => {
  const {createPrivateAdultQaServer} = await import('../src/privateAdultQaServer.js');
  let words = 0;
  let clips = 0;
  const makeServer = options => createPrivateAdultQaServer({...options,
    providerOptions: {...options.providerOptions, fetchImpl: async (url, opts) => {
      const request = JSON.parse(opts.body);
      const messages = request.messages;
      words++;
      assert.equal(request.store, false);
      if (words === 2) {
        assert.match(messages.at(-3).content, /Der blaue Fuchs malt/);
        assert.equal(messages.at(-1).content, 'Blau ist das Prädikat.');
      }
      return Response.json({choices: [{finish_reason: 'stop', message: {content: JSON.stringify({
        speech: [{cue: 0, text: words === 1
          ? 'Das Wort malt ist das Prädikat. Was beschreibt den Fuchs?'
          : 'Blau beschreibt den Fuchs. Malt ist das Prädikat.'}],
        boardActions: [
          {type: 'write', id: 'satz', cue: 0, content: {
            kind: 'words', parts: ['Der', 'blaue', 'Fuchs', 'malt'],
            tags: ['artikel', 'adjektiv', 'subjekt', 'praedikat'],
          }},
          {type: 'pointAt', target: 'satz', part: 3, cue: 0},
        ],
      })}}]});
    }},
    foxVoiceOptions: {...options.foxVoiceOptions, fetchImpl: async url => {
      assert.match(url, /AVYJxaX5Uon5HKPfdVo9/);
      clips++;
      const pcm = Buffer.alloc(2400);
      pcm.writeInt16LE(12000, 4);
      return new Response(pcm, {headers: {'content-type': 'audio/pcm;rate=24000;channels=1'}});
    }},
  });
  const result = await runPrivateAdultQaSmoke({
    LUMO_APPROVED_PRIVATE_SMOKE: '1', LUMO_APPROVED_QA_MODEL: 'gpt-test',
    OPENAI_API_KEY: 'synthetic-key-will-not-be-used',
    ELEVENLABS_API_KEY: 'synthetic-key-will-not-be-used',
  }, {makeServer});
  assert.deepEqual(result, {turns: 2, audioCues: 2, correction: true});
  assert.equal(words, 2);
  assert.equal(clips, 2);
});
