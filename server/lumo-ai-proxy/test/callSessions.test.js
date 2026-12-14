// Bot 2: harte Zeitgrenze und Sitzungsbuchung. Nur Mocks, synthetische
// Erwachsenenkonten (adult_synthetic), keine Kinderdaten, kein Netz.
import test from 'node:test';
import assert from 'node:assert/strict';
import { once } from 'node:events';
import { createCallSessionService, createMemoryBalanceLedger, createMockCallProvider } from '../src/callSessions.js';
import { createLumoServer } from '../src/server.js';

function clock(start = Date.parse('2026-12-08T13:00:00Z')) {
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
const A = 'adult_test_a';
async function setup({ seconds = 1800, provider = createMockCallProvider(), ...opts } = {}) {
  const c = clock();
  const balance = createMemoryBalanceLedger({ [A]: seconds });
  const svc = await createCallSessionService({ balance, provider, now: c.now, setTimer: c.setTimer,
    clearTimer: c.clearTimer, syntheticAdultEnabled: true, ...opts });
  return { c, balance, provider, svc };
}
const start = (svc, extra = {}) => svc.start({ accountId: A, deviceId: 'dev1', clientRequestId: 'r1',
  audience: 'adult_synthetic', ...extra });
const hb = (svc, sessionId, seq, phase = 'listening', deviceId = 'dev1') =>
  svc.heartbeat({ accountId: A, sessionId, deviceId, seq, phase });

test('Kinder-Cloudbetrieb ist standardmäßig aus', async () => {
  const { svc } = await setup();
  await assert.rejects(start(svc, { audience: 'child' }), { code: 'child_cloud_disabled', status: 403 });
  svc.close();
});

test('fehlgeschlagener Aufbau zählt nicht und gibt die Reservierung frei', async () => {
  const { svc, c, balance } = await setup({ provider: createMockCallProvider({ openFails: true }) });
  const s = await start(svc);
  assert.equal(s.state, 'connecting');
  await c.advance(15_000); // Wartezeit beim Aufbau wird nie gezählt
  await assert.rejects(svc.connected({ accountId: A, sessionId: s.sessionId, deviceId: 'dev1' }), { code: 'connect_failed' });
  const st = await svc.status({ accountId: A, sessionId: s.sessionId, deviceId: 'dev1' });
  assert.equal(st.state, 'ended'); assert.equal(st.billedSeconds, 0); assert.equal(st.endReason, 'connect_failed');
  assert.equal(balance.posted.size, 0);
  assert.equal((await balance.verifiedBalance(A)).availableSeconds, 1800);
  // neue Sitzung möglich, volle Reservierung
  const again = await start(svc, { clientRequestId: 'r2' });
  assert.equal(again.reservedSeconds, 1800);
  svc.close();
});

test('Zählung erst ab verbunden, sekundengenau, nachprüfbares Journal', async () => {
  const { svc, c, balance } = await setup();
  const s = await start(svc);
  await c.advance(7_000);
  const con = await svc.connected({ accountId: A, sessionId: s.sessionId, deviceId: 'dev1' });
  assert.equal(con.billedSeconds, 0);
  await c.advance(5_000); await hb(svc, s.sessionId, 1);
  await c.advance(5_000); const h = await hb(svc, s.sessionId, 2, 'speaking');
  assert.equal(h.billedSeconds, 10); assert.equal(h.remainingSeconds, 1790);
  await c.advance(2_500);
  const end = await svc.stop({ accountId: A, sessionId: s.sessionId, deviceId: 'dev1' });
  assert.equal(end.billedSeconds, 12); assert.equal(end.endReason, 'hangup');
  const sum = svc.journal(s.sessionId).reduce((a, e) => a + e.ms, 0);
  assert.equal(sum, 12_500);
  assert.deepEqual([...balance.posted.values()], [{ accountId: A, sessionId: s.sessionId, seconds: 12 }]);
  assert.equal((await balance.verifiedBalance(A)).availableSeconds, 1788);
  svc.close();
});

test('doppelte Ereignisse und Wiederverbindung buchen nicht doppelt', async () => {
  const { svc, c, balance, provider } = await setup();
  const s = await start(svc);
  const again = await start(svc); // gleiche Anfrage nochmal
  assert.equal(again.sessionId, s.sessionId);
  await svc.connected({ accountId: A, sessionId: s.sessionId, deviceId: 'dev1' });
  await svc.connected({ accountId: A, sessionId: s.sessionId, deviceId: 'dev1' });
  assert.equal(provider.calls.open, 1);
  await c.advance(5_000);
  const a = await hb(svc, s.sessionId, 1);
  const dup = await hb(svc, s.sessionId, 1);
  const old = await hb(svc, s.sessionId, 0);
  assert.equal(a.billedSeconds, 5); assert.equal(dup.billedSeconds, 5); assert.equal(old.billedSeconds, 5);
  // Wiederverbindung: kurz reconnecting (zählt nicht), neue Startanfrage desselben Geräts → dieselbe Sitzung
  await hb(svc, s.sessionId, 2, 'reconnecting');
  await c.advance(8_000);
  const re = await start(svc, { clientRequestId: 'r-reconnect' });
  assert.equal(re.sessionId, s.sessionId); assert.equal(re.reservedSeconds, 1800);
  await hb(svc, s.sessionId, 3, 'listening');
  await c.advance(4_000);
  const st = await hb(svc, s.sessionId, 4, 'listening');
  assert.equal(st.billedSeconds, 9);
  const t1 = await svc.turn({ accountId: A, sessionId: s.sessionId, deviceId: 'dev1', turnId: 't1', text: 'Was ist 8+7?' });
  const t1b = await svc.turn({ accountId: A, sessionId: s.sessionId, deviceId: 'dev1', turnId: 't1', text: 'Was ist 8+7?' });
  assert.equal(provider.calls.turn, 1); assert.equal(t1b.repeated, true); assert.equal(t1b.reply, t1.reply);
  await svc.stop({ accountId: A, sessionId: s.sessionId, deviceId: 'dev1' });
  await svc.stop({ accountId: A, sessionId: s.sessionId, deviceId: 'dev1' });
  assert.equal(balance.posted.size, 1);
  assert.equal([...balance.posted.values()][0].seconds, 9);
  svc.close();
});

test('zweites Gerät bekommt keine zweite Sitzung und kann nicht buchen', async () => {
  const { svc, c } = await setup();
  const s = await start(svc);
  await svc.connected({ accountId: A, sessionId: s.sessionId, deviceId: 'dev1' });
  await assert.rejects(start(svc, { deviceId: 'dev2', clientRequestId: 'x' }), { code: 'session_active_other_device', status: 409 });
  await assert.rejects(hb(svc, s.sessionId, 1, 'listening', 'dev2'), { code: 'session_active_other_device' });
  await assert.rejects(svc.turn({ accountId: A, sessionId: s.sessionId, deviceId: 'dev2', turnId: 't', text: 'hi' }), { code: 'session_active_other_device' });
  await c.advance(3_000);
  const end = await svc.stop({ accountId: A, sessionId: s.sessionId, deviceId: 'dev1' });
  assert.equal(end.billedSeconds, 3);
  const second = await start(svc, { deviceId: 'dev2', clientRequestId: 'y' });
  assert.equal(second.reservedSeconds, 1797);
  svc.close();
});

test('Netzabbruch: nur bis zum letzten Lebenszeichen, Rest frei, Anbieter gestoppt', async () => {
  const { svc, c, balance, provider } = await setup();
  const s = await start(svc);
  await svc.connected({ accountId: A, sessionId: s.sessionId, deviceId: 'dev1' });
  await c.advance(5_000); await hb(svc, s.sessionId, 1);
  await c.advance(60_000); // kein Heartbeat mehr; Server-Timer greift
  const st = await svc.status({ accountId: A, sessionId: s.sessionId, deviceId: 'dev1' });
  assert.equal(st.state, 'ended'); assert.equal(st.endReason, 'heartbeat_timeout'); assert.equal(st.billedSeconds, 5);
  assert.equal(provider.calls.stop, 1); assert.equal(provider.calls.audioOpen.size, 0);
  assert.equal((await balance.verifiedBalance(A)).availableSeconds, 1795);
  svc.close();
});

test('Konto mit 5 Restsekunden: harter Stopp bei 0 ohne Client, kein Turn danach', async () => {
  const { svc, c, balance, provider } = await setup({ seconds: 5 });
  const s = await start(svc);
  assert.equal(s.reservedSeconds, 5);
  await svc.connected({ accountId: A, sessionId: s.sessionId, deviceId: 'dev1' });
  await c.advance(3_000);
  const h = await hb(svc, s.sessionId, 1);
  assert.equal(h.remainingSeconds, 2);
  assert.ok(h.remainingSeconds <= h.warnAtSeconds, 'Restzeit-Hinweis fällig');
  await c.advance(2_100); // Server-Timer, ohne weiteres Client-Ereignis
  assert.equal(provider.calls.stop, 1, 'KI-/Audio-Sitzung serverseitig beendet');
  assert.equal(provider.calls.audioOpen.size, 0);
  const st = await svc.status({ accountId: A, sessionId: s.sessionId, deviceId: 'dev1' });
  assert.equal(st.state, 'ended'); assert.equal(st.endReason, 'balance_exhausted');
  assert.equal(st.billedSeconds, 5); assert.equal(st.remainingSeconds, 0);
  const turnsBefore = provider.calls.turn;
  await assert.rejects(svc.turn({ accountId: A, sessionId: s.sessionId, deviceId: 'dev1', turnId: 'late', text: 'Noch eine Frage' }), { code: 'balance_exhausted', status: 402 });
  assert.equal(provider.calls.turn, turnsBefore, 'kein Anbieteraufruf nach 0');
  const after = await hb(svc, s.sessionId, 2);
  assert.equal(after.state, 'ended');
  await assert.rejects(start(svc, { clientRequestId: 'r9' }), { code: 'no_balance', status: 402 });
  assert.equal((await balance.verifiedBalance(A)).availableSeconds, 0);
  svc.close();
});

test('Turn, der über 0 hinaus läuft, wird abgebrochen und verworfen', async () => {
  const provider = createMockCallProvider({ replyDelayMs: 10_000 });
  const { svc, c } = await setup({ seconds: 5, provider });
  const s = await start(svc);
  await svc.connected({ accountId: A, sessionId: s.sessionId, deviceId: 'dev1' });
  const pending = svc.turn({ accountId: A, sessionId: s.sessionId, deviceId: 'dev1', turnId: 't', text: 'Erklär mir 18:3' });
  const check = assert.rejects(pending, { code: 'balance_exhausted' });
  await c.advance(5_100);
  await check;
  svc.close();
});

test('Pause zählt nicht, Turns sind in der Pause gesperrt', async () => {
  const { svc, c } = await setup();
  const s = await start(svc);
  await svc.connected({ accountId: A, sessionId: s.sessionId, deviceId: 'dev1' });
  await c.advance(2_000); await hb(svc, s.sessionId, 1, 'paused');
  await c.advance(10_000); const p = await hb(svc, s.sessionId, 2, 'paused');
  assert.equal(p.billedSeconds, 2); assert.equal(p.state, 'paused');
  await assert.rejects(svc.turn({ accountId: A, sessionId: s.sessionId, deviceId: 'dev1', turnId: 't', text: 'x' }), { code: 'session_not_active' });
  svc.close();
});

test('HTTP: ohne Verifier 503, ohne Freigabe 403, sonst Start/Status/Stopp', async () => {
  const bare = createLumoServer({ apiKey: '' });
  bare.listen(0, '127.0.0.1'); await once(bare, 'listening');
  const r0 = await fetch(`http://127.0.0.1:${bare.address().port}/call/session/start`, { method: 'POST', body: '{}' });
  assert.equal(r0.status, 503); assert.equal((await r0.json()).error, 'call_authorization_not_configured');
  await new Promise((r) => bare.close(r));

  const { svc } = await setup();
  let approved = false;
  const server = createLumoServer({ apiKey: '', callSessions: svc,
    authorizeCall: (t) => t === 'synthetic-parent-token' ? { parentVerified: true, accountId: A, callApproved: approved } : null });
  server.listen(0, '127.0.0.1'); await once(server, 'listening');
  const base = `http://127.0.0.1:${server.address().port}`;
  const post = (p, body, token = 'synthetic-parent-token') => fetch(base + p, { method: 'POST',
    headers: { 'content-type': 'application/json', authorization: `Bearer ${token}` }, body: JSON.stringify(body) });
  try {
    assert.equal((await post('/call/session/start', {}, 'wrong')).status, 401);
    const denied = await post('/call/session/start', { deviceId: 'dev1', clientRequestId: 'h1', audience: 'adult_synthetic' });
    assert.equal(denied.status, 403); assert.equal((await denied.json()).error, 'parent_approval_required');
    approved = true;
    const child = await post('/call/session/start', { deviceId: 'dev1', clientRequestId: 'h0', audience: 'child' });
    assert.equal(child.status, 403); assert.equal((await child.json()).error, 'child_cloud_disabled');
    const ok = await post('/call/session/start', { deviceId: 'dev1', clientRequestId: 'h1', audience: 'adult_synthetic' });
    assert.equal(ok.status, 201);
    const s = await ok.json();
    const st = await fetch(`${base}/call/session/status?sessionId=${s.sessionId}&deviceId=dev1`, { headers: { authorization: 'Bearer synthetic-parent-token' } });
    assert.equal((await st.json()).state, 'connecting');
    approved = false; // Eltern entziehen Freigabe → Heartbeat beendet
    const hbr = await post('/call/session/heartbeat', { sessionId: s.sessionId, deviceId: 'dev1', seq: 1, phase: 'listening' });
    const hbBody = await hbr.json();
    assert.equal(hbBody.state, 'ended'); assert.equal(hbBody.endReason, 'parent_revoked');
  } finally {
    await new Promise((r) => server.close(r)); svc.close();
  }
});

// Läuft, sobald Bot 1s Ledger (src/billing/ledger.js) im selben Stand liegt.
const ledgerUrl = new URL('../src/billing/ledger.js', import.meta.url);
const hasLedger = await import('node:fs').then((fs) => fs.existsSync(ledgerUrl));
test('mit Bot 1 MinuteLedger: Reservierung sichtbar, settle bucht genau, 2. Gerät gesperrt', { skip: !hasLedger && 'Bot 1 Ledger nicht im Stand' }, async () => {
  const { MinuteLedger } = await import(ledgerUrl.href);
  const c = clock();
  const ledger = new MinuteLedger(':memory:', { now: c.now });
  ledger.correct({ accountId: A, seconds: 1800, key: 'synthetic-grant-1' });
  const provider = createMockCallProvider();
  const svc = await createCallSessionService({ balance: ledger, provider, now: c.now, setTimer: c.setTimer,
    clearTimer: c.clearTimer, syntheticAdultEnabled: true });
  const s = await start(svc);
  assert.equal(ledger.balance(A).reservedSeconds, 1800);
  assert.equal(ledger.balance(A).availableSeconds, 0);
  await assert.rejects(start(svc, { deviceId: 'dev2', clientRequestId: 'z' }), { code: 'session_active_other_device' });
  await svc.connected({ accountId: A, sessionId: s.sessionId, deviceId: 'dev1' });
  await c.advance(5_000); await hb(svc, s.sessionId, 1);
  await c.advance(2_000);
  const end = await svc.stop({ accountId: A, sessionId: s.sessionId, deviceId: 'dev1' });
  assert.equal(end.billedSeconds, 7);
  await svc.stop({ accountId: A, sessionId: s.sessionId, deviceId: 'dev1' });
  const b = ledger.balance(A);
  assert.equal(b.reservedSeconds, 0); assert.equal(b.usedSeconds, 7); assert.equal(b.availableSeconds, 1793);
  svc.close(); ledger.close();
});

test('Tafel-Aktionen nur mit Validator, Sprache als Segmente mit cue, seq steigt', async () => {
  const provider = createMockCallProvider({ reply: () => ({ speech: [{ cue: 0, text: 'Schau, 8 plus 7.' }, { cue: 1, text: 'Erst die 10.' }],
    boardActions: [{ type: 'write', id: 'eq', content: { kind: 'math', text: '8 + 7 = ?' } }, { type: 'evil' }] }) });
  const withValidator = await setup({ provider, validateBoardActions: (a) => ({ actions: a.filter((x) => x.type === 'write'), issues: ['unknownType'] }) });
  let s = await start(withValidator.svc);
  await withValidator.svc.connected({ accountId: A, sessionId: s.sessionId, deviceId: 'dev1' });
  const t1 = await withValidator.svc.turn({ accountId: A, sessionId: s.sessionId, deviceId: 'dev1', turnId: 't1', text: 'Was ist 8+7?' });
  assert.deepEqual(t1.speech.map((x) => x.cue), [0, 1]);
  assert.equal(t1.boardActions.length, 1); assert.equal(t1.boardError, 'invalid_board_actions'); assert.equal(t1.seq, 1);
  const t2 = await withValidator.svc.turn({ accountId: A, sessionId: s.sessionId, deviceId: 'dev1', turnId: 't2', text: 'Und 5x4?' });
  assert.equal(t2.seq, 2);
  withValidator.svc.close();
  const hasBoardModule = await import('node:fs').then((fs) => fs.existsSync(new URL('../src/boardActions.js', import.meta.url)));
  if (!hasBoardModule) {
    const without = await setup({ provider });
    s = await start(without.svc);
    await without.svc.connected({ accountId: A, sessionId: s.sessionId, deviceId: 'dev1' });
    const t = await without.svc.turn({ accountId: A, sessionId: s.sessionId, deviceId: 'dev1', turnId: 't1', text: 'x' });
    assert.deepEqual(t.boardActions, []); assert.equal(t.boardError, 'board_validator_missing');
    without.svc.close();
  }
});
