// LUMO-Anruf: separat kaufbare Minutenpakete (Einmalkauf, verbrauchbar).
// Keine Abo- oder Preisänderung. Die Produkt-IDs sind Vorschläge und müssen
// in der Play Console unter genau diesen IDs angelegt werden (noch NICHT
// geschehen, siehe docs/qa/2026-12-08-lumo-anruf-kauf-minutenkonto.md).
// Überschreibbar über LUMO_PLAY_PRODUCT_30 / LUMO_PLAY_PRODUCT_60.

export const MAX_QUANTITY = 10;

export function callMinuteProducts(env = process.env) {
  const p30 = String(env.LUMO_PLAY_PRODUCT_30 || 'lumo_call_minutes_30').trim();
  const p60 = String(env.LUMO_PLAY_PRODUCT_60 || 'lumo_call_minutes_60').trim();
  if (p30 === p60) throw new Error('product_ids_must_differ');
  return Object.freeze({ [p30]: 1800, [p60]: 3600 });
}

export function isValidProductId(value) {
  return typeof value === 'string' && /^[a-z0-9][a-z0-9._]{0,98}[a-z0-9]$/.test(value);
}
