// Dauerhaftes Minutenkonto je verifiziertem Elternkonto (SQLite, node:sqlite,
// Node >= 22.13). Alle Buchungen laufen in BEGIN IMMEDIATE-Transaktionen und
// sind über eindeutige Schlüssel idempotent. Es werden KEINE Kauftoken und
// keine Order-IDs gespeichert, nur deren SHA-256.
import { DatabaseSync } from 'node:sqlite';
import { createHash, randomUUID } from 'node:crypto';

export class LedgerError extends Error {
  constructor(code, status = 400) { super(code); this.code = code; this.status = status; }
}

export function sha256Hex(value) {
  return createHash('sha256').update(String(value), 'utf8').digest('hex');
}

const ACCOUNT_RE = /^[A-Za-z0-9._:@-]{1,120}$/;
const KEY_RE = /^[A-Za-z0-9._:@-]{1,200}$/;

function checkAccount(accountId) {
  if (typeof accountId !== 'string' || !ACCOUNT_RE.test(accountId)) throw new LedgerError('invalid_account');
  return accountId;
}
function checkKey(key) {
  if (typeof key !== 'string' || !KEY_RE.test(key)) throw new LedgerError('invalid_idempotency_key');
  return key;
}
function checkSeconds(seconds, { allowZero = true } = {}) {
  if (!Number.isSafeInteger(seconds) || seconds < 0 || (!allowZero && seconds === 0) || seconds > 10 * 3600 * 100)
    throw new LedgerError('invalid_seconds');
  return seconds;
}

export class MinuteLedger {
  #db;
  #now;
  constructor(path, { now = () => Date.now() } = {}) {
    this.#now = now;
    this.#db = new DatabaseSync(path);
    this.#db.exec(`
      PRAGMA busy_timeout=5000;
      PRAGMA journal_mode=WAL;
      CREATE TABLE IF NOT EXISTS purchase(
        token_hash TEXT PRIMARY KEY,
        account TEXT NOT NULL,
        product_id TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        seconds INTEGER NOT NULL,
        state TEXT NOT NULL CHECK(state IN ('credited_unconsumed','consumed','voided')),
        credited_at INTEGER NOT NULL,
        consumed_at INTEGER,
        voided_at INTEGER
      );
      CREATE TABLE IF NOT EXISTS entry(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        ref TEXT NOT NULL UNIQUE,
        account TEXT NOT NULL,
        kind TEXT NOT NULL CHECK(kind IN ('purchase','usage','refund','correction')),
        seconds INTEGER NOT NULL,
        product_id TEXT,
        reason TEXT NOT NULL,
        at INTEGER NOT NULL
      );
      CREATE INDEX IF NOT EXISTS entry_account ON entry(account, id);
      CREATE TABLE IF NOT EXISTS reservation(
        id TEXT PRIMARY KEY,
        key TEXT NOT NULL UNIQUE,
        account TEXT NOT NULL,
        session_id TEXT NOT NULL,
        granted INTEGER NOT NULL,
        used INTEGER NOT NULL DEFAULT 0,
        state TEXT NOT NULL CHECK(state IN ('open','settled')),
        created_at INTEGER NOT NULL,
        expires_at INTEGER NOT NULL
      );
      CREATE UNIQUE INDEX IF NOT EXISTS one_open_reservation ON reservation(account) WHERE state='open';
      CREATE TABLE IF NOT EXISTS meta(k TEXT PRIMARY KEY, v TEXT NOT NULL);
    `);
  }

  close() { this.#db.close(); }

  #atomic(fn) {
    this.#db.exec('BEGIN IMMEDIATE');
    try {
      const result = fn();
      this.#db.exec('COMMIT');
      return result;
    } catch (error) {
      try { this.#db.exec('ROLLBACK'); } catch (_) { /* already rolled back */ }
      throw error;
    }
  }

  #totals(account) {
    const rows = this.#db.prepare(
      'SELECT kind, coalesce(sum(seconds),0) s FROM entry WHERE account=? GROUP BY kind').all(account);
    const t = { purchase: 0, usage: 0, refund: 0, correction: 0 };
    for (const r of rows) t[r.kind] = Number(r.s);
    const reserved = Number(this.#db.prepare(
      "SELECT coalesce(sum(granted),0) s FROM reservation WHERE account=? AND state='open'").get(account).s);
    const net = t.purchase + t.usage + t.refund + t.correction; // usage/refund are negative
    return {
      purchasedSeconds: t.purchase,
      usedSeconds: -t.usage,
      refundedSeconds: -t.refund,
      correctionSeconds: t.correction,
      reservedSeconds: reserved,
      netSeconds: net,
    };
  }

  /** VerifiedBalance (JSON siehe SCHNITTSTELLEN.md, Abschnitt Bot 1). */
  balance(accountId) {
    const account = checkAccount(accountId);
    const t = this.#totals(account);
    return {
      accountVerified: true,
      availableSeconds: Math.max(0, t.netSeconds - t.reservedSeconds),
      reservedSeconds: t.reservedSeconds,
      purchasedSeconds: t.purchasedSeconds,
      usedSeconds: t.usedSeconds,
      refundedSeconds: t.refundedSeconds,
      correctionSeconds: t.correctionSeconds,
      debtSeconds: Math.max(0, -t.netSeconds),
      asOf: new Date(this.#now()).toISOString(),
      source: 'server',
    };
  }

  /** Bot-2-Schnittstelle (Vorschlag Bot 2 übernommen). */
  verifiedBalance(accountId) {
    const b = this.balance(accountId);
    return { accountId, verified: true, ...b };
  }

  history(accountId, limit = 50) {
    const account = checkAccount(accountId);
    const n = Math.max(1, Math.min(200, Number.isSafeInteger(limit) ? limit : 50));
    return this.#db.prepare(
      'SELECT id, kind, seconds, product_id, reason, at FROM entry WHERE account=? ORDER BY id DESC LIMIT ?')
      .all(account, n)
      .map((r) => ({
        id: Number(r.id), kind: r.kind, seconds: Number(r.seconds), productId: r.product_id ?? null,
        reason: r.reason, at: new Date(Number(r.at)).toISOString(),
      }));
  }

  purchaseState(tokenHash) {
    return this.#db.prepare('SELECT account, product_id, quantity, seconds, state FROM purchase WHERE token_hash=?')
      .get(tokenHash) ?? null;
  }

  /**
   * Einmalige Gutschrift eines VERIFIZIERTEN Kaufs (Aufrufer hat Play geprüft).
   * Gleicher tokenHash → keine zweite Gutschrift ('already_credited').
   */
  creditPurchase({ accountId, tokenHash, productId, quantity, secondsPerUnit }) {
    const account = checkAccount(accountId);
    if (!/^[0-9a-f]{64}$/.test(tokenHash)) throw new LedgerError('invalid_token_hash');
    if (!Number.isSafeInteger(quantity) || quantity < 1 || quantity > 10) throw new LedgerError('invalid_quantity', 422);
    checkSeconds(secondsPerUnit, { allowZero: false });
    const seconds = quantity * secondsPerUnit;
    return this.#atomic(() => {
      const old = this.purchaseState(tokenHash);
      if (old) {
        if (old.account !== account) throw new LedgerError('purchase_owned_by_other_account', 409);
        return { result: 'already_credited', creditedSeconds: 0, state: old.state };
      }
      const at = this.#now();
      this.#db.prepare(`INSERT INTO purchase(token_hash, account, product_id, quantity, seconds, state, credited_at)
        VALUES(?,?,?,?,?,'credited_unconsumed',?)`).run(tokenHash, account, productId, quantity, seconds, at);
      this.#db.prepare(`INSERT INTO entry(ref, account, kind, seconds, product_id, reason, at)
        VALUES(?,?,'purchase',?,?,'play_verified',?)`).run('purchase:' + tokenHash, account, seconds, productId, at);
      return { result: 'credited', creditedSeconds: seconds, state: 'credited_unconsumed' };
    });
  }

  markConsumed(tokenHash) {
    return this.#atomic(() => {
      const r = this.#db.prepare(
        "UPDATE purchase SET state='consumed', consumed_at=? WHERE token_hash=? AND state='credited_unconsumed'")
        .run(this.#now(), tokenHash);
      return Number(r.changes) === 1;
    });
  }

  unconsumedCount() {
    return Number(this.#db.prepare("SELECT count(*) n FROM purchase WHERE state='credited_unconsumed'").get().n);
  }

  /** Rückerstattung/Chargeback aus voidedpurchases: einmalig je Token-Hash. */
  voidPurchase({ tokenHash, voidedQuantity = null }) {
    return this.#atomic(() => {
      const p = this.purchaseState(tokenHash);
      if (!p) return { result: 'unknown_purchase', refundedSeconds: 0 };
      const ref = 'refund:' + tokenHash;
      if (this.#db.prepare('SELECT 1 FROM entry WHERE ref=?').get(ref)) return { result: 'already_refunded', refundedSeconds: 0 };
      const qty = Number.isSafeInteger(voidedQuantity) && voidedQuantity > 0
        ? Math.min(voidedQuantity, Number(p.quantity)) : Number(p.quantity);
      const seconds = Math.round(Number(p.seconds) * qty / Number(p.quantity));
      const at = this.#now();
      this.#db.prepare(`INSERT INTO entry(ref, account, kind, seconds, product_id, reason, at)
        VALUES(?,?,'refund',?,?,'play_voided',?)`).run(ref, p.account, -seconds, p.product_id, at);
      this.#db.prepare("UPDATE purchase SET state='voided', voided_at=? WHERE token_hash=?").run(at, tokenHash);
      return { result: 'refunded', refundedSeconds: seconds, accountId: p.account };
    });
  }

  /** Manuelle Korrektur durch Betreiber (z. B. Kulanz), idempotent über key. */
  correct({ accountId, seconds, key }) {
    const account = checkAccount(accountId);
    if (!Number.isSafeInteger(seconds) || seconds === 0 || Math.abs(seconds) > 360000) throw new LedgerError('invalid_seconds');
    const ref = 'correction:' + checkKey(key);
    return this.#atomic(() => {
      const old = this.#db.prepare('SELECT account, seconds FROM entry WHERE ref=?').get(ref);
      if (old) {
        if (old.account !== account || Number(old.seconds) !== seconds) throw new LedgerError('idempotency_conflict', 409);
        return this.balance(account);
      }
      this.#db.prepare(`INSERT INTO entry(ref, account, kind, seconds, reason, at) VALUES(?,?,'correction',?,'manual',?)`)
        .run(ref, account, seconds, this.#now());
      return this.balance(account);
    });
  }

  /**
   * Bot-2-Schnittstelle: einmalige Abbuchung tatsächlich genutzter Sekunden.
   * Gleicher idempotencyKey mit gleichem Betrag → kein zweiter Abzug.
   */
  postUsage({ accountId, sessionId, seconds, idempotencyKey }) {
    const account = checkAccount(accountId);
    checkSeconds(seconds);
    const ref = 'usage:' + checkKey(idempotencyKey ?? ('call:' + sessionId));
    return this.#atomic(() => {
      const old = this.#db.prepare('SELECT account, seconds FROM entry WHERE ref=?').get(ref);
      if (old) {
        if (old.account !== account || Number(old.seconds) !== -seconds) throw new LedgerError('idempotency_conflict', 409);
        return this.verifiedBalance(account);
      }
      if (seconds > 0) {
        this.#db.prepare(`INSERT INTO entry(ref, account, kind, seconds, reason, at) VALUES(?,?,'usage',?,'call_session',?)`)
          .run(ref, account, -seconds, this.#now());
      }
      return this.verifiedBalance(account);
    });
  }

  // ---- Optionale Reservierungs-Primitive (falls Bot 2 sie statt eigener Tabelle nutzt) ----

  reserve({ accountId, sessionId, requestedSeconds, idempotencyKey, ttlMs = 2 * 3600 * 1000 }) {
    const account = checkAccount(accountId);
    checkSeconds(requestedSeconds, { allowZero: false });
    const key = checkKey(idempotencyKey);
    return this.#atomic(() => {
      const old = this.#db.prepare('SELECT * FROM reservation WHERE key=?').get(key);
      if (old) {
        if (old.account !== account) throw new LedgerError('idempotency_conflict', 409);
        return { reservationId: old.id, grantedSeconds: Number(old.granted), expiresAt: Number(old.expires_at), state: old.state };
      }
      if (this.#db.prepare("SELECT 1 FROM reservation WHERE account=? AND state='open'").get(account))
        throw new LedgerError('reservation_conflict', 409);
      const available = this.balance(account).availableSeconds;
      const granted = Math.min(available, requestedSeconds);
      if (granted <= 0) throw new LedgerError('insufficient_balance', 402);
      const id = 'rs_' + randomUUID();
      const now = this.#now();
      this.#db.prepare(`INSERT INTO reservation(id, key, account, session_id, granted, state, created_at, expires_at)
        VALUES(?,?,?,?,?,'open',?,?)`).run(id, key, account, String(sessionId).slice(0, 120), granted, now, now + ttlMs);
      return { reservationId: id, grantedSeconds: granted, expiresAt: now + ttlMs, state: 'open' };
    });
  }

  checkpoint({ reservationId, usedSeconds }) {
    checkSeconds(usedSeconds);
    return this.#atomic(() => {
      const r = this.#db.prepare('SELECT * FROM reservation WHERE id=?').get(reservationId);
      if (!r) throw new LedgerError('reservation_not_found', 404);
      if (r.state !== 'open') return { usedSeconds: Number(r.used), state: r.state };
      const used = Math.min(Number(r.granted), Math.max(Number(r.used), usedSeconds));
      this.#db.prepare('UPDATE reservation SET used=? WHERE id=?').run(used, reservationId);
      return { usedSeconds: used, state: 'open' };
    });
  }

  settle({ reservationId, usedSeconds = null }) {
    return this.#atomic(() => {
      const r = this.#db.prepare('SELECT * FROM reservation WHERE id=?').get(reservationId);
      if (!r) throw new LedgerError('reservation_not_found', 404);
      if (r.state === 'settled') return { usedSeconds: Number(r.used), state: 'settled', balance: this.balance(r.account) };
      const want = usedSeconds == null ? Number(r.used) : checkSeconds(usedSeconds);
      const used = Math.min(Number(r.granted), Math.max(Number(r.used), want));
      this.#db.prepare("UPDATE reservation SET used=?, state='settled' WHERE id=?").run(used, reservationId);
      if (used > 0) {
        this.#db.prepare(`INSERT INTO entry(ref, account, kind, seconds, reason, at) VALUES(?,?,'usage',?,'call_session',?)`)
          .run('usage:res:' + reservationId, r.account, -used, this.#now());
      }
      return { usedSeconds: used, state: 'settled', balance: this.balance(r.account) };
    });
  }

  release({ reservationId }) { return this.settle({ reservationId, usedSeconds: null }); }

  expireStale(nowMs = this.#now()) {
    const ids = this.#db.prepare("SELECT id FROM reservation WHERE state='open' AND expires_at<=?").all(nowMs).map((r) => r.id);
    for (const id of ids) this.settle({ reservationId: id });
    return ids.length;
  }

  getMeta(k) { return this.#db.prepare('SELECT v FROM meta WHERE k=?').get(k)?.v ?? null; }
  setMeta(k, v) { this.#db.prepare('INSERT INTO meta(k,v) VALUES(?,?) ON CONFLICT(k) DO UPDATE SET v=excluded.v').run(k, String(v)); }
}
