# Bot 4 – unabhängige Abnahme Kauf → Anruf → Stopp (8.12.2026)

Basis: `grok/anruf-integration-20261208` @ 328910c038a861145c6fb8f3ad0d4d2a634fe61f
(enthält Bot 1 `grok/anruf-kauf-20261208` @ 4649f46c und Bot 2 `grok/anruf-sitzung-20261208` @ 6ade52c1).

Test: `server/lumo-ai-proxy/test/bot4_abnahme_kauf_anruf.test.js` – echte `MinuteLedger`
und `PurchaseService` (SQLite-Dateien in tmp), echter `createCallSessionService`, nur
Play-API und KI-Anbieter gemockt, künstliche gemeinsame Uhr, synthetische Erwachsenenkonten
(`adult_synthetic`), Kinder-Cloud bleibt aus. Kein Netz, kein echter Kauf.

```
cd server/lumo-ai-proxy && node --test test/bot4_abnahme_kauf_anruf.test.js   # 9/9
node --test test/*.test.js                                                  # 98/98
```

| Fall | Prüfung |
|---|---|
| B1 ausstehender Kauf | `pending`, 0 s, kein consume, Anruf 402 `no_balance`; danach abgeschlossen → 1800 s; storniert → nichts |
| B2 wiederholte Kaufmeldung | 1× `credited`, 3 parallele Wiederholungen `already_credited`, consume nach Play-Fehler nachgeholt, fremdes Konto abgewiesen |
| B3 30+60 | 5400 s; Anruf reserviert max. 3600 s; Aufbau zählt nicht; 30 s gebucht |
| B4 Rückerstattung | `reconcileVoided` bucht einmal −1800 s; 600 s schon verbraucht → Schuld 600 s, verfügbar 0, neuer Anruf 402; kein Kauftoken im Verlauf |
| B5 Neustart | neue Ledger-/Sitzungsdienste auf denselben Dateien: Guthaben da, offene Sitzung → `heartbeat_timeout`, nur bis letzter Heartbeat (20 s), Reservierung frei |
| B6 Netzabbruch | 60 s ohne Heartbeat → Ende, 15 s gebucht, Anbieter gestoppt, kein Audiostream offen |
| B7 zwei Geräte | Gerät 2: 409 `session_active_other_device` (Start und Turn); doppelte Ereignisse/Stopps buchen nicht doppelt; nach Ende darf Gerät 2 |
| B8 5 Restsekunden | Server-Timer beendet bei 0 ohne App-Anfrage (`balance_exhausted`), Anbieter gestoppt, Audio 0, weiterer Turn 402, kein weiterer KI-Turn, verbraucht genau 5 s |
| B9 laufender Turn über 0 | Anbieter-Turn per AbortSignal abgebrochen, Antwort verworfen (402) |

Befunde (nicht geändert, nur gemeldet):
- Nach einem Server-Neustart gibt es keinen Start-Sweep offener Sitzungen: eine abgestürzte
  Sitzung wird erst beim nächsten Aufruf für dieses Konto (Status/Start) beendet; bis dahin
  bleibt die Ledger-Reservierung offen (TTL 2 h, `expireStale`). Gebucht wird trotzdem nur bis
  zum letzten Heartbeat.
- App-seitiges Stoppen von Mikrofon und Wiedergabe ist hier nicht geprüft (nur Bot 2s eigene Dart-Tests).
- Kein Play-Sandbox-Kauf, keine Play-Console-Produkte geprüft (bewusst: keine Käufe).
