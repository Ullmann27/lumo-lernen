import assert from 'node:assert/strict';
import test from 'node:test';
import { createOriginalFoxVoice, originalFoxVoice } from '../src/originalFoxVoice.js';

const verified = {parentVerified: true, adultTesterVerified: true, speechConsentVerified: true};
const auth = Object.freeze({});
const safeText = 'Was siehst du auf der Tafel? 2 × 4 ergibt 8.';
const frame = Buffer.alloc(417);
frame.set([0xff, 0xfb, 0x90, 0x00]); // MPEG-1 Layer III, 128kbps, 44.1kHz
const valid = () => new Response(frame, {headers: {'content-type': 'audio/mpeg'}});
function configuration(fetchImpl, overrides = {}) {
  return {
    enabled: true,
    apiKey: 'not-a-real-credential-for-tests',
    authorizePlayback: async (ticket, {turnId, cue}) =>
      ticket === auth && turnId === 'turn_abc' && cue === 0
        ? {...verified, text: safeText} : null,
    requestLimit: 3,
    fetchImpl,
    ...overrides,
  };
}
const speak = (playback, options = {}) => playback.speak({
  authorization: auth, turnId: 'turn_abc', cue: 0, ...options,
});

test('the checked-in German fox profile is fixed; callers cannot select another voice', async () => {
  let observed;
  const adapter = createOriginalFoxVoice(configuration(async (url, init) => {
    observed = {url: new URL(url), init};
    return valid();
  }));
  const r = await speak(adapter, {voiceId: 'other', model: 'other', language: 'en', text: 'should never be used'});
  assert.equal(observed.url.origin, 'https://api.elevenlabs.io');
  assert.equal(observed.url.pathname, '/v1/text-to-speech/AVYJxaX5Uon5HKPfdVo9');
  assert.equal(observed.url.searchParams.get('output_format'), 'mp3_44100_128');
  assert.equal(observed.init.redirect, 'error');
  assert.deepEqual(JSON.parse(observed.init.body), {
    text: 'Was siehst du auf der Tafel? 2 × 4 ergibt 8.',
    model_id: 'eleven_v4', language_code: 'de',
  });
  assert.equal(r.voice, originalFoxVoice);
  assert.equal(r.mimeType, 'audio/mpeg');
  assert.deepEqual(r.audio, frame);
});

test('disabled mode and missing verifier never reach the provider', async () => {
  let calls = 0;
  const fetchImpl = async () => { calls++; return valid(); };
  const off = createOriginalFoxVoice({fetchImpl});
  assert.equal(await speak(off), null);
  assert.throws(() => createOriginalFoxVoice(configuration(fetchImpl, {
    authorizePlayback: null,
  })), TypeError);
  const mismatch = createOriginalFoxVoice(configuration(fetchImpl));
  assert.equal(await speak(mismatch, {authorization: {...verified}}), null);
  assert.equal(await speak(mismatch, {turnId: 'other-session-turn'}), null);
  assert.equal(await speak(mismatch, {cue: 42}), null);
  for (const key of Object.keys(verified)) {
    const policy = createOriginalFoxVoice(configuration(fetchImpl, {
      authorizePlayback: async () => ({...verified, text: safeText, [key]: false}),
    }));
    assert.equal(await speak(policy), null);
  }
  assert.equal(calls, 0);
});

test('rejects empty or oversized content, control tokens, and private contacts before any network call', async () => {
  let calls = 0;
  for (const invalid of ['', 'a'.repeat(241), '[angry] Jetzt!', '<speak>Jetzt!</speak>', '<break time="5s">',
    'Meine Adresse ist Testgasse.', 'Meine E-Mail: test@invalid.at', 'https://example.org',
    'Ruf +43 123 456 789 an.', '\u202eabc', 'Zähle\u0000 langsam', null]) {
    const adapter = createOriginalFoxVoice(configuration(async () => { calls++; return valid(); }, {
      authorizePlayback: async () => ({...verified, text: invalid}),
    }));
    assert.equal(await speak(adapter), null);
  }
  assert.equal(calls, 0);
});

test('rejects wrong MIME, truncated MPEG audio, and ID3 metadata with no actual audio', async () => {
  for (const body of [
    () => new Response(frame, {headers: {'content-type': 'application/json'}}),
    () => new Response(frame.subarray(0, 100), {headers: {'content-type': 'audio/mpeg'}}),
    () => new Response(Buffer.from('ID3\x04\x00\x00\x00\x00\x00\x00'), {headers: {'content-type': 'audio/mpeg'}}),
    () => new Response(frame, {status: 429, headers: {'content-type': 'audio/mpeg'}}),
    () => new Response(frame, {headers: {'content-type': 'audio/mpeg', 'content-length': '600000'}}),
    () => new Response(Buffer.alloc(525000), {headers: {'content-type': 'audio/mpeg'}}),
  ]) {
    const adapter = createOriginalFoxVoice(configuration(async () => body()));
    assert.equal(await speak(adapter), null);
  }
});

test('reserves the single authorized attempt before awaiting and never retries a provider failure', async () => {
  let calls = 0;
  const adapter = createOriginalFoxVoice(configuration(async () => {
    calls++;
    throw new Error('redacted private provider error');
  }, {requestLimit: 1}));
  assert.deepEqual(await Promise.all([speak(adapter), speak(adapter), speak(adapter)]), [null, null, null]);
  assert.equal(calls, 1);
});

test('cancel aborts the upstream signal and never returns previously streamed audio', async () => {
  const turn = new AbortController();
  let upstream;
  let entered;
  const requestStarted = new Promise((resolve) => { entered = resolve; });
  let responseCancelled = false;
  const adapter = createOriginalFoxVoice(configuration(async (_url, init) => {
    upstream = init.signal;
    return new Response(new ReadableStream({
      pull(controller) {
        controller.enqueue(frame);
        entered();
        return new Promise(() => {});
      },
      cancel() { responseCancelled = true; },
    }), {headers: {'content-type': 'audio/mpeg'}});
  }));
  const pending = speak(adapter, {signal: turn.signal});
  await requestStarted;
  turn.abort();
  await assert.rejects(pending, {name: 'AbortError'});
  assert.equal(upstream.aborted, true);
  await new Promise((resolve) => setImmediate(resolve));
  assert.equal(responseCancelled, true);
});

test('limits authorization and transport time without exposing errors or starting a late request', async () => {
  let calls = 0;
  const never = () => new Promise(() => {});
  const badAuth = createOriginalFoxVoice(configuration(() => { calls++; return never(); }, {
    authorizePlayback: never, timeoutMs: 20,
  }));
  assert.equal(await speak(badAuth), null);
  assert.equal(calls, 0);
  let upstream;
  const stalled = createOriginalFoxVoice(configuration((_url, init) => {
    calls++;
    upstream = init.signal;
    return never();
  }, {timeoutMs: 20}));
  assert.equal(await speak(stalled), null);
  assert.equal(calls, 1);
  assert.equal(upstream.aborted, true);
});

test('WAV mode is a server-side choice and wraps exact signed little-endian 24kHz mono PCM', async () => {
  const pcm = Buffer.alloc(2400); // 50 ms
  pcm.writeInt16LE(-8192, 4);
  pcm.writeInt16LE(12000, 6);
  let init;
  const adapter = createOriginalFoxVoice(configuration(async (rawUrl, opts) => {
    init = opts;
    const url = new URL(rawUrl);
    assert.equal(url.pathname, '/v1/text-to-speech/AVYJxaX5Uon5HKPfdVo9');
    assert.equal(url.searchParams.get('output_format'), 'pcm_24000');
    return new Response(pcm, {headers: {
      'content-type': 'audio/pcm; rate=24000; channels=1', 'content-length': String(pcm.length),
    }});
  }, {output: 'wav'}));
  const result = await speak(adapter, {output: 'mp3', voiceId: 'other'});
  assert.equal(JSON.parse(init.body).model_id, 'eleven_v4');
  assert.equal(result.mimeType, 'audio/wav');
  assert.equal(result.voice, originalFoxVoice);
  assert.equal(result.audio.toString('ascii', 0, 4), 'RIFF');
  assert.equal(result.audio.readUInt32LE(4), result.audio.length - 8);
  assert.equal(result.audio.toString('ascii', 8, 16), 'WAVEfmt ');
  assert.equal(result.audio.readUInt32LE(16), 16);
  assert.equal(result.audio.readUInt16LE(20), 1); // linear PCM
  assert.equal(result.audio.readUInt16LE(22), 1); // mono
  assert.equal(result.audio.readUInt32LE(24), 24000);
  assert.equal(result.audio.readUInt32LE(28), 48000);
  assert.equal(result.audio.readUInt16LE(32), 2);
  assert.equal(result.audio.readUInt16LE(34), 16);
  assert.equal(result.audio.toString('ascii', 36, 40), 'data');
  assert.equal(result.audio.readUInt32LE(40), pcm.length);
  assert.deepEqual(result.audio.subarray(44), pcm);
});

test('only approved raw PCM MIME and complete plausible bytes can be wrapped; never fall back to MP3', async () => {
  const pcm = Buffer.alloc(2400, 4);
  const wrapped = async (buf, headers) => {
    let calls = 0;
    const adapter = createOriginalFoxVoice(configuration(async () => {
      calls++;
      return new Response(buf, {headers});
    }, {output: 'wav'}));
    const r = await speak(adapter);
    assert.equal(calls, 1);
    return r;
  };
  assert.equal((await wrapped(pcm, {'content-type': 'application/octet-stream'})).mimeType, 'audio/wav');
  for (const [body, headers] of [
    [Buffer.alloc(2400), {'content-type': 'audio/pcm'}], // silence only
    [Buffer.alloc(2401, 4), {'content-type': 'audio/pcm'}], // truncated sample
    [frame, {'content-type': 'audio/mpeg'}],
    [pcm, {'content-type': 'audio/pcm;rate=16000'}],
    [pcm, {'content-type': 'audio/pcm;channels=2'}],
    [pcm, {'content-type': 'audio/L16'}], // network byte order, not S16LE
    [pcm, {'content-type': 'audio/pcm', 'content-length': '2450'}],
    [pcm, {'content-type': 'audio/pcm', 'content-encoding': 'gzip'}],
    [pcm, {'content-type': 'audio/pcm', 'content-length': '960002'}],
    [Buffer.alloc(960002, 4), {'content-type': 'application/octet-stream'}],
    [Buffer.from('RIFF' + 'x'.repeat(2400)), {'content-type': 'application/octet-stream'}],
    [Buffer.from('{"error":"' + 'x'.repeat(2400) + '"}'), {'content-type': 'application/octet-stream'}],
  ]) assert.equal(await wrapped(body, headers), null);
  assert.throws(() => createOriginalFoxVoice(configuration(async () => valid(), {output: 'default'})), RangeError);
});
