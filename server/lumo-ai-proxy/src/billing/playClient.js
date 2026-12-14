// Offizielle Google Play Developer API (androidpublisher v3), ohne SDK.
// Zugangsdaten NUR aus Umgebungsvariablen: LUMO_PLAY_SERVICE_ACCOUNT_JSON
// (Inhalt der Service-Account-JSON). Nichts davon wird geloggt.
// Referenzen:
//  purchases.products.get/consume/acknowledge
//  https://developers.google.com/android-publisher/api-ref/rest/v3/purchases.products
//  purchases.voidedpurchases.list
//  https://developers.google.com/android-publisher/api-ref/rest/v3/purchases.voidedpurchases/list
import { createSign } from 'node:crypto';

const API = 'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/';
const SCOPE = 'https://www.googleapis.com/auth/androidpublisher';

export class PlayError extends Error {
  constructor(code, httpStatus = 0) { super(code); this.code = code; this.httpStatus = httpStatus; }
}

function b64url(input) {
  return Buffer.from(input).toString('base64').replace(/=+$/, '').replace(/\+/g, '-').replace(/\//g, '_');
}

export class GooglePlayClient {
  #sa; #fetch; #token = null; #tokenExp = 0; #now;
  constructor({ serviceAccountJson, fetchImpl = fetch, now = () => Date.now() }) {
    let sa;
    try { sa = JSON.parse(serviceAccountJson); } catch (_) { throw new PlayError('service_account_invalid'); }
    if (!sa?.client_email || !sa?.private_key) throw new PlayError('service_account_invalid');
    this.#sa = { email: sa.client_email, key: sa.private_key, tokenUri: sa.token_uri || 'https://oauth2.googleapis.com/token' };
    this.#fetch = fetchImpl;
    this.#now = now;
  }

  static fromEnv(env = process.env, opts = {}) {
    const json = env.LUMO_PLAY_SERVICE_ACCOUNT_JSON;
    return json ? new GooglePlayClient({ serviceAccountJson: json, ...opts }) : null;
  }

  async #accessToken() {
    const nowS = Math.floor(this.#now() / 1000);
    if (this.#token && nowS < this.#tokenExp - 60) return this.#token;
    const header = b64url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
    const claims = b64url(JSON.stringify({ iss: this.#sa.email, scope: SCOPE, aud: this.#sa.tokenUri, iat: nowS, exp: nowS + 3600 }));
    const signer = createSign('RSA-SHA256');
    signer.update(`${header}.${claims}`);
    const jwt = `${header}.${claims}.${b64url(signer.sign(this.#sa.key))}`;
    const res = await this.#fetch(this.#sa.tokenUri, {
      method: 'POST',
      headers: { 'content-type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams({ grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer', assertion: jwt }),
      signal: AbortSignal.timeout(10000),
    });
    if (!res.ok) throw new PlayError('play_auth_failed', res.status);
    const body = await res.json();
    this.#token = body.access_token;
    this.#tokenExp = nowS + Number(body.expires_in || 3600);
    return this.#token;
  }

  async #call(method, url) {
    const res = await this.#fetch(url, {
      method,
      headers: { authorization: `Bearer ${await this.#accessToken()}`, accept: 'application/json' },
      signal: AbortSignal.timeout(10000),
    });
    if (res.status === 404 || res.status === 410) throw new PlayError('purchase_not_found', res.status);
    if (res.status === 400) throw new PlayError('play_bad_request', res.status);
    if (!res.ok) throw new PlayError('play_unavailable', res.status);
    const text = await res.text();
    return text ? JSON.parse(text) : {};
  }

  #productUrl(packageName, productId, token, suffix = '') {
    return `${API}${encodeURIComponent(packageName)}/purchases/products/${encodeURIComponent(productId)}/tokens/${encodeURIComponent(token)}${suffix}`;
  }

  /** → ProductPurchase {purchaseState, consumptionState, acknowledgementState, quantity, obfuscatedExternalAccountId, purchaseType, productId, ...} */
  getProductPurchase(packageName, productId, token) {
    return this.#call('GET', this.#productUrl(packageName, productId, token));
  }

  consumeProductPurchase(packageName, productId, token) {
    return this.#call('POST', this.#productUrl(packageName, productId, token, ':consume'));
  }

  /** → {voidedPurchases:[{purchaseToken, voidedQuantity, voidedTimeMillis, ...}], tokenPagination:{nextPageToken}} */
  listVoidedPurchases(packageName, { startTime, pageToken } = {}) {
    const q = new URLSearchParams({ type: '0', includeQuantityBasedPartialRefund: 'true' });
    if (startTime) q.set('startTime', String(startTime));
    if (pageToken) q.set('token', pageToken);
    return this.#call('GET', `${API}${encodeURIComponent(packageName)}/purchases/voidedpurchases?${q}`);
  }
}
