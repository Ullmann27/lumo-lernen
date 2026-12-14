// Minutenkonto LUMO-Anruf (Bot 1): nur Mocks, keine echten Käufe, keine Netzaufrufe.
import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { generateKeyPairSync } from 'node:crypto';
import {
  MinuteLedger, PurchaseService, GooglePlayClient, PlayError, callMinuteProducts,
  obfuscatedAccountId, sha256Hex, billingFromEnv,
} from '../src/billing/index.js';
import { createLumoServer } from '../src/server.js';

const PKG = 'dev.ullmann.lumo.lumo_lernen';
const SECRET = 'x'.repeat(40);
const P30 = 'lumo_call_minutes_30';
const P60 = 'lumo_call_minutes_60';

function tmp(t) {
  const dir = mkdtempSync(join(tmpdir(), 'lumo-billing-'));
  t.after(() => rmSync(dir, { recursive: true, force: true }));
  return join(dir, 'ledger.sqlite');
}

class MockPlay {
  constructor() { this.purchases = new Map(); this.consumed = []; this.failConsume = 0; this.failGet = false; this.voided = []; this.getCalls = 0; }
  add(token, fields) { this.purchases.set(token, { purchaseState: 0, consumptionState: 0, quantity: 1, ...fields }); }
  async getProductPurchase(pkg, productId, token) {
    this.getCalls++;
    if (this.failGet) throw new PlayError('play_unavailable', 503);
    assert.equal(pkg, PKG);
    const p = this.purchases.get(token);
    if (!p) throw new PlayError('purchase_not_found', 404);
    return { productId, ...p };
  }
  async consumeProductPurchase(pkg, productId, token) {
    if (this.failConsume > 0) { this.failConsume--; throw new PlayError('play_unavailable', 503); }
    this.purchases.get(token).consumptionState = 1;
    this.consumed.push(token);
    return {};
  }
  async listVoidedPurchases() { return { voidedPurchases: this.voided }; }
}

function setup(t, opts = {}) {
  const path = tmp(t);
  const ledger = new MinuteLedger(path);
  t.after(() => ledger.close());
  const play = new MockPlay();
  const svc = new PurchaseService({ ledger, play, packageName: PKG, products: callMinuteProducts({}), accountSecret: SECRET, ...opts });
  const acct = (id) => obfuscatedAccountId(id, SECRET);
  return { path, ledger, play, svc, acct };
}

test('Produkte: 30 Minuten = 1800 s, 60 Minuten = 3600 s', () => {
  assert.deepEqual(callMinuteProducts({}), { [P30]: 1800, [P60]: 3600 });
});

test('abgeschlossener Kauf: Gutschrift, danach consume', async (t) => {
  const { svc, play, acct, ledger } = setup(t);
  play.add('tok-done-0001', { obfuscatedExternalAccountId: acct('fam1') });
  const r = await svc.verify('fam1', { productId: P30, purchaseToken: 'tok-done-0001' });
  assert.equal(r.result, 'credited');
  assert.equal(r.creditedSeconds, 1800);
  assert.equal(r.consumed, true);
  assert.equal(r.balance.availableSeconds, 1800);
  assert.deepEqual(play.consumed, ['tok-done-0001']);
  assert.equal(ledger.purchaseState(sha256Hex('tok-done-0001')).state, 'consumed');
});

test('ausstehender Kauf gibt nichts und wird nicht verbraucht', async (t) => {
  const { svc, play, acct } = setup(t);
  play.add('tok-pending-01', { purchaseState: 2, obfuscatedExternalAccountId: acct('fam1') });
  const r = await svc.verify('fam1', { productId: P60, purchaseToken: 'tok-pending-01' });
  assert.equal(r.result, 'pending');
  assert.equal(r.balance.availableSeconds, 0);
  assert.equal(play.consumed.length, 0);
  // Später abgeschlossen → jetzt Gutschrift
  play.purchases.get('tok-pending-01').purchaseState = 0;
  const r2 = await svc.verify('fam1', { productId: P60, purchaseToken: 'tok-pending-01' });
  assert.equal(r2.result, 'credited');
  assert.equal(r2.balance.availableSeconds, 3600);
});

test('stornierter und abgelehnter (unbekannter) Kauf geben nichts', async (t) => {
  const { svc, play, acct } = setup(t);
  play.add('tok-cancel-01', { purchaseState: 1, obfuscatedExternalAccountId: acct('fam1') });
  assert.equal((await svc.verify('fam1', { productId: P30, purchaseToken: 'tok-cancel-01' })).result, 'canceled');
  const rej = await svc.verify('fam1', { productId: P30, purchaseToken: 'tok-unknown-01' });
  assert.equal(rej.result, 'rejected');
  assert.equal(rej.balance.availableSeconds, 0);
});

test('doppelte Kaufmeldung bucht nur einmal (auch parallel)', async (t) => {
  const { svc, play, acct } = setup(t);
  play.add('tok-dup-00001', { obfuscatedExternalAccountId: acct('fam1') });
  const both = await Promise.all([
    svc.verify('fam1', { productId: P30, purchaseToken: 'tok-dup-00001' }),
    svc.verify('fam1', { productId: P30, purchaseToken: 'tok-dup-00001' }),
  ]);
  assert.deepEqual(both.map((r) => r.result).sort(), ['already_credited', 'credited']);
  const again = await svc.verify('fam1', { productId: P30, purchaseToken: 'tok-dup-00001' });
  assert.equal(again.result, 'already_credited');
  assert.equal(again.balance.availableSeconds, 1800);
  assert.equal(again.balance.purchasedSeconds, 1800);
});

test('30 + 60 Minuten ergeben 5400 s; Menge 2 zählt doppelt', async (t) => {
  const { svc, play, acct } = setup(t);
  play.add('tok-thirty-01', { obfuscatedExternalAccountId: acct('fam1') });
  play.add('tok-sixty-001', { obfuscatedExternalAccountId: acct('fam1') });
  await svc.verify('fam1', { productId: P30, purchaseToken: 'tok-thirty-01' });
  const r = await svc.verify('fam1', { productId: P60, purchaseToken: 'tok-sixty-001' });
  assert.equal(r.balance.availableSeconds, 5400);
  play.add('tok-qty2-0001', { quantity: 2, obfuscatedExternalAccountId: acct('fam1') });
  const q = await svc.verify('fam1', { productId: P30, purchaseToken: 'tok-qty2-0001' });
  assert.equal(q.creditedSeconds, 3600);
  assert.equal(q.balance.availableSeconds, 9000);
  play.add('tok-qty99-001', { quantity: 99, obfuscatedExternalAccountId: acct('fam1') });
  await assert.rejects(svc.verify('fam1', { productId: P30, purchaseToken: 'tok-qty99-001' }), { code: 'invalid_quantity' });
});

test('Fehler zwischen Gutschrift und consume: erneutes Melden verbraucht nur, keine zweite Gutschrift', async (t) => {
  const { svc, play, acct, ledger } = setup(t);
  play.add('tok-crash-001', { obfuscatedExternalAccountId: acct('fam1') });
  play.failConsume = 1;
  const r = await svc.verify('fam1', { productId: P60, purchaseToken: 'tok-crash-001' });
  assert.equal(r.result, 'credited');
  assert.equal(r.consumed, false);
  assert.equal(ledger.unconsumedCount(), 1);
  const r2 = await svc.verify('fam1', { productId: P60, purchaseToken: 'tok-crash-001' });
  assert.equal(r2.result, 'already_credited');
  assert.equal(r2.consumed, true);
  assert.equal(r2.balance.availableSeconds, 3600);
  assert.equal(ledger.unconsumedCount(), 0);
});

test('Play nicht erreichbar: 502, nichts gebucht, später wiederholbar', async (t) => {
  const { svc, play, acct } = setup(t);
  play.add('tok-retry-001', { obfuscatedExternalAccountId: acct('fam1') });
  play.failGet = true;
  await assert.rejects(svc.verify('fam1', { productId: P30, purchaseToken: 'tok-retry-001' }), { code: 'play_unavailable', status: 502 });
  play.failGet = false;
  assert.equal((await svc.verify('fam1', { productId: P30, purchaseToken: 'tok-retry-001' })).balance.availableSeconds, 1800);
});

test('Zuordnung: fremdes Elternkonto, falsches Produkt, Testkauf', async (t) => {
  const { svc, play, acct } = setup(t);
  play.add('tok-other-001', { obfuscatedExternalAccountId: acct('famB') });
  await assert.rejects(svc.verify('famA', { productId: P30, purchaseToken: 'tok-other-001' }), { code: 'account_mismatch' });
  play.add('tok-noacct-01', {});
  await assert.rejects(svc.verify('famA', { productId: P30, purchaseToken: 'tok-noacct-01' }), { code: 'account_mismatch' });
  await assert.rejects(svc.verify('famA', { productId: 'lumo_premium_monat', purchaseToken: 'tok-x-0000001' }), { code: 'unknown_product' });
  play.add('tok-test-0001', { purchaseType: 0, obfuscatedExternalAccountId: acct('famA') });
  await assert.rejects(svc.verify('famA', { productId: P30, purchaseToken: 'tok-test-0001' }), { code: 'test_purchase_not_allowed' });
  // Verbraucht ohne unsere Buchung → keine automatische Gutschrift
  play.add('tok-consumed1', { consumptionState: 1, obfuscatedExternalAccountId: acct('famA') });
  assert.equal((await svc.verify('famA', { productId: P30, purchaseToken: 'tok-consumed1' })).result, 'rejected');
});

test('Lizenztester-Kauf nur mit ausdrücklicher Sandbox-Freigabe', async (t) => {
  const { svc, play, acct } = setup(t, { allowTestPurchases: true });
  play.add('tok-test-0002', { purchaseType: 0, obfuscatedExternalAccountId: acct('famA') });
  assert.equal((await svc.verify('famA', { productId: P30, purchaseToken: 'tok-test-0002' })).result, 'credited');
});

test('Rückerstattung über voidedpurchases: einmalige Rückbuchung, Schuld bei verbrauchten Minuten', async (t) => {
  const { svc, play, acct, ledger } = setup(t);
  play.add('tok-refund-01', { obfuscatedExternalAccountId: acct('fam1') });
  play.add('tok-keep-0001', { obfuscatedExternalAccountId: acct('fam1') });
  await svc.verify('fam1', { productId: P60, purchaseToken: 'tok-refund-01' });
  await svc.verify('fam1', { productId: P30, purchaseToken: 'tok-keep-0001' });
  ledger.postUsage({ accountId: 'fam1', sessionId: 's1', seconds: 4000, idempotencyKey: 'call:s1' });
  play.voided = [{ purchaseToken: 'tok-refund-01', voidedQuantity: 1 }, { purchaseToken: 'tok-fremd-0001' }];
  assert.deepEqual(await svc.reconcileVoided(), { checked: 2, refunded: 1 });
  assert.deepEqual(await svc.reconcileVoided(), { checked: 2, refunded: 0 });
  const b = ledger.balance('fam1');
  assert.equal(b.refundedSeconds, 3600);
  assert.equal(b.availableSeconds, 0);
  assert.equal(b.debtSeconds, 2200);
  const kinds = ledger.history('fam1').map((e) => e.kind);
  assert.deepEqual(kinds, ['refund', 'usage', 'purchase', 'purchase']);
  assert.ok(!JSON.stringify(ledger.history('fam1')).includes('tok-'));
});

test('Neuinstallation/Gerätewechsel: Guthaben liegt am Server pro Elternkonto', async (t) => {
  const { svc, play, acct, path } = setup(t);
  play.add('tok-device-01', { obfuscatedExternalAccountId: acct('fam1') });
  await svc.verify('fam1', { productId: P30, purchaseToken: 'tok-device-01' });
  const reopened = new MinuteLedger(path);
  t.after(() => reopened.close());
  assert.equal(reopened.balance('fam1').availableSeconds, 1800);
  assert.equal(reopened.balance('fam2').availableSeconds, 0);
});

test('Bot-2-Schnittstelle: postUsage idempotent, Reservierung exklusiv je Konto', (t) => {
  const { ledger } = setup(t);
  ledger.correct({ accountId: 'fam1', seconds: 1800, key: 'seed-1' });
  assert.equal(ledger.postUsage({ accountId: 'fam1', sessionId: 's1', seconds: 300, idempotencyKey: 'call:s1' }).availableSeconds, 1500);
  assert.equal(ledger.postUsage({ accountId: 'fam1', sessionId: 's1', seconds: 300, idempotencyKey: 'call:s1' }).availableSeconds, 1500);
  assert.throws(() => ledger.postUsage({ accountId: 'fam1', sessionId: 's1', seconds: 301, idempotencyKey: 'call:s1' }), { code: 'idempotency_conflict' });
  const r = ledger.reserve({ accountId: 'fam1', sessionId: 's2', requestedSeconds: 3600, idempotencyKey: 'res:s2' });
  assert.equal(r.grantedSeconds, 1500);
  assert.equal(ledger.balance('fam1').availableSeconds, 0);
  assert.throws(() => ledger.reserve({ accountId: 'fam1', sessionId: 's3', requestedSeconds: 60, idempotencyKey: 'res:s3' }), { code: 'reservation_conflict' });
  assert.equal(ledger.reserve({ accountId: 'fam1', sessionId: 's2', requestedSeconds: 3600, idempotencyKey: 'res:s2' }).reservationId, r.reservationId);
  ledger.checkpoint({ reservationId: r.reservationId, usedSeconds: 1495 });
  assert.equal(ledger.checkpoint({ reservationId: r.reservationId, usedSeconds: 10 }).usedSeconds, 1495);
  const s = ledger.release({ reservationId: r.reservationId });
  assert.equal(s.usedSeconds, 1495);
  assert.equal(s.balance.availableSeconds, 5);
  assert.equal(ledger.settle({ reservationId: r.reservationId, usedSeconds: 1500 }).balance.availableSeconds, 5);
  const r5 = ledger.reserve({ accountId: 'fam1', sessionId: 's4', requestedSeconds: 3600, idempotencyKey: 'res:s4', ttlMs: 1 });
  assert.equal(r5.grantedSeconds, 5);
  ledger.checkpoint({ reservationId: r5.reservationId, usedSeconds: 999 });
  assert.equal(ledger.expireStale(Date.now() + 10), 1);
  assert.equal(ledger.balance('fam1').availableSeconds, 0);
  assert.throws(() => ledger.reserve({ accountId: 'fam1', sessionId: 's5', requestedSeconds: 1, idempotencyKey: 'res:s5' }), { code: 'insufficient_balance' });
  // Bot-2-Schlüsselformat "start:<account>:<clientRequestId>" mit @ im Konto
  ledger.correct({ accountId: 'eltern@fam2', seconds: 60, key: 'seed-2' });
  const k = ledger.reserve({ accountId: 'eltern@fam2', sessionId: 'cs_1', requestedSeconds: 60, idempotencyKey: 'start:eltern@fam2:req-1' });
  assert.equal(k.grantedSeconds, 60);
  assert.equal(ledger.settle({ reservationId: k.reservationId, usedSeconds: 60 }).balance.availableSeconds, 0);
});

test('Konfiguration: ohne Service-Account/Secret kein Minutenkonto', () => {
  assert.equal(billingFromEnv({}), null);
  assert.equal(billingFromEnv({ LUMO_LEDGER_PATH: '/tmp/x', LUMO_PLAY_PACKAGE: PKG, LUMO_BILLING_ACCOUNT_SECRET: SECRET }), null);
  assert.throws(() => new GooglePlayClient({ serviceAccountJson: '{}' }), { code: 'service_account_invalid' });
});

test('GooglePlayClient ruft die offiziellen Endpunkte mit OAuth-JWT (gefälschtes fetch)', async () => {
  const { privateKey } = generateKeyPairSync('rsa', { modulusLength: 2048 });
  const sa = JSON.stringify({ client_email: 'svc@example.iam.gserviceaccount.com', private_key: privateKey.export({ type: 'pkcs8', format: 'pem' }) });
  const calls = [];
  const fetchImpl = async (url, init) => {
    calls.push({ url: String(url), method: init.method });
    if (String(url).includes('oauth2')) return new Response(JSON.stringify({ access_token: 'at', expires_in: 3600 }));
    return new Response(JSON.stringify({ purchaseState: 0 }));
  };
  const c = new GooglePlayClient({ serviceAccountJson: sa, fetchImpl });
  await c.getProductPurchase(PKG, P30, 'tok/abc');
  await c.consumeProductPurchase(PKG, P30, 'tok/abc');
  await c.listVoidedPurchases(PKG, { startTime: 1 });
  assert.equal(calls.filter((x) => x.url.includes('oauth2')).length, 1);
  assert.equal(calls[1].url, `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${PKG}/purchases/products/${P30}/tokens/tok%2Fabc`);
  assert.equal(calls[2].method, 'POST');
  assert.ok(calls[2].url.endsWith(':consume'));
  assert.ok(calls[3].url.includes('/purchases/voidedpurchases?type=0'));
});

async function withServer(t, opts, fn) {
  const server = createLumoServer({ apiKey: '', ...opts });
  await new Promise((r) => server.listen(0, '127.0.0.1', r));
  t.after(() => server.close());
  const base = `http://127.0.0.1:${server.address().port}`;
  return fn(base);
}

test('HTTP: ohne Eltern-Verifizierer 503, ohne Token 401, mit Token Kauf + Guthaben', async (t) => {
  await withServer(t, {}, async (base) => {
    const r = await fetch(base + '/v1/balance');
    assert.equal(r.status, 503);
    assert.equal((await r.json()).error, 'billing_not_configured');
  });
  const { ledger, svc, play, acct } = setup(t);
  const authorizeParent = async (b) => (b === 'parent-ok' ? { parentVerified: true, principalId: 'fam1' } : null);
  await withServer(t, { billing: { ledger, purchases: svc, jobToken: 'job-secret' }, authorizeParent }, async (base) => {
    assert.equal((await fetch(base + '/v1/balance')).status, 401);
    assert.equal((await fetch(base + '/v1/balance', { headers: { authorization: 'Bearer wrong' } })).status, 401);
    const h = { authorization: 'Bearer parent-ok', 'content-type': 'application/json' };
    const acc = await (await fetch(base + '/v1/billing/account', { headers: h })).json();
    assert.equal(acc.obfuscatedAccountId, acct('fam1'));
    assert.equal(acc.obfuscatedAccountId.length, 64);
    play.add('tok-http-0001', { obfuscatedExternalAccountId: acct('fam1') });
    const v = await fetch(base + '/v1/purchases/verify', { method: 'POST', headers: h, body: JSON.stringify({ productId: P60, purchaseToken: 'tok-http-0001' }) });
    assert.equal(v.status, 200);
    const vb = await v.json();
    assert.equal(vb.result, 'credited');
    assert.ok(!JSON.stringify(vb).includes('tok-http'));
    const b = await (await fetch(base + '/v1/balance', { headers: h })).json();
    assert.equal(b.availableSeconds, 3600);
    const hist = await (await fetch(base + '/v1/balance/history?limit=5', { headers: h })).json();
    assert.equal(hist.entries[0].kind, 'purchase');
    const bad = await fetch(base + '/v1/purchases/verify', { method: 'POST', headers: h, body: JSON.stringify({ productId: P60 }) });
    assert.equal(bad.status, 400);
    assert.equal((await fetch(base + '/v1/billing/reconcile', { method: 'POST' })).status, 401);
    const rec = await fetch(base + '/v1/billing/reconcile', { method: 'POST', headers: { 'x-lumo-job-token': 'job-secret' } });
    assert.deepEqual(await rec.json(), { checked: 0, refunded: 0 });
  });
});
