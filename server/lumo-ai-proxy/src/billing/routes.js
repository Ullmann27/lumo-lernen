// HTTP-Routen des Minutenkontos. Nur mit installiertem Eltern-Verifizierer
// (authorizeParent) und vollständiger Konfiguration aktiv; sonst 503.
import { LedgerError } from './ledger.js';

const BEARER_RE = /^Bearer [A-Za-z0-9._~+/-]+=*$/i;

export function createBillingHandler({ purchases = null, ledger = null, authorizeParent = null, jobToken = '', readJson, json }) {
  const configured = Boolean(purchases && ledger && typeof authorizeParent === 'function');

  async function parent(req) {
    const header = req.headers.authorization;
    if (typeof header !== 'string' || header.length > 4096 || !BEARER_RE.test(header)) return null;
    let timeout;
    try {
      const identity = await Promise.race([
        Promise.resolve().then(() => authorizeParent(header.slice(7))),
        new Promise((resolve) => { timeout = setTimeout(() => resolve(null), 5000); timeout.unref(); }),
      ]);
      const accountId = identity?.accountId ?? identity?.principalId;
      if (!identity || identity.parentVerified !== true || typeof accountId !== 'string' ||
          !/^[A-Za-z0-9._:@-]{1,120}$/.test(accountId)) return null;
      return accountId;
    } catch (_) {
      return null;
    } finally {
      clearTimeout(timeout);
    }
  }

  function fail(res, e) {
    if (e instanceof LedgerError) return json(res, e.status, { error: e.code });
    if (e?.message === 'invalid_json') return json(res, 400, { error: 'invalid_request' });
    if (e?.message === 'body_too_large') return json(res, 413, { error: 'body_too_large' });
    console.warn('[lumo-ai-proxy] billing error (' + (e?.code || 'internal') + ')');
    return json(res, 500, { error: 'billing_internal_error' });
  }

  /** Gibt true zurück, wenn der Pfad zum Minutenkonto gehört. */
  return async function handleBilling(req, res, path, query) {
    const routes = ['/v1/billing/account', '/v1/purchases/verify', '/v1/balance', '/v1/balance/history', '/v1/billing/reconcile'];
    if (!routes.includes(path)) return false;
    if (path === '/v1/billing/reconcile') {
      if (req.method !== 'POST') return json(res, 405, { error: 'method_not_allowed' }), true;
      if (!configured || !jobToken) return json(res, 503, { error: 'billing_not_configured' }), true;
      if (req.headers['x-lumo-job-token'] !== jobToken) return json(res, 401, { error: 'job_authorization_required' }), true;
      try { return json(res, 200, await purchases.reconcileVoided()), true; } catch (e) {
        return json(res, 502, { error: 'play_unavailable' }), true;
      }
    }
    if (!configured) return json(res, 503, { error: 'billing_not_configured' }), true;
    const accountId = await parent(req);
    if (!accountId) return json(res, 401, { error: 'parent_authorization_required' }), true;
    try {
      if (req.method === 'GET' && path === '/v1/billing/account') return json(res, 200, purchases.accountInfo(accountId)), true;
      if (req.method === 'GET' && path === '/v1/balance') return json(res, 200, ledger.balance(accountId)), true;
      if (req.method === 'GET' && path === '/v1/balance/history') {
        const limit = Number(query?.get('limit') || 50);
        return json(res, 200, { entries: ledger.history(accountId, Number.isSafeInteger(limit) ? limit : 50), balance: ledger.balance(accountId) }), true;
      }
      if (req.method === 'POST' && path === '/v1/purchases/verify') {
        const body = await readJson(req);
        const out = await purchases.verify(accountId, { productId: body?.productId, purchaseToken: body?.purchaseToken });
        return json(res, 200, out), true;
      }
      return json(res, 405, { error: 'method_not_allowed' }), true;
    } catch (e) {
      return fail(res, e), true;
    }
  };
}
