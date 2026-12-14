# LUMO anrufen: Kauf und Minutenkonto (Bot 1, 8.12.2026)

Zweig `grok/anruf-kauf-20261208`, abgezweigt von
`work/lumo-systemcheck-aufgabenstimme-20261208` @ `eb41ee8c`.
**Kein Deploy, kein Kauf, keine Play-Console- oder Render-Änderung,
kein APK-Bau.** Nur Mocks und synthetische Konten.

## Was jetzt im Code steht

| Teil | Datei | Stand |
| --- | --- | --- |
| Produkte 30/60 Min. (Einmalkauf, verbrauchbar) | `server/lumo-ai-proxy/src/billing/products.js` | `lumo_call_minutes_30` = 1800 s, `lumo_call_minutes_60` = 3600 s, je Menge (1–10). IDs sind **Vorschläge**, über `LUMO_PLAY_PRODUCT_30/60` änderbar. |
| Dauerhaftes Minutenkonto je Elternkonto | `server/lumo-ai-proxy/src/billing/ledger.js` | SQLite (`node:sqlite`), jede Buchung in `BEGIN IMMEDIATE`. Schlüssel `sha256(purchaseToken)`; Tokens und Order-IDs werden nie gespeichert. Einträge: Kauf, Gespräch, Rückerstattung, Korrektur. |
| Play-Prüfung | `server/lumo-ai-proxy/src/billing/playClient.js` | `purchases.products.get`, `…:consume`, `purchases.voidedpurchases.list` über OAuth-JWT eines Service-Accounts, ohne SDK. |
| Ablauf Kauf | `server/lumo-ai-proxy/src/billing/purchaseService.js` | Prüft Paket, Produkt, Menge, `purchaseState` (0 = gutschreiben, 2 = ausstehend, 1 = storniert), Zuordnung über `obfuscatedExternalAccountId` (HMAC des Elternkontos), Lizenztest-Käufe nur mit `LUMO_PLAY_ALLOW_TEST_PURCHASES=1`. Erst Gutschrift, dann consume. Scheitert consume, liefert Play den Kauf erneut; zweite Meldung = nur consume, keine zweite Gutschrift. |
| Rückerstattung | `PurchaseService.reconcileVoided()` + `POST /v1/billing/reconcile` (Job-Token) | Einmalige Rückbuchung je Kauf; schon verbrauchte Minuten erscheinen als `debtSeconds`. |
| HTTP | `src/billing/routes.js`, eingehängt in `src/server.js` | `GET /v1/billing/account`, `POST /v1/purchases/verify`, `GET /v1/balance`, `GET /v1/balance/history`. Ohne Eltern-Verifizierer: **503 `billing_not_configured`**. |
| Schnittstelle für Bot 2 | `MinuteLedger.verifiedBalance`, `postUsage`, optional `reserve/checkpoint/settle/release/expireStale` | Siehe `/tmp/lumo-anruf-20261208/SCHNITTSTELLEN.md`. |
| App: Modelle + HTTP | `lib/core/billing/lumo_verified_balance.dart` | `LumoVerifiedBalance`, `HttpLumoBalanceService` (nur HTTPS), `readVerifiedMinutesFrom()` für den bestehenden Seam `LumoCallScreen.readVerifiedMinutes` (fail-closed). |
| App: Kaufadapter | `lib/core/billing/lumo_call_store_adapter.dart` | Schnittstelle `LumoCallStoreAdapter` + `LumoCallPurchaseCoordinator` (meldet neue und unverbrauchte Käufe an den Server). Standard `LumoUnavailableStoreAdapter` = kein Kauf. |
| App: Eltern-Kaufansicht | `lib/features/tutoring/lumo_call_minutes_view.dart`; Einstieg in `lumo_call_parent_sheet.dart` (`minutesAccount`) | Restzeit, gekauft, verbraucht, rückerstattet, Korrekturen, Verlauf, Kaufergebnis in einfachem Deutsch. Ohne `minutesAccount` bleibt der Elternbereich wie bisher. |

## Bewusst NICHT angeschlossen (blockiert)

1. **Native Play-Billing-Bibliothek fehlt.** `pubspec.yaml` hat kein `in_app_purchase`. Ein Adapter `InAppPurchaseLumoStoreAdapter` (Paket `in_app_purchase`, `setObfuscatedAccountId`) ist der nächste Schritt; er ändert Abhängigkeiten und Manifest (`com.android.vending.BILLING`) und gehört deshalb in den gemeinsamen Kandidaten des Integrators.
2. **Kein verifiziertes Elternkonto.** Server-Seam `authorizeParent(bearer) → {parentVerified:true, principalId|accountId}` hat beim normalen Start keinen Verifizierer (wie `authorizeSpeech`). Ohne echten Identitätsdienst (Elternanmeldung, kurzlebige Tokens) gibt es in der App keinen Aufrufer für `HttpLumoBalanceService` → das Minutenkonto bleibt 503 und der Anruf gesperrt.
3. **Dauerhafte Speicherung auf Render.** `render.yaml` nutzt `plan: free`. Laut Render-Doku (https://render.com/docs/free) haben Free-Webdienste ein flüchtiges Dateisystem; eine SQLite-Datei geht bei Neustart, Deploy oder Ruhezustand verloren. Persistente Disks gibt es nur für bezahlte Dienste (https://render.com/docs/disks); Free-Postgres läuft nach 30 Tagen ab. **Heinz muss entscheiden:** bezahlte Instanz + Disk für `LUMO_LEDGER_PATH` oder eine Postgres-Datenbank (dann Ledger-Adapter auf Postgres umstellen). Bis dahin darf das Minutenkonto nicht live gehen.
4. **Play Console (nur Heinz, nichts live geändert):**
   - App mit endgültigem Paketnamen anlegen bzw. bestätigen (`dev.ullmann.lumo.lumo_lernen`? Die Side-by-side-Variante `.coachpreview` und `.direct` sind andere Apps und können diese Produkte nicht kaufen).
   - Zahlungsprofil (Händlerkonto) für In-App-Produkte.
   - Zwei Einmalprodukte „verbrauchbar“ mit genau den IDs `lumo_call_minutes_30` und `lumo_call_minutes_60` (oder andere IDs → Env setzen), Preise festlegen, aktivieren. Mehrfachmenge nur, wenn gewünscht (Server erlaubt 1–10).
   - Ein mit Play-Signierung hochgeladenes Build (mindestens interner Test-Track), da Käufe nur für das signierte Paket aus Play funktionieren.
   - Lizenztester (Einstellungen → Lizenztests) mit Test-Google-Konto; Tester-Käufe haben `purchaseType = 0` und werden nur mit `LUMO_PLAY_ALLOW_TEST_PURCHASES=1` (nur Staging) gutgeschrieben.
   - Google-Cloud-Service-Account mit aktivierter „Google Play Android Developer API“, in der Play Console unter Nutzer und Berechtigungen mit Rechten für Finanzdaten/Bestellungen eingeladen.
   - Optional Echtzeit-Entwicklerbenachrichtigungen (Pub/Sub); derzeit genügt der Abgleich per `POST /v1/billing/reconcile` (z. B. stündlicher Cron).
5. **Server-Umgebung (nur Secrets, nie in Git):** `LUMO_LEDGER_PATH`, `LUMO_PLAY_PACKAGE`, `LUMO_PLAY_SERVICE_ACCOUNT_JSON`, `LUMO_BILLING_ACCOUNT_SECRET` (≥ 32 Zeichen, HMAC für die Kontozuordnung), `LUMO_BILLING_JOB_TOKEN` (Abgleich-Job), optional `LUMO_PLAY_PRODUCT_30/60`, `LUMO_PLAY_ALLOW_TEST_PURCHASES`. Node ≥ 22.13 für `node:sqlite`.
6. Rechtliches vor Verkauf (nicht Teil dieses Codes): Preisangabe, Widerrufsbelehrung für digitale Inhalte, Datenschutzerklärung, Kinder-/Familienprogramm.

## Automatisierte Prüfung

```bash
cd server/lumo-ai-proxy && node --test test/*.test.js        # 71/71 grün (16 neu in test/billing.test.js)
flutter test test/billing test/lumo_call                       # 93 grün, 1 übersprungen (bestehend)
flutter analyze lib/core/billing lib/features/tutoring test/billing  # keine neuen Befunde (12 bestehende Infos/Warnungen)
```

Abgedeckt mit Mocks: abgeschlossen, ausstehend → später abgeschlossen, storniert, abgelehnt/unbekannt, doppelte und parallele Meldung, 30 + 60 und Menge 2, Menge 99 abgelehnt, Fehler zwischen Gutschrift und consume, Play nicht erreichbar, fremdes Elternkonto, fehlende Konto-ID, unbekanntes Produkt, Lizenztest-Kauf, schon verbraucht ohne Buchung, Rückerstattung mit Schuld, Wiedereröffnen der Datenbank (Neuinstallation/Gerätewechsel), Bot-2-Abbuchung idempotent, zweites Gerät (`reservation_conflict`), Netzverlust (`expireStale`), Restguthaben 5 s, HTTP 503/401/400/200, JWT-Aufruf der offiziellen URLs mit gefälschtem `fetch`.

**Nicht geprüft:** echter Aufruf der Google Play Developer API, echter Testkauf, Gerät/Fold7, gerenderte Ansicht auf Android, Render-Deploy.
