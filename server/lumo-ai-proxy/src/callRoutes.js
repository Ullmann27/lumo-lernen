// HTTP-Routen für LUMO-anrufen-Sitzungen (Bot 2). Ohne installierten
// Eltern-Verifier und Sitzungsdienst antworten alle Routen mit 503.
import { CallSessionError } from './callSessions.js';

const BEARER = /^Bearer [A-Za-z0-9._~+/-]+=*$/i;

async function identityFor(req, authorizeCall) {
  const header = req.headers.authorization;
  if (typeof header !== 'string' || header.length > 4096 || !BEARER.test(header)) return null;
  let timeout;
  try {
    const identity = await Promise.race([
      Promise.resolve().then(() => authorizeCall(header.slice(7))),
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
  '/call/session/heartbeat', '/call/session/turn', '/call/session/stop', '/call/session/status']);

export async function handleCallRoute(req, res, path, { callSessions, authorizeCall, json, readJson }) {
  if (!CALL_PATHS.has(path)) return false;
  const isStatus = path === '/call/session/status';
  if ((isStatus && req.method !== 'GET') || (!isStatus && req.method !== 'POST')) {
    json(res, 405, { error: 'method_not_allowed' });
    return true;
  }
  if (!callSessions || typeof authorizeCall !== 'function') {
    json(res, 503, { error: 'call_authorization_not_configured',
      message: 'Der Anruf-Server ist noch nicht eingerichtet. Die Offline-Tafel bleibt verfügbar.' }, true);
    return true;
  }
  const identity = await identityFor(req, authorizeCall);
  if (!identity) {
    json(res, 401, { error: 'parent_authorization_required', message: 'Bitte als Elternteil anmelden.' }, true);
    return true;
  }
  try {
    let body;
    if (isStatus) {
      const url = new URL(req.url || '/', 'https://lumo.local');
      body = { sessionId: url.searchParams.get('sessionId'), deviceId: url.searchParams.get('deviceId') };
    } else {
      body = await readJson(req);
    }
    const base = { accountId: identity.accountId, sessionId: body.sessionId, deviceId: body.deviceId };
    let result;
    switch (path) {
      case '/call/session/start':
        // Elternfreigabe kommt frisch vom Identitätsdienst, nie aus dem Client.
        if (identity.callApproved !== true) {
          json(res, 403, { error: 'parent_approval_required', message: 'Deine Eltern müssen LUMO anrufen erst freigeben.' });
          return true;
        }
        result = await callSessions.start({ ...base, clientRequestId: body.clientRequestId,
          audience: body.audience, maxSeconds: body.maxSeconds });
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
      case '/call/session/stop': result = await callSessions.stop({ ...base, reason: body.reason }); break;
      default: result = await callSessions.status(base);
    }
    json(res, 200, result);
  } catch (error) {
    if (error instanceof CallSessionError) {
      json(res, error.status, { error: error.code, message: error.publicMessage });
    } else if (['invalid_json', 'body_too_large'].includes(error?.message)) {
      json(res, error.message === 'body_too_large' ? 413 : 400, { error: error.message });
    } else {
      console.warn('[lumo-ai-proxy] call session error');
      json(res, 500, { error: 'call_session_error', message: 'Das Gespräch konnte gerade nicht verarbeitet werden.' });
    }
  }
  return true;
}
