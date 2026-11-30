## Quellfix und Continuity-Integration; vollständige native und Android-Abnahme offen

Der eingebettete Spielehub konnte World öffnen, behielt dabei jedoch die ursprüngliche `games`-Activity-Sitzung. Der strenge World-Schulvertrag lehnte anschließend den Rückweg zur Lernrunde ab.

Der erhaltene Hub→World-Fix ergänzt einen dedizierten, fähigkeitsgeprüften Wunsch an den Host. Ausstehende Belohnungen werden zuerst gesichert; nur eine dauerhaft bestätigte Rückgabe beendet den Hub. Die passende Flutter-/Android-Änderung startet danach den vorhandenen World-Fluss mit der ursprünglichen Profil-Lease und einer eigenen World-Sitzung. **WorldMissionContract bleibt strikt. Der passende Host ist erforderlich.**

Dieser Draft führt zusätzlich die unabhängig geprüften Continuity-/Git-Helfer aus PR #247 zusammen und ergänzt einen aktuellen Integrationshinweis. Die Sitzkorrektur aus PR #248 und sämtliche vorhandenen Hub-Dateien bleiben unverändert.

## Kanonische Integration

- Neuer Merge-Commit: `a21a8b3013bd5b114dc1bf81823d93bb8013fd1a`, Tree `160d98d121087a8d193ca628890f404bc6d27fb4`.
- Erster Elterncommit: `54b775611e300e3b07b62a0815da434aa6c0aff0`, der bereits zurückgelesene Sitz-/Hub-Checkpoint.
- Zweiter Elterncommit: `6025663aac908667c3d4c58d0caf6af54eb5130e`, der exakt geprüfte PR-247-Stand.
- PR-Ziel bleibt `fix/lumo-kart-seated-root-binding-20261130`; kein Main-Update.
- Die 40 Continuity-Pfade überschneiden sich mit keinem der 16 seit `9616e292c468cea6022351d0eae527248b30d3bf` erhaltenen Sitz-/Hub-Pfade.
- Alle acht gemeinsamen Helper-/README-/Testdateien sind vollständig übernommen. CI-Änderungen ergänzen Tests; vorhandene Produkt- und Release-Gates bleiben erhalten.
- Der aktuelle Hinweis ist aus AGENTS.md und CLAUDE.md verlinkt. Historische Continuity-/Config-Werte sind keine jetzige Produktfreigabe. Render ist für den aktiven Auftrag bevorzugt; bei technischem Blocker gilt der vorhandene nachgewiesene Alternativweg. Die bestehenden Helper-Zweiggrenzen bleiben erhalten.

## Tatsächlich geprüft

- Unabhängige Git-Helferprüfung der unveränderten PR-247-Dateien: **15 Transport + 15 Handoff + 9 Vendor = 39 bestanden, kein Skip**, ausschließlich temporäre lokale Git-Repositories.
- 47 eingelesene Git-Treeobjekte unabhängig kanonisch nachgehasht; der erzeugte Zieltree stimmt mit der unabhängigen Berechnung überein.
- Alle 16 veränderten Ziel-Unterbäume mit 452 direkten Einträgen erneut aus GitHub gelesen; alle 45 Änderungspfade gegenüber dem ersten Elterncommit stimmen mit der geplanten Zusammenführung überein.
- Alle **58 Textblobs** der übernommenen und erhaltenen Pfade vollständig aus GitHub zurückgelesen und unabhängig gehasht; die sieben neu geschriebenen Textdateien zusätzlich byteweise verglichen. Die drei historischen komprimierten Belege bleiben durch identische Git-Blob-IDs erhalten und wurden nicht als aktuelle Produktnachweise neu validiert.
- Ganze bestehende `assets`-, `scenes`-, `scripts`- und `ci`-Bäume sowie Engine-/Exportkonfiguration, Kandidatenadapter und Source-/Provenance-Verträge bleiben unverändert.
- Erhaltene frühere Hub-Nachweise: originale Kotlin-Produktprobe reproduziert den abgewiesenen Hub-Schulrückweg bei erfolgreichem direktem World-Rückweg; erweiterte JVM-Grenzregression Original 15 Fälle / 7 Fehler / 0 Skips, geänderter Host mit bestehenden relevanten Store-/World-Tests 37 bestanden / 0 Skips.
- Erhaltene Godot-4.6.3-Methodenprobe: Original Exit 1, geänderter Code Exit 0; tatsächliche HostBridge und wortgetreuer Hub-Klickmethodenkörper mit beobachtbaren Host-/Router-Adaptern. Kein vollständiger Ressourcen- oder Gerätespieltest.

[Aktueller Integrationshinweis](https://github.com/Ullmann27/lumo-godot/blob/a21a8b3013bd5b114dc1bf81823d93bb8013fd1a/docs/engineering/TEAM_A_CONTINUITY_INTEGRATION_20261130.md) · [Git-Helfertests und Rohlogs](https://github.com/Ullmann27/lumo-godot/blob/a21a8b3013bd5b114dc1bf81823d93bb8013fd1a/docs/evidence/team-a-continuity-integration-20261130/independent-git-helper-tests.json) · [Hub-Handoff](https://github.com/Ullmann27/lumo-godot/blob/a21a8b3013bd5b114dc1bf81823d93bb8013fd1a/docs/engineering/HUB_WORLD_HANDOFF_20261130.md)

## Weiter offen

Die Git-Helfer- und Methoden-/JVM-Prüfungen sind keine vollständige native oder Android-Abnahme. Erforderlich bleiben der volle ursprüngliche Ressourcenlauf mit dem unveränderten 49er-Prüfumfang, die Anbieter-/Source-/PCK-Nachweise, der passende Host samt Fluttertests sowie tatsächliche Android-Paket-/World-Schulrunden-Tests. Die offenen PR-248-Geometrie-/Grafikprüfungen bleiben ebenfalls offen.

Kein Hostpin geändert, kein neuer PCK/APK/AAB gebaut, keine Geräte- oder Storefreigabe. Der PR bleibt Draft. `[skip ci]` kennzeichnet ausschließlich diesen ausdrücklich ungeprüften Sourcecheckpoint; bestehende CI- und Annahmekriterien sind nicht gelockert.
