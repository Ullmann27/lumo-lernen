import {createHash, randomBytes, randomUUID} from 'node:crypto';

// Private, single-process QA fixture authentication. This file does not
// install a router, expose operator actions, or replace family identity.
const audience = 'adult_synthetic';
const syntheticAccount = /^adultqa_[a-z0-9][a-z0-9_-]{0,62}$/;
const deviceOrRequestId = /^[A-Za-z0-9_-]{1,100}$/;
const invitePattern = /^lumoinvite1\.[A-Za-z0-9_-]{43}$/;
const bearerPattern = /^lumoqa1\.[A-Za-z0-9_-]{43}$/;
const startPath = '/call/session/start';
const speechPath = '/call/session/speech';
const statuses = new Map([
  ['/call/session/connected', 'POST'],
  ['/call/session/fail', 'POST'],
  ['/call/session/heartbeat', 'POST'],
  ['/call/session/turn', 'POST'],
  [speechPath, 'POST'],
  ['/call/session/stop', 'POST'],
  ['/call/session/status', 'GET'],
]);
const hash = secret => createHash('sha256').update(secret, 'ascii').digest('hex');
const isId = value => typeof value === 'string' && deviceOrRequestId.test(value);
const validSecret = (secret, pattern) => typeof secret === 'string' && pattern.test(secret);

/**
 * Only a trusted, already authenticated operator may receive `operator`.
 * Callers may expose redemption with uniform errors/rate limits in a private
 * runtime, not as public account creation. Call verification requires scope
 * on *each* request; a bearer by itself never proves identity to any route.
 */
export function createPrivateAdultQaGrants({
  enabled = false,
  now = Date.now,
  inviteTtlMs = 90_000,
  grantTtlMs = 300_000,
  maxOutstanding = 16,
  onBoundGrantEnded = null,
} = {}) {
  if (typeof now !== 'function' || (onBoundGrantEnded !== null && typeof onBoundGrantEnded !== 'function') ||
      !Number.isInteger(inviteTtlMs) || inviteTtlMs < 1000 || inviteTtlMs > 120_000 ||
      !Number.isInteger(grantTtlMs) || grantTtlMs < 1000 || grantTtlMs > 900_000 ||
      !Number.isInteger(maxOutstanding) || maxOutstanding < 1 || maxOutstanding > 32) {
    throw new TypeError('adult_qa_invalid_configuration');
  }
  const invites = new Map();
  const grants = new Map();
  const issued = new Map(); // operator receipt -> map/key, no credential bytes
  const byAccount = new Map(); // synthetic-account fixture -> operator receipt
  let latest = Number.NEGATIVE_INFINITY;
  let closed = false;

  function clock() {
    const sample = now();
    if (!Number.isSafeInteger(sample) || sample < 0 ||
        sample > Number.MAX_SAFE_INTEGER - grantTtlMs - inviteTtlMs) return null;
    // A backwards wall-clock change cannot resurrect or extend a seen grant.
    latest = Math.max(latest, sample);
    return latest;
  }

  function deleteReceipt(id, notify = true) {
    const receipt = issued.get(id);
    if (!receipt) return false;
    issued.delete(id);
    byAccount.delete(receipt.record.accountId);
    receipt.collection.delete(receipt.key);
    const {accountId, deviceId, sessionId} = receipt.record;
    if (sessionId && notify && onBoundGrantEnded) {
      // Only trusted composition gets this binding; never the token or lesson.
      try { Promise.resolve(onBoundGrantEnded({accountId, deviceId, sessionId})).catch(() => {}); }
      catch { /* grant already invalid or expired */ }
    }
    return true;
  }

  function checkTime() {
    if (enabled !== true || closed) return null;
    const time = clock();
    if (time === null) return null;
    for (const [id, info] of issued) if (info.record.expiresAt <= time) deleteReceipt(id);
    return time;
  }

  function findGrant(bearer) {
    if (!validSecret(bearer, bearerPattern) || checkTime() === null) return null;
    return grants.get(hash(bearer)) ?? null;
  }

  function bindRequest({bearer, deviceId, clientRequestId, sessionId} = {}) {
    const record = findGrant(bearer);
    if (!record || record.deviceId !== deviceId || !isId(clientRequestId) ||
        record.clientRequestId !== clientRequestId || !isId(sessionId)) return false;
    if (record.sessionId && record.sessionId !== sessionId) return false;
    record.sessionId = sessionId;
    return true;
  }

  return Object.freeze({
    operator: Object.freeze({
      issueInvite(args = {}) {
        const time = checkTime();
        if (time === null) throw new Error('adult_qa_disabled');
        const {accountId, deviceId, speechConsentVerified = false} = args;
        if (typeof accountId !== 'string' || !syntheticAccount.test(accountId) ||
            !isId(deviceId) || typeof speechConsentVerified !== 'boolean' ||
            (args.audience !== undefined && args.audience !== audience)) {
          throw new TypeError('adult_qa_invalid_invite');
        }
        if (byAccount.has(accountId)) throw new Error('adult_qa_existing_grant');
        if (issued.size >= maxOutstanding) throw new Error('adult_qa_capacity');
        const id = randomUUID();
        const code = 'lumoinvite1.' + randomBytes(32).toString('base64url');
        const key = hash(code);
        const expiresAt = time + inviteTtlMs;
        const record = {id, accountId, deviceId, speechConsentVerified, expiresAt};
        invites.set(key, record);
        issued.set(id, {record, collection: invites, key});
        byAccount.set(accountId, id);
        return Object.freeze({inviteId: id, code, expiresAt});
      },
      bindStartedSession: bindRequest,
      withStartReservation({bearer, deviceId, clientRequestId}, callback) {
        const record = findGrant(bearer);
        if (!record || record.deviceId !== deviceId || !isId(clientRequestId) ||
            record.clientRequestId !== clientRequestId) return null;
        if (!record.startWork) {
          record.startWork = Promise.resolve().then(callback)
            .finally(() => { record.startWork = null; });
        }
        return record.startWork;
      },
      sweep() { checkTime(); },
      finishSession({bearer, deviceId, sessionId} = {}) {
        const record = findGrant(bearer);
        if (!record || record.deviceId !== deviceId || !isId(sessionId) ||
            record.sessionId !== sessionId) return false;
        return deleteReceipt(record.id, false);
      },
      revoke(id) { return deleteReceipt(id); },
      close() {
        closed = true;
        for (const id of issued.keys()) deleteReceipt(id);
      },
    }),

    redeem({inviteCode, deviceId, audience: requestedAudience} = {}) {
      const time = checkTime();
      if (time === null || !validSecret(inviteCode, invitePattern) || requestedAudience !== audience) return null;
      const inviteKey = hash(inviteCode);
      const invite = invites.get(inviteKey);
      if (!invite || invite.deviceId !== deviceId) return null;

      const bearer = 'lumoqa1.' + randomBytes(32).toString('base64url');
      const key = hash(bearer);
      const expiresAt = time + grantTtlMs;
      const record = {...invite, expiresAt, clientRequestId: null, sessionId: null};
      // Same JS turn: no await between consumption and replacement.
      invites.delete(inviteKey);
      grants.set(key, record);
      issued.set(invite.id, {record, collection: grants, key});
      return Object.freeze({bearer, expiresAt});
    },

    authorizeCall(bearer, request) {
      const record = findGrant(bearer);
      if (!record || !request || request.deviceId !== record.deviceId ||
          (request.audience !== undefined && request.audience !== audience)) return null;
      if (request.path === startPath) {
        if (request.method !== 'POST' || request.audience !== audience ||
            !isId(request.clientRequestId) || request.sessionId != null ||
            (record.clientRequestId !== null && record.clientRequestId !== request.clientRequestId)) return null;
        // First authenticated start attempt reserves the only idempotency key.
        record.clientRequestId = request.clientRequestId;
      } else {
        const method = statuses.get(request.path);
        if (!method || method !== request.method || !isId(request.sessionId) ||
            record.sessionId !== request.sessionId ||
            (request.path === speechPath && !record.speechConsentVerified)) return null;
      }
      return Object.freeze({
        accountId: record.accountId,
        parentVerified: true,
        adultTesterVerified: true,
        callApproved: true,
        speechConsentVerified: record.speechConsentVerified,
      });
    },
  });
}
