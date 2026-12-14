# LUMO anrufen: serverseitige Sitzung und harte Zeitgrenze (Bot 2)

Auftrag: Heinz, 8.12.2026 (BOT 2 „Echter Anruf und harte Zeitgrenze“).
Basis: `work/lumo-systemcheck-aufgabenstimme-20261208` @ `eb41ee8c`.
Schnittstelle: `start/stop/status (Bot 2)` in der gemeinsamen SCHNITTSTELLEN.md.

## Implementiert
- **Server** `server/lumo-ai-proxy/src/callSessions.js`, Routen `src/callRoutes.js`,
  angebunden in `server.js` (`/call/session/start|connected|fail|heartbeat|turn|stop|status`).
  - Genau eine offene Sitzung pro Eltern-/Familienkonto (eindeutiger Teilindex in SQLite).
  - Atomare Reservierung beim Start (frisch gelesenes `verifiedBalance`, `BEGIN IMMEDIATE`);
    mit Bot 1s `MinuteLedger` über `reserve/checkpoint/settle`, sonst `verifiedBalance/postUsage`.
  - Zählung nur nach erfolgreichem `connected` und nur in aktiven Phasen, mit Server-Uhr;
    jede Anrechnung im Journal `call_accrual` (nachprüfbar, Summe = gebuchte Zeit).
  - Idempotent: gleiche Startanfrage, gleiches Gerät (Wiederverbindung), doppelte/alte
    Heartbeat-`seq`, gleiche `turnId`, wiederholtes `stop`. Zweites Gerät: `409`.
  - Netzverlust: 20 s ohne Heartbeat → Ende, gebucht nur bis zum letzten Lebenszeichen.
  - Harter Stopp bei 0: Server-Timer + Prüfung bei jedem Request → `balance_exhausted`,
    `CallProvider.stop()`, laufende Turns abgebrochen, weitere Turns `402`.
  - Kinder-Cloudbetrieb aus: `audience:"child"` → `403 child_cloud_disabled`.
    `adult_synthetic` nur mit `syntheticAdultEnabled` (Testmodus) und Mock-Anbieter.
  - Ohne Eltern-Verifier (`authorizeCall`) und Sitzungsdienst antworten alle Routen `503`.
    Die Elternfreigabe kommt frisch vom Identitätsdienst (`callApproved`), nie aus dem Client;
    Entzug beendet die Sitzung beim nächsten Heartbeat/Turn (`parent_revoked`).
  - Tafel (Bot 3): `boardActions` nur nach Bot 3s Validator (`src/boardActions.js`), sonst leer
    + `boardError` (fail-closed); Sprache als Segmente `[{cue,text}]`, `seq` pro Sitzung.
- **App** `lib/domain/tutoring/lumo_call/lumo_call_server_session.dart` (Typen, HTTP-Transport,
  Steuerung) und `LumoCallScreen(serverSession: …)`:
  - Start erst nach frischer Elternfreigabe- und Guthabenprüfung (bestehend) **und**
    Server-Reservierung + Verbindung. Fehler → kein Anruf, Meldung, Offline-Tafel bleibt.
  - Heartbeat alle 5 s mit sichtbarem Zustand (zuhören/nachdenken/sprechen/pause).
  - Restzeit-Hinweis ab Server-Warnschwelle (60 s) und „Gleich verabschiedet sich LUMO.“ ≤ 10 s.
  - Server-Ende → `_end`: Mikrofon (`cancel`) und Wiedergabe (`stop`) sofort aus, freundlicher
    Abschied, Knopf „Kostenlose Offline-Tafel“. Danach kein Turn mehr.
  - Freie Fragen gehen nur bei aktiver Server-Sitzung an `/call/session/turn`; Antworten werden
    mit der bestehenden LUMO-Stimme (`LumoVoice`, Original-Clips) gesprochen. Keine Ersatzstimme.
  - Ohne `serverSession` (Standard, auch in der aktuellen App) bleibt der bisherige Ablauf unverändert.

## Nicht angeschlossen / blockiert
- Kein Eltern-Identitätsdienst (`authorizeCall`) im Repo → Server-Routen geben 503.
- Kein echter KI-/Audio-Anbieter hinter `CallProvider` (nur Mock). Echtzeit-Audio ist nicht gebaut.
- Kinder-Cloudbetrieb bleibt aus bis zu nachgewiesener Alters-, Datenschutz- und Anbieterfreigabe.
- Dauerhafte Datenbank auf Render (Free-Plan ohne Persistent Disk) fehlt; `node:sqlite` braucht Node ≥ 22.13.
- Keine Geräte-, Emulator- oder Live-Prüfung; nur Mocks und synthetische Erwachsenenkonten.
