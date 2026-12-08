// Unabhängige Abnahme Kauf → Anruf → Stopp (Bot 4, LUMO-Anruf-Auftrag 8.12.2026).
// Echte Bausteine von Bot 1 (MinuteLedger + PurchaseService, SQLite-Dateien)
// und Bot 2 (createCallSessionService) zusammen, nur Play- und Anbieter-Mock,
// synthetische Erwachsenenkonten, gemeinsame künstliche Uhr. Kein Netz, kein
// echter Kauf, keine Kinderdaten, keine Produktionsschranke abgeschaltet
// (childCloud bleibt aus; geprüft wird mit audience 'adult_synthetic').
import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { MinuteLedger, PurchaseService, PlayError, callMinuteProducts, obfuscatedAccountId } from '../src/billing/index.js';
import { createCallSessionService } from '../src/callSessions.js';

const PKG = 'dev.ullmann.lumo.lumo_lernen';
const SECRET = 'b'.repeat(40);
const P30 = 'lumo_call_minutes_30';
const P60 = 'lumo_call_minutes_60';
const A = 'adult_bot4_familie_a';

function fakeClock(start = Date.parse('2026-12-08T15:00:00Z')) {
  let t = start;
  const timers = [];
  return {
    now: () => t,
    setTimer: (fn, ms) => { const h = { fn, at: t + ms, done: false }; timers.push(h); return h; },
    clearTimer: (h) => { if (h) h.done = true; },
    async advance(ms) {
      const end = t + ms;
      for (;;) {
        const due = timers.filter((h) => !h.done && h.at <= end).sort((a, b) => a.at - b.at)[0];
        if (!due) break;
        t = Math.max(t, due.at); due.done = true; await due.fn();
        await new Promise((r) => setImmediate(r));
      }
      t = end;
    },
  };
}

class PlayMock {
  constructor() { this.p = new Map(); this.consumed = []; this.failConsume = 0; this.voided = []; }
  buy(token, productId, account, fields = {}) {
    this.p.set(token, { productId, purchaseState: 0, consumptionState: 0, quantity: 1, purchaseType: undefined,
      obfuscatedExternalAccountId: obfuscatedAccountId(account, SECRET), ...fields });
  }
  async getProductPurchase(pkg, productId, token) {
    assert.equal(pkg, PKG);
    const x = this.p.get(token);
    if (!x) throw new PlayError('purchase_not_found', 404);
    return { ...x };
  }
  async consumeProductPurchase(pkg, productId, token) {
    if (this.failConsume > 0) { this.failConsume--; throw new PlayError('play_unavailable', 503); }
    this.p.get(token).consumptionState = 1; this.consumed.push(token); return {};
  }
  async listVoidedPurchases() { return { voidedPurchases: this.voided }; }
}

function provider() {
  // Zählt KI-Turns und offene Audiostreams je Anbietersitzung.
  const calls = { open: 0, turn: 0, stop: 0, audio: new Set(), stopped: new Set() };
  return {
    calls,
    async open({ sessionId }) { calls.open++; const id = 'p_' + sessionId; calls.audio.add(id); return { providerSessionId: id }; },
    async turn({ providerSessionId, text }) {
      if (calls.stopped.has(providerSessionId)) throw new Error('turn_after_stop');
      calls.turn++;
      return { reply: 'Synthetisch: ' + String(text).slice(0, 40), boardActions: [] };
    },
    async stop({ providerSessionId }) { calls.stop++; calls.stopped.add(providerSessionId); calls.audio.delete(providerSessionId); },
  };
}

async function world(t, { dir } = {}) {
  dir ??= mkdtempSync(join(tmpdir(), 'lumo-bot4-'));
  const clock = fakeClock();
  const ledger = new MinuteLedger(join(dir, 'ledger.sqlite'), { now: clock.now });
  const play = new PlayMock();
  const purchases = new PurchaseService({ ledger, play, packageName: PKG, products: callMinuteProducts({}), accountSecret: SECRET });
  const prov = provider();
  const calls = await createCallSessionService({ dbPath: join(dir, 'calls.sqlite'), balance: ledger, provider: prov,
    now: clock.now, setTimer: clock.setTimer, clearTimer: clock.clearTimer, syntheticAdultEnabled: true });
  const w = { dir, clock, ledger, play, purchases, prov, calls };
  t.after(() => { try { calls.close(); } catch (_) {} try { ledger.close(); } catch (_) {} });
  return w;
}
const cleanup = (t, dir) => t.after(() => rmSync(dir, { recursive: true, force: true }));
const start = (w, device = 'geraet1', req = 'r1', account = A) =>
  w.calls.start({ accountId: account, deviceId: device, clientRequestId: req, audience: 'adult_synthetic' });
const hb = (w, s, seq, device = 'geraet1', phase = 'listening') =>
  w.calls.heartbeat({ accountId: A, sessionId: s.sessionId, deviceId: device, seq, phase });
async function talk(w, s, seconds, device = 'geraet1') {
  // Heartbeats alle 5 s wie die App.
  let seq = (talk.seq ??= 0);
  for (let left = seconds; left > 0; left -= 5) {
    await w.clock.advance(Math.min(5, left) * 1000);
    await hb(w, s, ++seq, device);
  }
  talk.seq = seq;
}

test('B1 ausstehender Kauf gibt nichts; erst abgeschlossen 1800 s; Anruf vorher verweigert', async (t) => {
  const w = await world(t); cleanup(t, w.dir);
  w.play.buy('tok_pending_000001', P30, A, { purchaseState: 2 });
  const r = await w.purchases.verify(A, { productId: P30, purchaseToken: 'tok_pending_000001' });
  assert.equal(r.result, 'pending'); assert.equal(r.creditedSeconds, 0); assert.equal(r.consumed, false);
  assert.equal(w.ledger.balance(A).availableSeconds, 0);
  assert.deepEqual(w.play.consumed, [], 'ausstehender Kauf wird nicht verbraucht');
  await assert.rejects(start(w), { code: 'no_balance', status: 402 });
  w.play.p.get('tok_pending_000001').purchaseState = 0;
  const done = await w.purchases.verify(A, { productId: P30, purchaseToken: 'tok_pending_000001' });
  assert.equal(done.result, 'credited'); assert.equal(done.creditedSeconds, 1800); assert.equal(done.consumed, true);
  assert.equal(w.ledger.balance(A).availableSeconds, 1800);
  w.play.buy('tok_cancel_0000001', P60, A, { purchaseState: 1 });
  assert.equal((await w.purchases.verify(A, { productId: P60, purchaseToken: 'tok_cancel_0000001' })).result, 'canceled');
  assert.equal(w.ledger.balance(A).availableSeconds, 1800, 'stornierter Kauf gibt nichts');
});

test('B2 wiederholte Kaufmeldung bucht genau einmal, auch wenn consume zuerst scheitert', async (t) => {
  const w = await world(t); cleanup(t, w.dir);
  w.play.buy('tok_repeat_0000001', P30, A);
  w.play.failConsume = 1;
  const first = await w.purchases.verify(A, { productId: P30, purchaseToken: 'tok_repeat_0000001' });
  assert.equal(first.result, 'credited'); assert.equal(first.consumed, false, 'consume scheitert → bleibt offen');
  const again = await Promise.all([1, 2, 3].map(() => w.purchases.verify(A, { productId: P30, purchaseToken: 'tok_repeat_0000001' })));
  for (const x of again) { assert.equal(x.result, 'already_credited'); assert.equal(x.creditedSeconds, 0); }
  assert.equal(w.ledger.balance(A).purchasedSeconds, 1800);
  assert.ok(w.play.consumed.includes('tok_repeat_0000001'), 'Wiederholung holt consume nach');
  await assert.rejects(w.purchases.verify('adult_bot4_fremd', { productId: P30, purchaseToken: 'tok_repeat_0000001' }),
    { code: 'purchase_owned_by_other_account' });
});

test('B3 30 + 60 Minuten = 5400 s, Anruf reserviert höchstens 3600 s', async (t) => {
  const w = await world(t); cleanup(t, w.dir);
  w.play.buy('tok_thirty_0000001', P30, A); w.play.buy('tok_sixty_00000001', P60, A);
  await w.purchases.verify(A, { productId: P30, purchaseToken: 'tok_thirty_0000001' });
  await w.purchases.verify(A, { productId: P60, purchaseToken: 'tok_sixty_00000001' });
  const b = w.ledger.balance(A);
  assert.equal(b.purchasedSeconds, 5400); assert.equal(b.availableSeconds, 5400);
  const s = await start(w);
  assert.equal(s.reservedSeconds, 3600);
  assert.equal(w.ledger.balance(A).availableSeconds, 1800, 'Reservierung sofort sichtbar');
  await w.clock.advance(4000); // Aufbau zählt nicht
  await w.calls.connected({ accountId: A, sessionId: s.sessionId, deviceId: 'geraet1' });
  talk.seq = 0; await talk(w, s, 30);
  const end = await w.calls.stop({ accountId: A, sessionId: s.sessionId, deviceId: 'geraet1' });
  assert.equal(end.billedSeconds, 30);
  const after = w.ledger.balance(A);
  assert.equal(after.usedSeconds, 30); assert.equal(after.availableSeconds, 5370); assert.equal(after.reservedSeconds, 0);
});

test('B4 Rückerstattung: einmalig abgezogen; schon verbrauchte Minuten → Schuld, Anruf gesperrt', async (t) => {
  const w = await world(t); cleanup(t, w.dir);
  w.play.buy('tok_refund_0000001', P30, A);
  await w.purchases.verify(A, { productId: P30, purchaseToken: 'tok_refund_0000001' });
  const s = await start(w);
  await w.calls.connected({ accountId: A, sessionId: s.sessionId, deviceId: 'geraet1' });
  talk.seq = 0; await talk(w, s, 600);
  await w.calls.stop({ accountId: A, sessionId: s.sessionId, deviceId: 'geraet1' });
  assert.equal(w.ledger.balance(A).availableSeconds, 1200);
  w.play.voided = [{ purchaseToken: 'tok_refund_0000001' }];
  assert.deepEqual(await w.purchases.reconcileVoided(), { checked: 1, refunded: 1 });
  assert.deepEqual(await w.purchases.reconcileVoided(), { checked: 1, refunded: 0 }, 'zweiter Abgleich bucht nichts');
  const b = w.ledger.balance(A);
  assert.equal(b.refundedSeconds, 1800); assert.equal(b.availableSeconds, 0); assert.equal(b.debtSeconds, 600);
  await assert.rejects(start(w, 'geraet1', 'r2'), { code: 'no_balance' });
  const kinds = w.ledger.history(A);
  assert.ok(JSON.stringify(kinds).includes('refund'));
  assert.ok(!JSON.stringify(kinds).includes('tok_refund'), 'kein Kauftoken im Verlauf');
});

test('B5 Neustart: Guthaben bleibt; offene Sitzung wird nur bis zum letzten Lebenszeichen gebucht', async (t) => {
  const dir = mkdtempSync(join(tmpdir(), 'lumo-bot4-')); cleanup(t, dir);
  const w = await world(t, { dir });
  w.play.buy('tok_restart_000001', P30, A);
  await w.purchases.verify(A, { productId: P30, purchaseToken: 'tok_restart_000001' });
  const s = await start(w);
  await w.calls.connected({ accountId: A, sessionId: s.sessionId, deviceId: 'geraet1' });
  talk.seq = 0; await talk(w, s, 20);
  const last = w.clock.now();
  w.calls.close(); w.ledger.close(); // Absturz ohne stop
  const clock2 = fakeClock(last + 90_000);
  const ledger2 = new MinuteLedger(join(dir, 'ledger.sqlite'), { now: clock2.now });
  const prov2 = provider();
  const calls2 = await createCallSessionService({ dbPath: join(dir, 'calls.sqlite'), balance: ledger2, provider: prov2,
    now: clock2.now, setTimer: clock2.setTimer, clearTimer: clock2.clearTimer, syntheticAdultEnabled: true });
  t.after(() => { calls2.close(); ledger2.close(); });
  assert.equal(ledger2.balance(A).purchasedSeconds, 1800, 'Guthaben nach Neustart da');
  assert.equal(ledger2.balance(A).reservedSeconds, s.reservedSeconds, 'Reservierung des abgestürzten Anrufs noch offen');
  const st = await calls2.status({ accountId: A, sessionId: s.sessionId, deviceId: 'geraet1' });
  assert.equal(st.state, 'ended'); assert.equal(st.endReason, 'heartbeat_timeout');
  assert.ok(st.billedSeconds >= 20 && st.billedSeconds <= 21, 'nur bis zum letzten Heartbeat: ' + st.billedSeconds);
  const b = ledger2.balance(A);
  assert.equal(b.reservedSeconds, 0); assert.equal(b.availableSeconds, 1800 - st.billedSeconds);
  await assert.rejects(calls2.turn({ accountId: A, sessionId: s.sessionId, deviceId: 'geraet1', turnId: 't1', text: 'Hallo' }),
    { code: 'session_ended' });
  assert.equal(prov2.calls.turn, 0);
});

test('B6 Netzabbruch: nach 20 s ohne Heartbeat Ende, Anbieter gestoppt, Rest frei', async (t) => {
  const w = await world(t); cleanup(t, w.dir);
  w.play.buy('tok_network_000001', P30, A);
  await w.purchases.verify(A, { productId: P30, purchaseToken: 'tok_network_000001' });
  const s = await start(w);
  await w.calls.connected({ accountId: A, sessionId: s.sessionId, deviceId: 'geraet1' });
  talk.seq = 0; await talk(w, s, 15);
  await w.clock.advance(60_000); // keine Heartbeats mehr
  const st = await w.calls.status({ accountId: A, sessionId: s.sessionId, deviceId: 'geraet1' });
  assert.equal(st.state, 'ended'); assert.equal(st.endReason, 'heartbeat_timeout'); assert.equal(st.billedSeconds, 15);
  assert.equal(w.prov.calls.audio.size, 0, 'kein offener Audiostream');
  assert.equal(w.ledger.balance(A).availableSeconds, 1785);
  // Wiederverbindung danach: neue Sitzung, keine doppelte Abbuchung der alten
  const s2 = await start(w, 'geraet1', 'r2');
  assert.notEqual(s2.sessionId, s.sessionId);
  assert.equal(w.ledger.balance(A).usedSeconds, 15);
});

test('B7 zwei Geräte: zweites wird abgewiesen, Wiederholungen buchen nicht doppelt', async (t) => {
  const w = await world(t); cleanup(t, w.dir);
  w.play.buy('tok_twodev_0000001', P30, A);
  await w.purchases.verify(A, { productId: P30, purchaseToken: 'tok_twodev_0000001' });
  const s = await start(w, 'geraet1');
  await w.calls.connected({ accountId: A, sessionId: s.sessionId, deviceId: 'geraet1' });
  await w.calls.connected({ accountId: A, sessionId: s.sessionId, deviceId: 'geraet1' }); // doppeltes Ereignis
  await assert.rejects(start(w, 'geraet2', 'x1'), { code: 'session_active_other_device', status: 409 });
  await assert.rejects(w.calls.turn({ accountId: A, sessionId: s.sessionId, deviceId: 'geraet2', turnId: 't1', text: 'Hi' }),
    { code: 'session_active_other_device' });
  const same = await start(w, 'geraet1', 'r1');
  assert.equal(same.sessionId, s.sessionId, 'gleiches Gerät, gleiche Sitzung');
  talk.seq = 0; await talk(w, s, 10);
  await hb(w, s, 1); await hb(w, s, 2); // alte seq: keine Anrechnung
  const a = await w.calls.stop({ accountId: A, sessionId: s.sessionId, deviceId: 'geraet1' });
  const b = await w.calls.stop({ accountId: A, sessionId: s.sessionId, deviceId: 'geraet1' });
  assert.equal(a.billedSeconds, 10); assert.equal(b.billedSeconds, 10);
  assert.equal(w.ledger.balance(A).usedSeconds, 10);
  const s2 = await start(w, 'geraet2', 'x2');
  assert.equal(s2.reservedSeconds, 1790, 'nach Ende darf das zweite Gerät');
});

test('B8 Konto mit 5 Restsekunden: bei 0 harter Stopp, kein KI-Turn und kein Audio mehr', async (t) => {
  const w = await world(t); cleanup(t, w.dir);
  w.play.buy('tok_five_000000001', P30, A);
  await w.purchases.verify(A, { productId: P30, purchaseToken: 'tok_five_000000001' });
  w.ledger.correct({ accountId: A, seconds: -1795, key: 'bot4_rest5' });
  assert.equal(w.ledger.balance(A).availableSeconds, 5);
  const s = await start(w);
  assert.equal(s.reservedSeconds, 5);
  await w.clock.advance(3000); // Aufbau zählt nicht
  await w.calls.connected({ accountId: A, sessionId: s.sessionId, deviceId: 'geraet1' });
  await w.clock.advance(3000);
  const h = await hb(w, s, 1, 'geraet1', 'speaking');
  assert.equal(h.remainingSeconds, 2); assert.ok(h.remainingSeconds <= h.warnAtSeconds, 'Restzeit-Hinweis fällig');
  const ok = await w.calls.turn({ accountId: A, sessionId: s.sessionId, deviceId: 'geraet1', turnId: 'vorher', text: 'Was ist 8+7?' });
  assert.ok(ok.reply);
  const turnsBefore = w.prov.calls.turn;
  await w.clock.advance(2500); // Server-Timer feuert bei 0, ohne App-Anfrage
  assert.equal(w.prov.calls.stop, 1, 'Server stoppt den Anbieter selbst');
  assert.equal(w.prov.calls.audio.size, 0, 'kein Audiostream nach 0');
  await assert.rejects(w.calls.turn({ accountId: A, sessionId: s.sessionId, deviceId: 'geraet1', turnId: 'nachher', text: 'Und 9+6?' }),
    { code: 'balance_exhausted', status: 402 });
  await assert.rejects(w.calls.connected({ accountId: A, sessionId: s.sessionId, deviceId: 'geraet1' }), { code: 'session_ended' });
  const late = await hb(w, s, 2);
  assert.equal(late.state, 'ended'); assert.equal(late.endReason, 'balance_exhausted'); assert.equal(late.billedSeconds, 5);
  assert.equal(w.prov.calls.turn, turnsBefore, 'kein weiterer KI-Turn');
  const b = w.ledger.balance(A);
  assert.equal(b.availableSeconds, 0); assert.equal(b.usedSeconds, 5); assert.equal(b.reservedSeconds, 0);
  await assert.rejects(start(w, 'geraet1', 'r9'), { code: 'no_balance' });
});

test('B9 laufender KI-Turn über die 0 hinweg wird abgebrochen und verworfen', async (t) => {
  const w = await world(t); cleanup(t, w.dir);
  w.play.buy('tok_inflight_00001', P30, A);
  await w.purchases.verify(A, { productId: P30, purchaseToken: 'tok_inflight_00001' });
  w.ledger.correct({ accountId: A, seconds: -1795, key: 'bot4_rest5_b9' });
  let aborted = false;
  w.prov.turn = ({ signal }) => new Promise((resolve, reject) => {
    w.prov.calls.turn++;
    signal.addEventListener('abort', () => { aborted = true; reject(new Error('aborted')); });
  });
  const s = await start(w);
  await w.calls.connected({ accountId: A, sessionId: s.sessionId, deviceId: 'geraet1' });
  const pending = w.calls.turn({ accountId: A, sessionId: s.sessionId, deviceId: 'geraet1', turnId: 'lang', text: 'Erklär mir Brüche' });
  const settled = assert.rejects(pending, { code: 'balance_exhausted' });
  for (let i = 0; i < 50 && w.prov.calls.turn === 0; i++) await new Promise((r) => setImmediate(r));
  assert.equal(w.prov.calls.turn, 1, 'Turn läuft beim Anbieter');
  await w.clock.advance(6000);
  await settled;
  assert.equal(aborted, true, 'Anbieter-Turn per AbortSignal abgebrochen');
  assert.equal(w.prov.calls.audio.size, 0);
  assert.equal(w.ledger.balance(A).usedSeconds, 5);
});
