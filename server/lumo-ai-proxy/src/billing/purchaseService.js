// Kaufprüfung und Gutschrift. Reihenfolge laut Google Play
// (https://developer.android.com/google/play/billing/lifecycle/one-time):
// 1. Token serverseitig prüfen, 2. Anspruch dauerhaft gewähren, 3. erst dann
// verbrauchen (consume). Schlägt 3 fehl, liefert Play den Kauf bei
// queryPurchasesAsync wieder; erneutes Melden → nur consume, keine 2. Gutschrift.
import { createHmac } from 'node:crypto';
import { sha256Hex, LedgerError } from './ledger.js';
import { PlayError } from './playClient.js';
import { MAX_QUANTITY, isValidProductId } from './products.js';

export function obfuscatedAccountId(accountId, secret) {
  // 64 hex-Zeichen (Play-Limit 64). Ohne Geheimnis kein Kauf möglich.
  return createHmac('sha256', secret).update('lumo-call-account:' + accountId).digest('hex');
}

export class PurchaseService {
  constructor({ ledger, play, packageName, products, accountSecret, allowTestPurchases = false, log = () => {} }) {
    if (!ledger || !play || !packageName || !products || !accountSecret) throw new Error('billing_not_configured');
    Object.assign(this, { ledger, play, packageName, products, accountSecret, allowTestPurchases, log });
  }

  accountInfo(accountId) {
    return {
      obfuscatedAccountId: obfuscatedAccountId(accountId, this.accountSecret),
      products: Object.entries(this.products).map(([productId, seconds]) => ({ productId, seconds })),
    };
  }

  async #consume(productId, purchaseToken, tokenHash) {
    try {
      await this.play.consumeProductPurchase(this.packageName, productId, purchaseToken);
      this.ledger.markConsumed(tokenHash);
      return true;
    } catch (e) {
      // Nur Code loggen, nie Token/Hash vollständig.
      this.log('consume_failed', { code: e?.code || 'error', ref: tokenHash.slice(0, 8) });
      return false;
    }
  }

  async verify(accountId, { productId, purchaseToken }) {
    if (!isValidProductId(productId) || typeof purchaseToken !== 'string' ||
        purchaseToken.length < 10 || purchaseToken.length > 4096 || /\s/.test(purchaseToken))
      throw new LedgerError('invalid_request', 400);
    const secondsPerUnit = this.products[productId];
    if (!secondsPerUnit) throw new LedgerError('unknown_product', 400);
    const tokenHash = sha256Hex(purchaseToken);

    // Bereits gutgeschrieben? Dann nur noch fehlendes consume nachholen.
    const known = this.ledger.purchaseState(tokenHash);
    if (known) {
      if (known.account !== accountId) throw new LedgerError('purchase_owned_by_other_account', 409);
      let consumed = known.state !== 'credited_unconsumed';
      if (!consumed) consumed = await this.#consume(known.product_id, purchaseToken, tokenHash);
      return { result: 'already_credited', creditedSeconds: 0, consumed, balance: this.ledger.balance(accountId) };
    }

    let p;
    try {
      p = await this.play.getProductPurchase(this.packageName, productId, purchaseToken);
    } catch (e) {
      if (e instanceof PlayError && (e.code === 'purchase_not_found' || e.code === 'play_bad_request'))
        return { result: 'rejected', creditedSeconds: 0, consumed: false, balance: this.ledger.balance(accountId) };
      throw new LedgerError('play_unavailable', 502);
    }
    if (p.productId && p.productId !== productId) throw new LedgerError('product_mismatch', 422);
    const expected = obfuscatedAccountId(accountId, this.accountSecret);
    if (p.obfuscatedExternalAccountId !== expected) throw new LedgerError('account_mismatch', 409);
    if (p.purchaseType === 0 && !this.allowTestPurchases) throw new LedgerError('test_purchase_not_allowed', 422);

    const state = Number(p.purchaseState);
    if (state === 2) return { result: 'pending', creditedSeconds: 0, consumed: false, balance: this.ledger.balance(accountId) };
    if (state === 1) return { result: 'canceled', creditedSeconds: 0, consumed: false, balance: this.ledger.balance(accountId) };
    if (state !== 0) return { result: 'rejected', creditedSeconds: 0, consumed: false, balance: this.ledger.balance(accountId) };
    if (Number(p.consumptionState) === 1) {
      // Von Play schon verbraucht, aber bei uns nie gebucht: nicht automatisch
      // gutschreiben (könnte fremde/alte Buchung sein) → manuelle Prüfung.
      return { result: 'rejected', creditedSeconds: 0, consumed: true, balance: this.ledger.balance(accountId), reason: 'consumed_without_credit' };
    }
    const quantity = p.quantity == null ? 1 : Number(p.quantity);
    if (!Number.isSafeInteger(quantity) || quantity < 1 || quantity > MAX_QUANTITY) throw new LedgerError('invalid_quantity', 422);

    const credit = this.ledger.creditPurchase({ accountId, tokenHash, productId, quantity, secondsPerUnit });
    const consumed = await this.#consume(productId, purchaseToken, tokenHash);
    return { result: credit.result, creditedSeconds: credit.creditedSeconds, consumed, balance: this.ledger.balance(accountId) };
  }

  /** Rückerstattungen/Chargebacks der letzten bis zu 30 Tage abgleichen. */
  async reconcileVoided({ startTime } = {}) {
    let pageToken; let checked = 0; let refunded = 0; let pages = 0;
    const started = Date.now();
    const oldest = started - 30 * 24 * 3600 * 1000 + 60 * 1000; // Play: max. 30 Tage zurück
    const stored = startTime ?? Number(this.ledger.getMeta('voided_since') || 0);
    const since = Math.max(oldest, stored || oldest);
    do {
      const page = await this.play.listVoidedPurchases(this.packageName, { startTime: since, pageToken });
      for (const v of page.voidedPurchases || []) {
        if (!v?.purchaseToken) continue;
        checked++;
        const r = this.ledger.voidPurchase({ tokenHash: sha256Hex(v.purchaseToken), voidedQuantity: v.voidedQuantity == null ? null : Number(v.voidedQuantity) });
        if (r.result === 'refunded') refunded++;
      }
      pageToken = page.tokenPagination?.nextPageToken || undefined;
    } while (pageToken && ++pages < 50);
    // Überlappung 1 h, Einträge sind idempotent.
    this.ledger.setMeta('voided_since', String(started - 3600 * 1000));
    return { checked, refunded };
  }
}
