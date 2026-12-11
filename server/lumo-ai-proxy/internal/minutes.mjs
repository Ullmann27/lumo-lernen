// Offline accounting simulation only, Node 22.13+. No payment or app endpoint.
// Inputs represent trusted synthetic server events, never client-supplied time.
import {DatabaseSync} from 'node:sqlite';

export class TrialLedger {
  #db;
  constructor(path) {
    this.#db = new DatabaseSync(path);
    this.#db.exec(`
      PRAGMA busy_timeout=3000;
      CREATE TABLE IF NOT EXISTS family(id TEXT PRIMARY KEY, plan TEXT NOT NULL);
      CREATE TABLE IF NOT EXISTS entry(
        event TEXT PRIMARY KEY, family TEXT NOT NULL, kind TEXT NOT NULL,
        trial INTEGER NOT NULL, paid INTEGER NOT NULL, duration INTEGER NOT NULL
      );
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
      this.#db.exec('ROLLBACK');
      throw error;
    }
  }
  #id(value) {
    if (typeof value !== 'string' || !/^[A-Za-z0-9_-]{1,100}$/.test(value))
      throw Error('Ungültige Testkennung');
    return value;
  }
  balance(id) {
    const plan = this.#db.prepare('SELECT plan FROM family WHERE id=?').get(this.#id(id))?.plan;
    if (!plan) throw Error('Familienkonto fehlt');
    const totals = this.#db.prepare(`SELECT coalesce(sum(trial),0) trial,
      coalesce(sum(paid),0) paid FROM entry WHERE family=?`).get(id);
    const eligible = plan === 'learn' || plan === 'games';
    return {plan, eligible, ...totals, available: eligible ?
      totals.paid + (plan === 'games' ? totals.trial : 0) : 0};
  }
  setPlan(id, plan) {
    this.#id(id);
    if (!['learn','games','inactive'].includes(plan)) throw Error('Tarif fehlt');
    return this.#atomic(() => {
      this.#db.prepare('INSERT INTO family VALUES(?,?) ON CONFLICT(id) DO UPDATE SET plan=excluded.plan').run(id,plan);
      if (plan === 'games') this.#db.prepare(
        "INSERT OR IGNORE INTO entry VALUES(?,?,'trial',600,0,0)").run('trial:'+id,id);
      return this.balance(id);
    });
  }
  simulatePack(id, receipt) { return this.#post(id, 'pack', receipt, 3600); }
  record(id, event, state, seconds) {
    if (!['active','pause','background','fault','setup'].includes(state) ||
        !Number.isSafeInteger(seconds) || seconds<0) throw Error('Ungültiges Zeitintervall');
    return this.#post(id,state,event,seconds);
  }
  #post(id,kind,key,duration) {
    const event=(kind==='pack'?'receipt:':'interval:')+this.#id(key);
    return this.#atomic(() => {
      const b=this.balance(id);
      const old=this.#db.prepare('SELECT * FROM entry WHERE event=?').get(event);
      if (old) {
        if (old.family!==id || old.kind!==kind || old.duration!==duration)
          throw Error('Widersprüchliche Doppelbuchung');
        return b;
      }
      if (!b.eligible) throw Error('Aktives Abo erforderlich');
      const used=kind==='active'?duration:0;
      if (used>b.available) throw Error('Guthaben reicht nicht');
      const trial=b.plan==='games'?Math.min(used,b.trial):0;
      this.#db.prepare('INSERT INTO entry VALUES(?,?,?,?,?,?)')
        .run(event,id,kind,-trial,kind==='pack'?3600:trial-used,duration);
      return this.balance(id);
    });
  }
}
