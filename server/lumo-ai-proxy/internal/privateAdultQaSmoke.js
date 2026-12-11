import {randomUUID} from 'node:crypto';
import {pathToFileURL} from 'node:url';
import {createPrivateAdultQaServer} from '../src/privateAdultQaServer.js';
import {originalFoxVoice, originalFoxWavMaxBytes} from '../src/originalFoxVoice.js';

// It starts a short-lived loopback listener only. No account enrollment,
// production origin, child details, persistence, real charge or retries.
async function connect(server) {
  await new Promise((resolve, reject) => {
    server.once('error', reject);
    server.listen(0, '127.0.0.1', resolve);
  });
  const origin = 'http://127.0.0.1:' + server.address().port;
  return (path, body, bearer) => fetch(origin + path, {
    method: 'POST',
    redirect: 'error',
    headers: {
      'content-type': 'application/json',
      ...(bearer ? {authorization: 'Bearer ' + bearer} : {}),
    },
    body: JSON.stringify(body),
    signal: AbortSignal.timeout(26_000),
  });
}

function isOriginalWav(response, bytes) {
  return response.status === 200 &&
    response.headers.get('content-type') === 'audio/wav' &&
    response.headers.get('x-lumo-voice-id') === originalFoxVoice.voiceId &&
    response.headers.get('x-lumo-voice-model') === originalFoxVoice.model &&
    response.headers.get('x-lumo-voice-locale') === originalFoxVoice.language &&
    bytes.length > 44 && bytes.length <= originalFoxWavMaxBytes &&
    bytes.toString('ascii', 0, 4) === 'RIFF' &&
    bytes.toString('ascii', 8, 12) === 'WAVE' &&
    bytes.readUInt16LE(20) === 1 && bytes.readUInt16LE(22) === 1 &&
    bytes.readUInt32LE(24) === 24_000 && bytes.readUInt16LE(34) === 16;
}

export async function runPrivateAdultQaSmoke(env, {
  makeServer = createPrivateAdultQaServer, connect: connectPrivate = connect,
} = {}) {
  if (env.LUMO_APPROVED_PRIVATE_SMOKE !== '1') throw new Error('qa_not_authorized');
  const {OPENAI_API_KEY: modelKey, ELEVENLABS_API_KEY: voiceKey,
    LUMO_APPROVED_QA_MODEL: model} = env;
  if (!modelKey || !voiceKey || !model) throw new Error('qa_credentials_missing');
  const accountId = 'adultqa_call_smoke';
  const deviceId = 'adultqa_' + randomUUID();
  const audience = 'adult_synthetic';
  const runtime = await makeServer({
    enabled: true,
    testBalances: {[accountId]: 120},
    providerOptions: {apiKey: modelKey, model, requestBudget: 2},
    foxVoiceOptions: {apiKey: voiceKey, requestLimit: 2},
  });
  let invite;
  let active;
  let access;
  let post;
  let seq = 0;
  try {
    post = await connectPrivate(runtime.server);
    invite = runtime.operator.issueInvite({accountId, deviceId, speechConsentVerified: true});
    async function checked(path, body, wanted = 200) {
      const result = await post(path, body, access);
      if (result.status !== wanted) throw new Error('qa_stage_failed');
      return result.json();
    }
    const granted = await checked('/call/private-adult/redeem',
      {inviteCode: invite.code, deviceId, audience});
    access = granted.bearer;
    const started = await checked('/call/session/start', {
      deviceId, audience, clientRequestId: 'private_smoke_once', maxSeconds: 100,
    }, 201);
    active = {sessionId: started.sessionId, deviceId};
    await checked('/call/session/connected', active);
    let spoken = 0;
    for (const [i, text] of [
      [1, 'Was sind Adjektiv und Prädikat in dem Beispielsatz „Der blaue Fuchs malt“? Bitte zeig das und frag mich anschließend.'],
      [2, 'Blau ist das Prädikat.'],
    ]) {
      const turnId = 't' + i;
      await checked('/call/session/heartbeat', {...active, seq: ++seq, phase: 'thinking'});
      const turn = await checked('/call/session/turn', {...active, turnId, text});
      const speech = turn.speech ?? [];
      const summary = speech.map(line => line.text).join(' ');
      const hasQuestion = speech.some(line => line.text.trimEnd().endsWith('?'));
      if (!speech.length || (i === 1 && (!hasQuestion ||
          !turn.boardActions?.some(action => action.type === 'pointAt'))) ||
          (i === 2 && !(/blau/i.test(summary) &&
          /malt.{0,60}prädikat|prädikat.{0,60}malt/i.test(summary)))) {
        throw new Error('qa_dialogue_did_not_meet_contract');
      }
      await checked('/call/session/heartbeat', {...active, seq: ++seq, phase: 'speaking'});
      const response = await post('/call/session/speech', {
        ...active, turnId, cue: speech[0].cue,
      }, access);
      const bytes = response.status === 200
        ? Buffer.from(await response.arrayBuffer()) : Buffer.alloc(0);
      if (!isOriginalWav(response, bytes)) throw new Error('qa_no_original_wav');
      spoken++;
    }
    await checked('/call/session/stop', active);
    active = null;
    return {turns: 2, audioCues: spoken, correction: true};
  } finally {
    if (active && post && access) {
      await post('/call/session/stop', active, access).catch(() => {});
    }
    if (invite) runtime.operator.revoke(invite.inviteId);
    await runtime.close();
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  try {
    console.log(JSON.stringify(await runPrivateAdultQaSmoke(process.env)));
  } catch (error) {
    // Whitelist own diagnostic categories; never print upstream body or key.
    const expected = new Set(['qa_not_authorized', 'qa_credentials_missing',
      'qa_stage_failed', 'qa_dialogue_did_not_meet_contract', 'qa_no_original_wav']);
    console.error(expected.has(error?.message) ? error.message : 'qa_unavailable');
    process.exitCode = 1;
  }
}
