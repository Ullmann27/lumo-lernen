// HTTP-Routen für LUMO-anrufen-Sitzungen (Bot 2). Ohne installierten
// Eltern-Verifier und Sitzungsdienst antworten alle Routen mit 503.
import { CallSessionError } from './callSessions.js';
import { originalFoxVoice, originalFoxWavMaxBytes } from './originalFoxVoice.js';

const BEARER = /^Bearer [A-Za-z0-9._~+/-]+=*$/i;
const isQaSecret = bearer => /^(?:lumoqa1|lumoinvite1)\./i.test(bearer);
const isQaBearer = bearer => /^lumoqa1\.[A-Za-z0-9_-]{43}$/.test(bearer);
function bearerFor(req) {
  const header = req.headers.authorization;
  return typeof header === 'string' && header.length <= 4096 && BEARER.test(header) ? header.slice(7) : '';
}

async function identityFor(req, authorizeCall) {
  const bearer = bearerFor(req);
  if (!bearer || isQaSecret(bearer)) return null;
  let timeout;
  try {
    const identity = await Promise.race([
      Promise.resolve().then(() => authorizeCall(bearer)),
      new Promise((resolve) => { timeout = setTimeout(() => resolve(null), 5000); timeout.unref?.(); }),
    ]);
    // accountId = Eltern-/Familienkonto; Bot 1 nutzt die principalId als accountId.
    const accountId = identity?.accountId ?? identity?.principalId;
    if (!identity || identity.parentVerified !== true || typeof accountId !== 'string' ||
        !/^[A-Za-z0-9._:@-]{1,120}$/.test(accountId)) return null;
    return { ...identity, accountId };
  } catch (_) {
    return null; // nie Verifier-Fehler, Tokens oder Kinderdaten ausgeben
  } finally {
    clearTimeout(timeout);
  }
}

export const CALL_PATHS = new Set(['/call/session/start', '/call/session/connected', '/call/session/fail',
  '/call/session/heartbeat', '/call/session/turn', '/call/session/stop', '/call/session/status',
  '/call/session/speech']);

const canSpeak = identity => identity?.parentVerified === true && identity.adultTesterVerified === true &&
  identity.callApproved === true && identity.speechConsentVerified === true;

export async function handleCallRoute(req, res, path, { callSessions, authorizeCall, json, readJson, scopedQa = null }) {
  if (!CALL_PATHS.has(path)) return false;
  const isStatus = path === '/call/session/status';
  if ((isStatus && req.method !== 'GET') || (!isStatus && req.method !== 'POST')) {
    json(res, 405, { error: 'method_not_allowed' });
    return true;
  }
  if (!callSessions || (!scopedQa && typeof authorizeCall !== 'function')) {
    json(res, 503, { error: 'call_authorization_not_configured',
      message: 'Der Anruf-Server ist noch nicht eingerichtet. Die Offline-Tafel bleibt verfügbar.' }, true);
    return true;
  }
  const bearer = bearerFor(req);
  const deny = () => json(res, 401, { error: 'parent_authorization_required',
    message: 'Der private Zugang ist nicht verfügbar.' }, true);
  let body;
  let identity;
  if (scopedQa) {
    // No unsigned or ordinary token reaches private entry even for body parsing.
    if (!isQaBearer(bearer)) { deny(); return true; }
  } else {
    identity = await identityFor(req, authorizeCall);
    if (!identity) {
      json(res, 401, { error: 'parent_authorization_required', message: 'Bitte als Elternteil anmelden.' }, true);
      return true;
    }
  }
  try {
    const readBody = async () => {
      if (!isStatus) return readJson(req);
      const url = new URL(req.url || '/', 'https://lumo.local');
      return { sessionId: url.searchParams.get('sessionId'), deviceId: url.searchParams.get('deviceId') };
    };
    if (scopedQa) body = await readBody();
    const scope = scopedQa ? Object.freeze({method: req.method, path, deviceId: body.deviceId,
      sessionId: body.sessionId, audience: body.audience, clientRequestId: body.clientRequestId}) : null;
    const freshIdentity = () => scopedQa ? scopedQa.authorizeCall(bearer, scope) : identityFor(req, authorizeCall);
    if (scopedQa) {
      identity = freshIdentity();
      if (!identity) { deny(); return true; }
    }
    if (path === '/call/session/speech' && callSessions.speechEnabled !== true) {
      json(res, 503, {error: 'speech_not_configured', message: 'Sprachausgabe nicht verfügbar.'}, true);
      return true;
    }
    if (path === '/call/session/speech' && !canSpeak(identity)) {
      json(res, 403, {error: 'speech_approval_required', message: 'Sprachausgabe nicht freigegeben.'}, true);
      return true;
    }
    if (!scopedQa) body = await readBody();
    const base = { accountId: identity.accountId, sessionId: body.sessionId, deviceId: body.deviceId };
    const closeIfRevoked = async binding => {
      try { await callSessions.stop({ ...binding, reason: 'parent_revoked' }); }
      catch { /* original grant remains unavailable */ }
    };
    let result;
    switch (path) {
      case '/call/session/start':
        // Elternfreigabe kommt frisch vom Identitätsdienst, nie aus dem Client.
        if (identity.callApproved !== true) {
          json(res, 403, { error: 'parent_approval_required', message: 'Deine Eltern müssen LUMO anrufen erst freigeben.' });
          return true;
        }
        const start = () => callSessions.start({ ...base, clientRequestId: body.clientRequestId,
          audience: body.audience, maxSeconds: body.maxSeconds, ...(scopedQa ? {exactStartRequest: true} : {}) });
        if (scopedQa) {
          const binding = {bearer, deviceId: base.deviceId, clientRequestId: body.clientRequestId};
          result = await scopedQa.operator.withStartReservation(binding, start);
          if (!result) { deny(); return true; }
          if (result.state === 'ended' ||
              !scopedQa.operator.bindStartedSession({...binding, sessionId: result.sessionId})) {
            await closeIfRevoked({...base, sessionId: result.sessionId});
            deny();
            return true;
          }
        } else {
          result = await start();
        }
        json(res, 201, result);
        return true;
      case '/call/session/connected': result = await callSessions.connected(base); break;
      case '/call/session/fail': result = await callSessions.fail(base); break;
      case '/call/session/heartbeat':
        if (identity.callApproved !== true) {
          result = await callSessions.stop({ ...base, reason: 'parent_revoked' });
          break;
        }
        result = await callSessions.heartbeat({ ...base, seq: body.seq, phase: body.phase });
        break;
      case '/call/session/turn':
        if (identity.callApproved !== true) {
          await callSessions.stop({ ...base, reason: 'parent_revoked' });
          json(res, 403, { error: 'parent_approval_required', message: 'Die Eltern haben LUMO anrufen beendet.' });
          return true;
        }
        result = await callSessions.turn({ ...base, turnId: body.turnId, text: body.text, context: body.context });
        break;
      case '/call/session/speech': {
        const keys = ['sessionId', 'deviceId', 'turnId', 'cue'];
        if (!body || typeof body !== 'object' || Object.keys(body).length !== keys.length ||
            !keys.every(key => Object.hasOwn(body, key))) {
          json(res, 400, {error: 'invalid_request', message: 'Ungültiger Sprachabschnitt.'});
          return true;
        }
        const controller = new AbortController();
        const disconnected = () => controller.abort();
        res.once('close', disconnected);
        try {
          const speech = await callSessions.speech({...base, turnId: body.turnId,
            cue: body.cue, identity, signal: controller.signal});
          // Consent must still be fresh even if the request was deduplicated.
          const confirmed = await freshIdentity();
          if (!canSpeak(confirmed) || confirmed.accountId !== identity.accountId) {
            callSessions.revokeSpeech(base);
            json(res, 403, {error: 'speech_approval_required', message: 'Sprachausgabe nicht freigegeben.'}, true);
            return true;
          }
          await speech.assertCurrent();
          if (res.destroyed || controller.signal.aborted) return true;
          if (speech.mimeType !== 'audio/wav' || speech.voice?.voiceId !== originalFoxVoice.voiceId ||
              speech.voice?.model !== originalFoxVoice.model || speech.voice?.language !== originalFoxVoice.language ||
              !Buffer.isBuffer(speech.audio) || speech.audio.length <= 44 || speech.audio.length > originalFoxWavMaxBytes) {
            json(res, 502, {error: 'speech_unavailable', message: 'LUMOs Stimme ist gerade nicht verfügbar.'});
            return true;
          }
          res.writeHead(200, {
            'Content-Type': 'audio/wav', 'Cache-Control': 'no-store', 'Content-Length': speech.audio.length,
            'X-Content-Type-Options': 'nosniff', 'X-LUMO-Voice-Id': speech.voice.voiceId,
            'X-LUMO-Voice-Model': speech.voice.model, 'X-LUMO-Voice-Locale': speech.voice.language,
          });
          res.end(speech.audio);
          return true;
        } finally {
          res.removeListener('close', disconnected);
        }
      }
      case '/call/session/stop': result = await callSessions.stop({ ...base, reason: body.reason }); break;
      default: result = await callSessions.status(base);
    }
    if (scopedQa) {
      if (!freshIdentity()) {
        await closeIfRevoked(base);
        deny();
        return true;
      }
      if (result?.state === 'ended' || result?.status?.state === 'ended') {
        scopedQa.operator.finishSession({bearer, deviceId: base.deviceId, sessionId: base.sessionId});
      }
    }
    json(res, 200, result);
  } catch (error) {
    if (res.destroyed) return true;
    if (error instanceof CallSessionError) {
      json(res, error.status, { error: error.code, message: error.publicMessage });
    } else if (['invalid_json', 'body_too_large'].includes(error?.message)) {
      json(res, error.message === 'body_too_large' ? 413 : 400, { error: error.message }, Boolean(scopedQa));
    } else {
      console.warn('[lumo-ai-proxy] call session error');
      json(res, 500, { error: 'call_session_error', message: 'Das Gespräch konnte gerade nicht verarbeitet werden.' });
    }
  }
  return true;
}
