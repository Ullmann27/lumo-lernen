// Fabrik aus Umgebungsvariablen. Ohne vollständige Konfiguration → null
// (Endpunkte antworten dann 503 billing_not_configured). Nichts wird geloggt.
import { MinuteLedger } from './ledger.js';
import { GooglePlayClient } from './playClient.js';
import { PurchaseService } from './purchaseService.js';
import { callMinuteProducts } from './products.js';

export { MinuteLedger, LedgerError, sha256Hex } from './ledger.js';
export { GooglePlayClient, PlayError } from './playClient.js';
export { PurchaseService, obfuscatedAccountId } from './purchaseService.js';
export { callMinuteProducts } from './products.js';
export { createBillingHandler } from './routes.js';

export function billingFromEnv(env = process.env) {
  const path = env.LUMO_LEDGER_PATH;
  const packageName = env.LUMO_PLAY_PACKAGE;
  const accountSecret = env.LUMO_BILLING_ACCOUNT_SECRET;
  const play = GooglePlayClient.fromEnv(env);
  if (!path || !packageName || !accountSecret || accountSecret.length < 32 || !play) return null;
  const ledger = new MinuteLedger(path);
  const purchases = new PurchaseService({
    ledger, play, packageName, products: callMinuteProducts(env), accountSecret,
    allowTestPurchases: env.LUMO_PLAY_ALLOW_TEST_PURCHASES === '1',
    log: (code, meta) => console.warn('[lumo-ai-proxy] billing ' + code + ' ' + (meta?.code || '')),
  });
  return { ledger, purchases, jobToken: env.LUMO_BILLING_JOB_TOKEN || '' };
}
