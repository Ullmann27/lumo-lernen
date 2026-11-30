# Hub → World: Quellfix, vollständige Abnahme offen

Stand: 30. November 2026. Dieser isolierte Quellcheckpoint baut auf PR248,
Commit `0281237fa0a025ab855e4ccf6c465c582f9727ee`, Tree
`3ea072c38c44327f58da0ddd8de7d8040266a3e1` auf. Dessen Kart-Sitzkorrektur
bleibt erhalten. Die drei bereits vorhandenen hier betroffenen Dateien sind
vor der Änderung bytegleich zum geprüften Ausgangsstand
`9616e292c468cea6022351d0eae527248b30d3bf`; die neue Testhilfe fehlt in beiden Basen.
Die API-/Git-Identitätsprüfung steht in den beigefügten Belegen.

## Reproduzierter Fehler und Reparatur

Der eingebettete Spielehub konnte mit `SceneRouter.goto("world")` nach World
wechseln, während die Android-Activity ihre ursprüngliche `game=games`-Sitzung
behielt. Der vorhandene strenge World-Schulvertrag lehnte anschließend die
Schulmission ab. Die echte Kotlin-Gegenprobe zeigt: direkter World-Rückweg
angenommen, derselbe Rückweg aus der Hub-Sitzung abgelehnt.

Der Hub fordert World jetzt über die dedizierte, fähigkeitsgeprüfte
`requestWorldFromHub(session)`-Hostmethode an. Ausstehende Belohnungen müssen
vorher dauerhaft gesichert sein. Nur eine erfolgreiche BOOL- oder JNI-INT-1-
Bestätigung sperrt wiederholte Auswahl und markiert die Rückkehr als begonnen.
Ältere Hosts, falsche Herkunft, Speicherfehler und sonstige Antworten behalten
bedienbare Hub-Steuerelemente. Der eigenständige World-Einstieg bleibt erhalten.

Die zugehörige Hoständerung in LUMO Lernen prüft die ursprüngliche Hubszene und
exakte Caller-Sitzung, gibt ausschließlich `destination=games, openGame=world`
zurück und verwendet anschließend Flutter `_launchWorld()` mit der ursprünglichen
Profil-Lease. MainActivity verlangt erfolgreichen Return-Commit und das Ende des
vorigen Engineprozesses. Nach Host-Neuerstellung bleibt nur die normale dauerhafte
Rückkehr zur Spieleauswahl erhalten. **WorldMissionContract wird nicht erweitert.**
Der Partner-Host ist erforderlich; dieser native Checkpoint allein liefert keine
fertige oder installierbare Reparatur.

## Tatsächlich ausgeführte, begrenzte Prüfungen

- Originale Kotlin-Produktprobe: direkter World-Fall erfolgreich; Hub-Schulfall
  reproduziert abgelehnt.
- Erweiterte JVM-Grenzregression: 15 Fälle auf Originaldateien, 7 Fehler, 0 Skips.
  Geänderter Host mit bestehenden relevanten Store-/World-Vertragstests:
  37 Fälle bestanden, 0 Fehler, 0 Skips. Android/Godot-/Prozessgrenzen sind
  ausdrücklich Adapter; tatsächlicher Activity-/Vertragscode und die vollständige
  extrahierte `MainActivity.onActivityResult`-Methode werden ausgeführt.
- Godot4.6.3-Methodenprobe: Original9616-Hub/Bridge Exit1, geänderte Hub/Bridge
  Exit0. Vollständige HostBridge, wortgetreuer `_open_game`-Methodenkörper und
  dieselbe neue Testhilfe; Host/Router als beobachtbare Adapter. Keine Skriptfehler
  oder Ressourcenleckmeldungen im grünen Lauf. Die gewollte Reward-Fehlerprobe
  erzeugt eine dokumentierte Warnung und wird danach erfolgreich wiederholt.
- Die neue Testhilfe wird zusätzlich aus der vorhandenen vollständigen
  `scripts/tests/host_bridge_regression.gd` aufgerufen. Dieser vollständige
  ursprüngliche Ressourcenlauf wurde hier noch nicht ausgeführt.
- Unabhängiger Lese-Review der zwölf gemeinsam eingefrorenen Host-/Native-Dateien:
  kein weiterer konkreter P0/P1; 22 Dateien/Belege über SHA256 geprüft.

Originalausgaben, Engine- und Quellhashes sowie der tatsächlich verwendete kleine
Methodenharness liegen unter `docs/evidence/hub-world-handoff-20261130/`.
Der historische Harness enthält die Ausführungspfade seiner isolierten Umgebung;
er ist kein neuer Produktionsweg. Seine Adapter ersetzen keine Android- oder
nativen Ressourcenprüfung.

## Offene Freigabeschritte

Flutter-Prüfungen werden im gemeinsamen Host-Checkout seriell durchgeführt;
dieser native Checkpoint behauptet noch kein Ergebnis daraus. Vor einem Hostpin
sind der vollständige neue native Commit mit Originalressourcen, der unveränderte
49er-Prüfumfang, die vorgeschriebenen Anbieter-/Source-/PCK-Nachweise und ein echter
Android-Paket-/World-Schulrunden-Lauf erforderlich. Auch die offenen Geometrie-
und Grafikprüfungen der PR248-Basis bleiben offen. Kein neuer PCK, APK/AAB, keine
Geräte- oder Storefreigabe und kein öffentlicher Release wurden hier erzeugt.

`[skip ci]` kennzeichnet nur diesen ausdrücklich ungeprüften Sourcecheckpoint.
Bestehende CI-Pläne, Richtlinien und Veröffentlichungssperren sind unverändert.
