// LUMO anrufen: serverseitige Sitzungssteuerung mit harter Zeitgrenze (Bot 2).
//
// Der Server ist allein maßgeblich für Zeit und Guthaben. Gezählt wird nur in
// aktiven Phasen einer erfolgreich verbundenen Sitzung, gemessen mit der
// Server-Uhr. Client-Zeitangaben werden nie übernommen.
//
// Speicher: node:sqlite (Node >= 22.13). Wird nur dynamisch geladen, damit der
// bestehende Proxy ohne Anrufsitzungen unverändert startet.
// Kinder-Cloudbetrieb ist fest aus, bis Alters-, Datenschutz- und
// Anbieterfreigaben nachgewiesen sind (siehe childCloudEnabled).

export const ACTIVE_PHASES = new Set(['connected', 'listening', 'thinking', 'speaking']);
export const CLIENT_PHASES = new Set([...ACTIVE_PHASES, 'paused', 'reconnecting']);
export const END_REASONS = new Set(['hangup', 'balance_exhausted', 'heartbeat_timeout',
  'connect_failed', 'parent_revoked', 'server_stop']);
const OPEN_STATES = "('connecting','connected','paused')";
const ID = /^[A-Za-z0-9_-]{1,100}$/;
const ACCOUNT = /^[A-Za-z0-9._:@-]{1,120}$/; // wie Bot 1 (MinuteLedger)

export class CallSessionError extends Error {
  constructor(status, code, message) {
    super(code);
    this.status = status;
    this.code = code;
    this.publicMessage = message;
  }
}
const fail = (status, code, message) => { throw new CallSessionError(status, code, message); };

function id(value, name = 'Kennung', re = ID) {
  if (typeof value !== 'string' || !re.test(value)) fail(400, 'invalid_request', `${name} fehlt oder ist ungültig.`);
  return value;
}

/** Mock-Anbieter für Tests: kein Netz, keine Kinderdaten, nur synthetischer Text. */
export function createMockCallProvider({ openFails = false, replyDelayMs = 0, reply } = {}) {
  const calls = { open: 0, turn: 0, stop: 0, stopped: new Set(), audioOpen: new Set() };
  return {
    calls,
    async open({ sessionId }) {
      calls.open++;
      if (openFails) throw new Error('mock_open_failed');
      const providerSessionId = 'mock_' + sessionId;
      calls.audioOpen.add(providerSessionId);
      return { providerSessionId };
    },
    async turn({ providerSessionId, text, signal }) {
      calls.turn++;
      if (calls.stopped.has(providerSessionId)) throw new Error('provider_stopped');
      if (replyDelayMs) {
        await new Promise((resolve, reject) => {
          const t = setTimeout(resolve, replyDelayMs);
          signal?.addEventListener('abort', () => { clearTimeout(t); reject(new Error('aborted')); }, { once: true });
        });
      }
      return reply ? reply(text) : { reply: `Synthetische Antwort auf: ${String(text).slice(0, 80)}`, boardActions: [] };
    },
    async stop({ providerSessionId }) {
      calls.stop++;
      calls.stopped.add(providerSessionId);
      calls.audioOpen.delete(providerSessionId);
    },
  };
}

/** Test-Ledger mit Bot 1s Interface (verifiedBalance/postUsage), In-Memory. */
export function createMemoryBalanceLedger(initial = {}) {
  const available = new Map(Object.entries(initial));
  const posted = new Map();
  return {
    posted,
    async verifiedBalance(accountId) {
      if (!available.has(accountId)) return { accountId, availableSeconds: 0, verified: true };
      return { accountId, availableSeconds: available.get(accountId), verified: true };
    },
    async postUsage({ accountId, sessionId, seconds, idempotencyKey }) {
      if (posted.has(idempotencyKey)) {
        const old = posted.get(idempotencyKey);
        if (old.seconds !== seconds || old.accountId !== accountId) throw new Error('conflicting_usage');
        return { availableSeconds: available.get(accountId) ?? 0 };
      }
      posted.set(idempotencyKey, { accountId, sessionId, seconds });
      available.set(accountId, Math.max(0, (available.get(accountId) ?? 0) - seconds));
      return { availableSeconds: available.get(accountId) };
    },
  };
}

export async function createCallSessionService({
  dbPath = ':memory:',
  balance,
  provider,
  now = () => Date.now(),
  setTimer = (fn, ms) => { const t = setTimeout(fn, ms); t.unref?.(); return t; },
  clearTimer = (t) => clearTimeout(t),
  heartbeatTimeoutMs = 20_000,
  maxSessionSeconds = 3600,
  warnAtSeconds = 60,
  childCloudEnabled = false,
  syntheticAdultEnabled = false,
  foxVoiceOptions = null,
  // Bot 3: validateBoardActions(actions) → {actions, issues}. Ohne Validator
  // werden keine Tafel-Aktionen ausgeliefert (fail-closed).
  validateBoardActions = null,
} = {}) {
  if (typeof validateBoardActions !== 'function') {
    try {
      ({ validateBoardActions } = await import('./boardActions.js'));
    } catch (_) {
      validateBoardActions = null;
    }
  }
  if (!balance || typeof balance.verifiedBalance !== 'function' || typeof balance.postUsage !== 'function') {
    throw new Error('balance ledger missing');
  }
  if (!provider || typeof provider.open !== 'function') throw new Error('call provider missing');
  const foxProof = Symbol('verified adult session speech');
  let foxVoice;
  if (foxVoiceOptions != null) {
    if (!syntheticAdultEnabled || childCloudEnabled) throw new Error('fox_voice_adult_only');
    const {createOriginalFoxVoice} = await import('./originalFoxVoice.js');
    foxVoice = createOriginalFoxVoice({
      ...foxVoiceOptions, enabled: true, output: 'wav',
      authorizePlayback(proof, {turnId, cue}) {
        if (proof?.[foxProof] !== true || proof.turnId !== turnId || proof.cue !== cue ||
            speechTurns.get(proof.sessionId)?.turnId !== turnId) return null;
        return {parentVerified: true, adultTesterVerified: true,
          speechConsentVerified: true, text: proof.text};
      },
    });
  }
  const { DatabaseSync } = await import('node:sqlite');
  const db = new DatabaseSync(dbPath);
  db.exec(`
    PRAGMA busy_timeout=3000;
    CREATE TABLE IF NOT EXISTS call_session(
      id TEXT PRIMARY KEY, account TEXT NOT NULL, device TEXT NOT NULL,
      client_request TEXT NOT NULL, audience TEXT NOT NULL,
      state TEXT NOT NULL, phase TEXT NOT NULL,
      reserved_s INTEGER NOT NULL, accrued_ms INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL, connected_at INTEGER, last_accrual_at INTEGER,
      last_heartbeat_at INTEGER, last_seq INTEGER NOT NULL DEFAULT -1,
      provider_session TEXT, ended_at INTEGER, end_reason TEXT,
      billed_s INTEGER, posted INTEGER NOT NULL DEFAULT 0,
      provider_stopped INTEGER NOT NULL DEFAULT 0, reservation TEXT
    );
    CREATE UNIQUE INDEX IF NOT EXISTS one_open_session_per_account
      ON call_session(account) WHERE state IN ${OPEN_STATES};
    CREATE UNIQUE INDEX IF NOT EXISTS start_request ON call_session(account, client_request);
    CREATE TABLE IF NOT EXISTS call_accrual(
      session TEXT NOT NULL, at INTEGER NOT NULL, ms INTEGER NOT NULL, source TEXT NOT NULL
    );
    CREATE TABLE IF NOT EXISTS call_turn(
      session TEXT NOT NULL, turn TEXT NOT NULL, result TEXT, PRIMARY KEY(session, turn)
    );
  `);
  // Bot 1s MinuteLedger: Reservierung liegt dann auch im Ledger (reservedSeconds
  // sichtbar, zweite Reservierung je Konto gesperrt) und wird per settle gebucht.
  const ledgerReservations = typeof balance.reserve === 'function' && typeof balance.settle === 'function';
  const timers = new Map();
  const inflight = new Map(); // sessionId -> Set<AbortController>
  let sessionCounter = 0;
  // Only latest accepted adult turn; audio stays in memory for at most 30 s.
  // Eviction also removes access on pause, generation change, end and close.
  const speechTurns = new Map();
  const audioCacheMs = 30_000;

  function forgetSpeech(sessionId) {
    const turn = speechTurns.get(sessionId);
    if (!turn) return;
    speechTurns.delete(sessionId);
    for (const cue of turn.cues.values()) {
      cue.controller.abort();
      if (cue.timer != null) clearTimer(cue.timer);
      cue.audio = null;
    }
  }

  function allowSpeech(row) {
    if (row.audience !== 'adult_synthetic') fail(403, 'speech_approval_required', 'Sprachausgabe nicht freigegeben.');
    if (row.state === 'ended') {
      if (row.end_reason === 'balance_exhausted') fail(402, 'balance_exhausted', 'Die Nachhilfezeit ist aufgebraucht.');
      fail(410, 'session_ended', 'Das Gespräch ist schon beendet.');
    }
    if (row.state !== 'connected') fail(409, 'session_not_active', 'Das Gespräch ist pausiert.');
  }
  function waitForAudio(record, signal) {
    return new Promise((resolve, reject) => {
      const cleanup = () => signal?.removeEventListener('abort', cancel);
      const cancel = () => { cleanup(); reject(new DOMException('Aborted', 'AbortError')); };
      signal?.addEventListener('abort', cancel, {once: true});
      if (signal?.aborted) cancel();
      record.promise.then(value => { cleanup(); resolve(value); }, error => { cleanup(); reject(error); });
    });
  }

  function atomic(fn) {
    db.exec('BEGIN IMMEDIATE');
    try { const r = fn(); db.exec('COMMIT'); return r; } catch (e) { db.exec('ROLLBACK'); throw e; }
  }
  const get = (sessionId) => db.prepare('SELECT * FROM call_session WHERE id=?').get(sessionId);
  function openFor(account) {
    return db.prepare(`SELECT * FROM call_session WHERE account=? AND state IN ${OPEN_STATES}`).get(account);
  }
  function billedSeconds(row) {
    if (row.billed_s != null) return row.billed_s;
    return Math.min(row.reserved_s, Math.floor(row.accrued_ms / 1000));
  }
  function status(row) {
    const billed = billedSeconds(row);
    return {
      sessionId: row.id, state: row.state, phase: row.phase,
      reservedSeconds: row.reserved_s, billedSeconds: billed,
      remainingSeconds: row.state === 'ended' ? 0 : Math.max(0, row.reserved_s - billed),
      warnAtSeconds, endReason: row.end_reason ?? null,
      serverTime: new Date(now()).toISOString(),
    };
  }
  // Rechnet die Zeit seit der letzten Anrechnung an, gedeckelt auf die
  // Reservierung und – bei Netzverlust – auf den letzten Heartbeat.
  function accrue(row, at, source) {
    if (row.state !== 'connected' || row.last_accrual_at == null) return row;
    const until = Math.min(at, row.last_heartbeat_at + heartbeatTimeoutMs);
    let ms = Math.max(0, until - row.last_accrual_at);
    ms = Math.min(ms, row.reserved_s * 1000 - row.accrued_ms);
    if (ms > 0) {
      db.prepare('INSERT INTO call_accrual VALUES(?,?,?,?)').run(row.id, at, ms, source);
    }
    db.prepare('UPDATE call_session SET accrued_ms=accrued_ms+?, last_accrual_at=? WHERE id=?')
      .run(ms, Math.max(row.last_accrual_at, until), row.id);
    return get(row.id);
  }
  function finalize(row, reason, at) {
    if (row.state === 'ended') return row;
    // Bei Netzverlust nur bis zum letzten Lebenszeichen, sonst bis jetzt.
    row = accrue(row, reason === 'heartbeat_timeout' ? row.last_heartbeat_at ?? at : at, 'end:' + reason);
    const billed = row.connected_at == null ? 0 : Math.min(row.reserved_s, Math.floor(row.accrued_ms / 1000));
    db.prepare(`UPDATE call_session SET state='ended', phase='ended', ended_at=?, end_reason=?,
      billed_s=?, last_accrual_at=NULL WHERE id=?`).run(at, reason, billed, row.id);
    return get(row.id);
  }
  function exhaustedOrExpired(row, at) {
    if (row.state === 'ended') return row;
    if (row.state !== 'ended' && row.last_heartbeat_at != null && at - row.last_heartbeat_at > heartbeatTimeoutMs) {
      return finalize(row, 'heartbeat_timeout', at);
    }
    if (row.state === 'connecting' && at - row.created_at > heartbeatTimeoutMs) {
      return finalize(row, 'connect_failed', at);
    }
    row = accrue(row, at, 'check');
    if (row.connected_at != null && row.accrued_ms >= row.reserved_s * 1000) {
      return finalize(row, 'balance_exhausted', at);
    }
    return row;
  }
  // Nach jedem Ende: Anbieter stoppen, laufende Turns abbrechen, einmalig buchen.
  async function afterEnd(row) {
    if (row.state !== 'ended') return row;
    clearTimer(timers.get(row.id)); timers.delete(row.id);
    forgetSpeech(row.id);
    for (const c of inflight.get(row.id) ?? []) c.abort();
    inflight.delete(row.id);
    if (row.provider_session && provider.stop && !row.provider_stopped) {
      db.prepare('UPDATE call_session SET provider_stopped=1 WHERE id=?').run(row.id);
      try { await provider.stop({ providerSessionId: row.provider_session, reason: row.end_reason }); } catch (_) { /* nie Details loggen */ }
    }
    if (!row.posted && row.reservation) {
      await balance.settle({ reservationId: row.reservation, usedSeconds: row.billed_s,
        idempotencyKey: 'call:' + row.id });
      db.prepare('UPDATE call_session SET posted=1 WHERE id=?').run(row.id);
    } else if (!row.posted) {
      if (row.billed_s > 0) {
        await balance.postUsage({ accountId: row.account, sessionId: row.id, seconds: row.billed_s,
          idempotencyKey: 'call:' + row.id });
      }
      db.prepare('UPDATE call_session SET posted=1 WHERE id=?').run(row.id);
    }
    return get(row.id);
  }
  function schedule(row) {
    clearTimer(timers.get(row.id)); timers.delete(row.id);
    if (row.state !== 'connected' && row.state !== 'connecting' && row.state !== 'paused') return;
    let ms = heartbeatTimeoutMs + 1;
    if (row.state === 'connected') ms = Math.min(ms, Math.max(0, row.reserved_s * 1000 - row.accrued_ms));
    timers.set(row.id, setTimer(() => { sweep(row.id).catch(() => {}); }, ms + 1));
  }
  async function sweep(sessionId) {
    const at = now();
    let row = get(sessionId);
    if (!row) return null;
    row = atomic(() => exhaustedOrExpired(get(sessionId), at));
    if (row.reservation && row.state !== 'ended' && typeof balance.checkpoint === 'function') {
      try { await balance.checkpoint({ reservationId: row.reservation, usedSeconds: billedSeconds(row) }); } catch (_) { /* nächster Versuch beim nächsten Ereignis */ }
    }
    row = await afterEnd(row);
    schedule(row);
    return row;
  }
  function owned(sessionId, accountId, deviceId) {
    const row = get(id(sessionId, 'Sitzung'));
    if (!row || row.account !== accountId) fail(404, 'session_not_found', 'Dieses Gespräch gibt es nicht.');
    if (row.device !== deviceId) fail(409, 'session_active_other_device', 'Das Gespräch läuft auf einem anderen Gerät.');
    return row;
  }
  async function current(sessionId, accountId, deviceId) {
    owned(sessionId, accountId, deviceId);
    return sweep(sessionId);
  }

  // Diese SQLite-Datei hat genau einen Dienstprozess als Eigentümer.
  // Nach dessen Neustart gibt es keine laufenden Timer oder Medienverbindungen
  // mehr. Nur bereits im Journal erfasste Sekunden zählen, nicht die Ausfallzeit.
  try {
    const pending = atomic(() => {
      const open = db.prepare(`SELECT * FROM call_session WHERE state IN ${OPEN_STATES}`).all();
      const endedAt = now();
      for (const row of open) {
        db.prepare(`UPDATE call_session SET state='ended', phase='ended', ended_at=?,
          end_reason='server_stop', billed_s=?, last_accrual_at=NULL WHERE id=?`)
          .run(endedAt, billedSeconds(row), row.id);
      }
      return db.prepare(`SELECT * FROM call_session WHERE state='ended' AND
        (posted=0 OR (provider_session IS NOT NULL AND provider_stopped=0))`).all();
    });
    for (const row of pending) await afterEnd(row);
  } catch (error) {
    db.close();
    throw error;
  }

  return {
    async start({ accountId, deviceId, clientRequestId, audience, maxSeconds, exactStartRequest = false }) {
      id(accountId, 'Konto', ACCOUNT); id(deviceId, 'Gerät'); id(clientRequestId, 'Anfrage');
      if (audience === 'child' && !childCloudEnabled) {
        fail(403, 'child_cloud_disabled', 'Der Cloud-Anruf für Kinder ist noch nicht freigegeben. Die Offline-Tafel bleibt verfügbar.');
      }
      if (audience === 'adult_synthetic' && !syntheticAdultEnabled) {
        fail(403, 'child_cloud_disabled', 'Der synthetische Erwachsenentest ist hier nicht eingeschaltet.');
      }
      if (audience !== 'child' && audience !== 'adult_synthetic') fail(400, 'invalid_request', 'Zielgruppe fehlt.');
      const existing = openFor(accountId);
      if (existing) {
        const row = await sweep(existing.id);
        if (row.state !== 'ended') {
          if (row.device !== deviceId) fail(409, 'session_active_other_device', 'LUMO telefoniert gerade auf einem anderen Gerät.');
          if (exactStartRequest && row.client_request !== clientRequestId) {
            fail(409, 'session_active_other_device', 'Es läuft bereits ein anderes LUMO-Gespräch.');
          }
          return status(row); // Wiederverbindung desselben Geräts: dieselbe Sitzung, keine neue Reservierung.
        }
      }
      const repeat = db.prepare('SELECT * FROM call_session WHERE account=? AND client_request=?').get(accountId, clientRequestId);
      if (repeat) return status(await sweep(repeat.id));
      // Frisch beim Start lesen (Bot 1); nie einen zwischengespeicherten Wert.
      let verified;
      try { verified = await balance.verifiedBalance(accountId); } catch (_) {
        fail(503, 'balance_unverified', 'Das Minutenkonto konnte gerade nicht geprüft werden.');
      }
      if (!verified || verified.verified !== true || !Number.isSafeInteger(verified.availableSeconds)) {
        fail(503, 'balance_unverified', 'Das Minutenkonto ist nicht bestätigt.');
      }
      const cap = Number.isSafeInteger(maxSeconds) && maxSeconds > 0 ? Math.min(maxSeconds, maxSessionSeconds) : maxSessionSeconds;
      const at = now();
      const sid = `cs_${at.toString(36)}_${(++sessionCounter).toString(36)}_${Math.random().toString(36).slice(2, 8)}`;
      let reservedSeconds = Math.min(verified.availableSeconds, cap);
      let reservationId = null;
      if (reservedSeconds <= 0) fail(402, 'no_balance', 'Im Minutenkonto sind keine Nachhilfeminuten verfügbar.');
      if (ledgerReservations) {
        try {
          const r = await balance.reserve({ accountId, sessionId: sid, requestedSeconds: reservedSeconds,
            idempotencyKey: `start:${accountId}:${clientRequestId}`.slice(0, 160) });
          reservationId = r.reservationId;
          reservedSeconds = r.grantedSeconds;
        } catch (e) {
          if (e?.code === 'reservation_conflict') fail(409, 'session_active_other_device', 'LUMO telefoniert gerade auf einem anderen Gerät.');
          if (e?.code === 'insufficient_balance') fail(402, 'no_balance', 'Im Minutenkonto sind keine Nachhilfeminuten verfügbar.');
          fail(503, 'balance_unverified', 'Das Minutenkonto konnte gerade nicht geprüft werden.');
        }
      }
      let row;
      try {
        row = atomic(() => {
          if (openFor(accountId)) fail(409, 'session_active_other_device', 'LUMO telefoniert gerade auf einem anderen Gerät.');
          db.prepare(`INSERT INTO call_session(id,account,device,client_request,audience,state,phase,reserved_s,created_at,reservation)
            VALUES(?,?,?,?,?,'connecting','connecting',?,?,?)`).run(sid, accountId, deviceId, clientRequestId, audience, reservedSeconds, at, reservationId);
          return get(sid);
        });
      } catch (e) {
        if (reservationId) await balance.settle({ reservationId, usedSeconds: 0 });
        throw e;
      }
      schedule(row);
      return status(row);
    },

    async connected({ accountId, sessionId, deviceId }) {
      let row = await current(sessionId, accountId, deviceId);
      if (row.state === 'ended') fail(410, 'session_ended', 'Das Gespräch ist schon beendet.');
      if (row.connected_at != null) return status(row); // wiederholtes Ereignis: keine neue Zählung
      let providerSessionId;
      try {
        ({ providerSessionId } = await provider.open({ sessionId: row.id, audience: row.audience }));
      } catch (_) {
        row = atomic(() => finalize(get(row.id), 'connect_failed', now()));
        await afterEnd(row);
        fail(502, 'connect_failed', 'LUMO konnte gerade nicht verbunden werden. Es wurde nichts abgebucht.');
      }
      const at = now();
      row = atomic(() => {
        const r = get(row.id);
        if (r.state === 'ended') return r;
        db.prepare(`UPDATE call_session SET state='connected', phase='connected', connected_at=?,
          last_accrual_at=?, last_heartbeat_at=?, provider_session=? WHERE id=?`)
          .run(at, at, at, providerSessionId, r.id);
        return get(r.id);
      });
      if (row.state === 'ended') {
        await provider.stop?.({ providerSessionId, reason: row.end_reason });
        fail(410, 'session_ended', 'Das Gespräch ist schon beendet.');
      }
      schedule(row);
      return status(row);
    },

    async fail({ accountId, sessionId, deviceId }) {
      owned(sessionId, accountId, deviceId);
      let row = atomic(() => {
        const r = get(sessionId);
        return r.connected_at == null ? finalize(r, 'connect_failed', now()) : r;
      });
      row = await afterEnd(row);
      return status(row);
    },

    async heartbeat({ accountId, sessionId, deviceId, seq, phase }) {
      owned(sessionId, accountId, deviceId);
      if (!Number.isSafeInteger(seq) || seq < 0 || !CLIENT_PHASES.has(phase)) fail(400, 'invalid_request', 'Ungültiges Lebenszeichen.');
      let row = await sweep(sessionId);
      if (row.state === 'ended') return status(row);
      if (row.connected_at == null) return status(row);
      const at = now();
      row = atomic(() => {
        let r = exhaustedOrExpired(get(sessionId), at);
        if (r.state === 'ended' || seq <= r.last_seq) return r; // altes/doppeltes Ereignis
        const active = ACTIVE_PHASES.has(phase);
        db.prepare(`UPDATE call_session SET last_seq=?, last_heartbeat_at=?, phase=?, state=?,
          last_accrual_at=? WHERE id=?`).run(seq, at, phase, active ? 'connected' : 'paused',
          active ? (r.last_accrual_at ?? at) : null, r.id);
        return get(r.id);
      });
      row = await afterEnd(row);
      if (row.state === 'paused') forgetSpeech(row.id);
      schedule(row);
      return status(row);
    },

    async turn({ accountId, sessionId, deviceId, turnId, text, context }) {
      owned(sessionId, accountId, deviceId);
      id(turnId, 'Turn');
      if (typeof text !== 'string' || !text.trim() || text.length > 900) fail(400, 'invalid_request', 'Die Frage fehlt oder ist zu lang.');
      const cached = db.prepare('SELECT result FROM call_turn WHERE session=? AND turn=?').get(sessionId, turnId);
      if (cached?.result) return { ...JSON.parse(cached.result), status: status(await sweep(sessionId)), turnId, repeated: true };
      let row = await sweep(sessionId);
      if (row.state === 'ended') {
        if (row.end_reason === 'balance_exhausted') fail(402, 'balance_exhausted', 'Die Nachhilfezeit ist aufgebraucht.');
        fail(410, 'session_ended', 'Das Gespräch ist schon beendet.');
      }
      if (row.state !== 'connected') fail(409, 'session_not_active', 'Das Gespräch ist pausiert.');
      forgetSpeech(row.id);
      const controller = new AbortController();
      if (!inflight.has(row.id)) inflight.set(row.id, new Set());
      inflight.get(row.id).add(controller);
      const endedFail = (r) => {
        if (r.end_reason === 'balance_exhausted') fail(402, 'balance_exhausted', 'Die Nachhilfezeit ist aufgebraucht.');
        fail(410, 'session_ended', 'Das Gespräch ist schon beendet.');
      };
      let result;
      try {
        const fresh = get(row.id);
        if (fresh.state === 'ended') endedFail(fresh);
        result = await provider.turn({ providerSessionId: row.provider_session, text: text.trim(), context, signal: controller.signal });
      } catch (error) {
        if (error instanceof CallSessionError) throw error;
        if (controller.signal.aborted || get(row.id).state === 'ended') {
          const r = get(row.id);
          if (r.end_reason === 'balance_exhausted') fail(402, 'balance_exhausted', 'Die Nachhilfezeit ist aufgebraucht.');
          fail(410, 'session_ended', 'Das Gespräch ist schon beendet.');
        }
        fail(502, 'provider_unavailable', 'LUMO kann gerade nicht antworten.');
      } finally {
        inflight.get(row.id)?.delete(controller);
      }
      row = await sweep(row.id);
      if (row.state === 'ended' || controller.signal.aborted) {
        // Antwort nach dem Ende wird verworfen: kein Turn, kein Audio nach 0.
        if (row.end_reason === 'balance_exhausted') fail(402, 'balance_exhausted', 'Die Nachhilfezeit ist aufgebraucht.');
        fail(410, 'session_ended', 'Das Gespräch ist schon beendet.');
      }
      const raw = Array.isArray(result?.boardActions) ? result.boardActions : [];
      let boardActions = [];
      let boardError;
      if (raw.length && typeof validateBoardActions !== 'function') {
        boardError = 'board_validator_missing';
      } else if (raw.length) {
        try {
          const board = validateBoardActions(raw);
          boardActions = Array.isArray(board?.actions) ? board.actions : [];
          if (board?.ok === false || (Array.isArray(board?.issues) && board.issues.length)) boardError = 'invalid_board_actions';
        } catch (_) {
          boardError = 'invalid_board_actions';
        }
      }
      // Sprache als Segmente [{cue, text}] (Bot 3 synchronisiert die Tafel per cue).
      const speech = (Array.isArray(result?.speech) ? result.speech : [{ cue: 0, text: result?.reply ?? '' }])
        .filter((seg) => seg && typeof seg.text === 'string' && seg.text.trim())
        .slice(0, 16)
        .map((seg, i) => ({ cue: Number.isSafeInteger(seg.cue) && seg.cue >= 0 && seg.cue <= 15 ? seg.cue : i,
          text: seg.text.trim().slice(0, 300) }));
      const seq = Number(db.prepare('SELECT count(*) n FROM call_turn WHERE session=?').get(row.id).n) + 1;
      const payload = { reply: speech.map((seg) => seg.text).join(' ').slice(0, 1200), speech, seq, boardActions,
        ...(boardError ? { boardError } : {}) };
      const written = db.prepare('INSERT OR IGNORE INTO call_turn VALUES(?,?,?)').run(row.id, turnId, JSON.stringify(payload));
      if (foxVoice && written.changes === 1 && row.state === 'connected' &&
          row.audience === 'adult_synthetic' && !boardError) {
        forgetSpeech(row.id);
        speechTurns.set(row.id, {turnId, lines: speech, cues: new Map()});
      }
      return { ...payload, status: status(row), turnId };
    },

    get speechEnabled() { return Boolean(foxVoice); },

    revokeSpeech({accountId, sessionId, deviceId}) {
      owned(sessionId, accountId, deviceId);
      forgetSpeech(sessionId);
    },

    async speech({accountId, sessionId, deviceId, turnId, cue, identity, signal}) {
      if (!foxVoice) fail(503, 'speech_not_configured', 'Sprachausgabe nicht verfügbar.');
      if (identity?.accountId !== accountId || identity.parentVerified !== true ||
          identity.adultTesterVerified !== true || identity.callApproved !== true ||
          identity.speechConsentVerified !== true) {
        fail(403, 'speech_approval_required', 'Sprachausgabe nicht freigegeben.');
      }
      id(turnId, 'Turn');
      if (!Number.isInteger(cue) || cue < 0 || cue > 7) fail(400, 'invalid_request', 'Ungültiger Sprachabschnitt.');
      allowSpeech(await current(sessionId, accountId, deviceId));
      if (signal?.aborted) throw new DOMException('Aborted', 'AbortError');
      const turn = speechTurns.get(sessionId);
      const lines = turn?.turnId === turnId ? turn.lines.filter(s => s.cue === cue) : [];
      if (lines.length !== 1) fail(404, 'speech_cue_not_available', 'Sprachabschnitt nicht verfügbar.');
      let record = turn.cues.get(cue);
      if (!record) {
        const controller = new AbortController();
        const auth = { [foxProof]: true, sessionId, turnId, cue, text: lines[0].text };
        record = { controller, readers: 0, pending: true, audio: null, timer: null, expires: 0 };
        turn.cues.set(cue, record);
        record.promise = foxVoice.speak({authorization: auth, turnId, cue, signal: controller.signal})
          .then(result => {
            if (controller.signal.aborted || speechTurns.get(sessionId) !== turn || !result) return;
            record.audio = result;
            record.expires = now() + audioCacheMs;
            record.timer = setTimer(() => { record.audio = null; record.timer = null; }, audioCacheMs);
          }).catch(() => { /* no errors or provider data in logs */ })
          .finally(() => { record.pending = false; });
      }
      record.readers++;
      try {
        await waitForAudio(record, signal);
      } finally {
        if (--record.readers === 0 && record.pending) record.controller.abort();
      }
      async function assertCurrent() {
        allowSpeech(await current(sessionId, accountId, deviceId));
        if (signal?.aborted) throw new DOMException('Aborted', 'AbortError');
        if (speechTurns.get(sessionId) !== turn) fail(404, 'speech_cue_not_available', 'Sprachabschnitt nicht verfügbar.');
        if (!record.audio || record.expires <= now()) fail(502, 'speech_unavailable', 'LUMOs Stimme ist gerade nicht verfügbar.');
      }
      await assertCurrent();
      return {...record.audio, assertCurrent};
    },

    async stop({ accountId, sessionId, deviceId, reason = 'hangup' }) {
      owned(sessionId, accountId, deviceId);
      const r = END_REASONS.has(reason) && ['hangup', 'parent_revoked'].includes(reason) ? reason : 'hangup';
      let row = atomic(() => {
        const at = now();
        const cur = exhaustedOrExpired(get(sessionId), at);
        return finalize(cur, r, at);
      });
      row = await afterEnd(row);
      return status(row);
    },

    async status({ accountId, sessionId, deviceId }) {
      return status(await current(sessionId, accountId, deviceId));
    },

    /** Nur für Prüfungen: Buchungsjournal einer Sitzung (nachprüfbar). */
    journal(sessionId) {
      return db.prepare('SELECT at, ms, source FROM call_accrual WHERE session=? ORDER BY rowid').all(sessionId);
    },
    sweep,
    close() {
      for (const t of timers.values()) clearTimer(t);
      timers.clear();
      for (const sessionId of speechTurns.keys()) forgetSpeech(sessionId);
      db.close();
    },
  };
}
