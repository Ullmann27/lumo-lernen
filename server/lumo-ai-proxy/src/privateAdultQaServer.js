import {createServer} from 'node:http';
import {createAdultLiveCallProvider} from './adultLiveCallProvider.js';
import {createCallSessionService, createMemoryBalanceLedger} from './callSessions.js';
import {handleCallRoute} from './callRoutes.js';
import {createPrivateAdultQaGrants} from './privateAdultQaGrants.js';

const redeemPath = '/call/private-adult/redeem';
const qaAccount = /^adultqa_[a-z0-9][a-z0-9_-]{0,62}$/;
const redeemKeys = ['inviteCode', 'deviceId', 'audience'];

function json(res, status, payload, close = false) {
  if (res.destroyed || res.writableEnded) return;
  if (close) {
    res.shouldKeepAlive = false;
    const socket = res.socket;
    // Flush the bounded reply without waiting for an abusive request to finish.
    const timeout = setTimeout(() => socket?.destroy(), 1000);
    timeout.unref();
    socket?.once('close', () => clearTimeout(timeout));
    res.once('finish', () => socket?.destroySoon());
  }
  res.writeHead(status, {'Content-Type': 'application/json; charset=utf-8',
    'Cache-Control': 'no-store', 'X-Content-Type-Options': 'nosniff',
    ...(close ? {Connection: 'close'} : {})});
  res.end(JSON.stringify(payload));
}

function readBounded(req, limit) {
  return new Promise((resolve, reject) => {
    const contentType = req.headers['content-type']?.split(';')[0].trim().toLowerCase();
    const encoding = req.headers['content-encoding'];
    if (contentType !== 'application/json' || (encoding && encoding !== 'identity')) {
      reject(new Error('invalid_json'));
      return;
    }
    const chunks = [];
    let size = 0;
    let done = false;
    let timer;
    function cleanup() {
      done = true;
      clearTimeout(timer);
      req.off('data', data);
      req.off('end', end);
      req.off('aborted', abort);
      // The socket may still error before the response flushes.
    }
    function failed(code) {
      if (done) return;
      req.pause();
      cleanup();
      reject(new Error(code));
    }
    function abort() { failed('invalid_json'); }
    function data(chunk) {
      size += chunk.length;
      if (size > limit) { failed('body_too_large'); return; }
      chunks.push(chunk);
    }
    function end() {
      try {
        const value = JSON.parse(new TextDecoder('utf-8', {fatal: true}).decode(Buffer.concat(chunks, size)));
        if (!value || Array.isArray(value) || typeof value !== 'object') { abort(); return; }
        cleanup();
        resolve(value);
      } catch { abort(); }
    }
    if (Number(req.headers['content-length']) > limit) {
      failed('body_too_large');
      return;
    }
    req.on('end', end);
    req.on('aborted', abort);
    req.once('error', abort);
    req.on('data', data);
    timer = setTimeout(abort, 5000);
    timer.unref();
  });
}

/**
 * Explicit isolated listener, never used by server.js. The trusted caller
 * controls TLS/ACL/listen and keeps operator capabilities in its own process.
 * No cloud credentials are loaded from ambient env and no production balance
 * or ordinary LUMO route is accepted in this composition. Connect only to a
 * private TLS origin (or local loopback for transport tests).
 */
export async function createPrivateAdultQaServer({
  enabled = false, testBalances, providerOptions, foxVoiceOptions, grantOptions = {},
} = {}) {
  if (enabled !== true) throw new Error('adult_qa_disabled');
  if (!testBalances || typeof testBalances !== 'object' || Array.isArray(testBalances)) {
    throw new TypeError('adult_qa_test_balance_required');
  }
  const fixtures = new Map(Object.entries(testBalances));
  if (fixtures.size < 1 || fixtures.size > 16 || [...fixtures].some(([accountId, seconds]) =>
      !qaAccount.test(accountId) || !Number.isInteger(seconds) || seconds < 1 || seconds > 900)) {
    throw new TypeError('adult_qa_test_balance_required');
  }

  let callSessions;
  const revocations = new Set();
  const grants = createPrivateAdultQaGrants({...grantOptions, enabled: true,
    onBoundGrantEnded(binding) {
      const job = callSessions.stop({...binding, reason: 'parent_revoked'}).catch(() => {});
      revocations.add(job);
      void job.finally(() => revocations.delete(job));
    },
  });
  const provider = createAdultLiveCallProvider(providerOptions);
  callSessions = await createCallSessionService({
    balance: createMemoryBalanceLedger(Object.fromEntries(fixtures)), provider,
    childCloudEnabled: false, syntheticAdultEnabled: true, foxVoiceOptions,
    maxSessionSeconds: 900,
  });
  const sweep = setInterval(() => grants.operator.sweep(), 1000);
  sweep.unref();
  // Small per-listener window, no client-provided forwarding headers or identity.
  let redeemWindow = 0;
  let redeemAttempts = 0;
  function redeemAllowed() {
    const at = Date.now();
    if (at >= redeemWindow) {
      redeemWindow = at + 60_000;
      redeemAttempts = 0;
    }
    return ++redeemAttempts <= 32;
  }

  const server = createServer({requestTimeout: 10_000, headersTimeout: 5000, maxHeaderSize: 16_384}, async (req, res) => {
    try {
      const url = new URL(req.url || '/', 'https://qa.lumo.local');
      const path = url.pathname;
      if (path === redeemPath) {
        if (req.method !== 'POST') { json(res, 405, {error: 'method_not_allowed'}, true); return; }
        if (!redeemAllowed()) { json(res, 429, {error: 'adult_qa_invite_unavailable'}, true); return; }
        const body = await readBounded(req, 2048);
        const exact = !url.search && req.headers.authorization === undefined &&
          Object.keys(body).length === redeemKeys.length &&
          redeemKeys.every(key => Object.hasOwn(body, key));
        const result = exact ? grants.redeem(body) : null;
        if (!result) { json(res, 401, {error: 'adult_qa_invite_unavailable'}, true); return; }
        json(res, 200, result);
        return;
      }
      if (await handleCallRoute(req, res, path, {
        callSessions, scopedQa: grants, json, readJson: request => readBounded(request, 4096),
      })) return;
      json(res, 404, {error: 'not_found'}, true);
    } catch (error) {
      if (res.destroyed) return;
      const tooLarge = error?.message === 'body_too_large';
      const invalid = error?.message === 'invalid_json';
      json(res, tooLarge ? 413 : invalid ? 400 : 500,
        {error: tooLarge ? 'body_too_large' : invalid ? 'invalid_request' : 'adult_qa_unavailable'}, true);
    }
  });

  let closing;
  return Object.freeze({
    server,
    operator: Object.freeze({
      issueInvite(args) {
        if (!fixtures.has(args?.accountId)) throw new TypeError('adult_qa_unknown_fixture');
        return grants.operator.issueInvite(args);
      },
      revoke: grants.operator.revoke,
    }),
    close() {
      return closing ??= (async () => {
        clearInterval(sweep);
        grants.operator.close();
        if (server.listening) await new Promise(resolve => server.close(resolve));
        await Promise.all(revocations);
        callSessions.close();
      })();
    },
  });
}
