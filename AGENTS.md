# AGENTS.md – Lumo Lernen · Cloud-Checkpoint-Pflicht

## Aktiver Releaseauftrag vom 30.11.2026

Vor Fortsetzung [den aktuellen Integrationshinweis](docs/release/2026-11-30/team-a/CONTINUITY_INTEGRATION.md)
und [die laufende Release-Übergabe](docs/release/2026-11-30/team-a/HANDOFF.md)
lesen. Die Continuity-Konfigurationen beschreiben historische Checkpoints,
keine Freigabe des neuen Kandidaten. Für Heinz' aktuellen Auftrag ist Render
der bevorzugte Produktions-/Auslieferungsweg; bei nachgewiesenem technischem
Blocker gilt der vorhandene erprobte Alternativweg. Schutzgrenzen, laufende
fremde Arbeit und bestehende Qualitätsprüfungen bleiben verbindlich.

## Continuity und gemeinsamer Local-First-Stand

`docs/CONTINUITY_ZERO_STAND.md` und `config/lumo-continuity.json` verankern die
aktuelle Fortsetzung. Den vorhandenen lokalen APK-Produzenten, laufende gültige
Builds, Originalressourcen und die autorisierte Signatur erhalten. Historische
Versions-/Pinangaben sind Kontrollpunkte; aktuelle Remote-Commits vor Integration
lesen. Keine isolierte Prüfung zur Gesamtfreigabe erklären.

GitHub führt den Hostquellstand. `tools/ci/git_transport.py` verwendet für diesen
Host GitLab-Projekt 88341389; `--local-repository` vergleicht alle drei
Git-Identitäten. Vor Push Zielrefs vollständig sichern; nur Fast-Forward auf dem
benannten Integrationszweig. Keine Main-Änderung, Force-Push, Sync-Schleife oder
Überschreibung paralleler Arbeit. Host und native Repositories getrennt halten.

Private Git-Übergaben verwenden `tools/ci/local_first_handoff.py --project host`.
Shallow-Historie, versteckte Indexflags und überschreibende Git-Identitäten
blockieren einen Vollbackupanspruch. LFS, unversionierte Assets, Toolchains und
Signaturnachweise separat sichern. Jeder KI-Auftrag benötigt ID, Projekt,
vollständigen Basiscommit, erlaubte Pfade, eigenen Zweig, Abhängigkeiten,
Pflichtprüfungen und Rückgabecommit oder verifiziertes Patch.

PCK, Hostcommit/Tree, Version/Buildnummer, echte APK, Ressourcen und Signatur im
vorhandenen Produktionsmanifest binden. PCK aus der fertigen APK extrahieren
und vergleichen. Keine bezahlten Dienste oder neuen Produktionsschlüssel. Alle
drei vollständigen Schlussprüfungen und der Nullstand bleiben offen, solange
die tatsächlichen Pflichtnachweise fehlen.

## Verbindlicher GitHub-/GitLab-Qualitätsstandard – 30.11.2026

Auf ausdrücklichen Auftrag von Heinz gilt ab jetzt für jede beauftragte Entwicklung der in [docs/DUAL_PLATFORM_RELEASE_STANDARD.md](docs/DUAL_PLATFORM_RELEASE_STANDARD.md) beschriebene Ablauf.

- GitHub ist die führende Quelle. Bestätigte GitLab-Reparaturen werden nach GitHub zurückgeführt; GitLab ist eine zusätzliche unabhängige Prüf- und Buildumgebung.
- Vor Integration alle relevanten Zweige, exakte Commits, Originalressourcen und Abhängigkeiten vergleichen und sichern. Keine bestehenden Repositories, Zweige, Assets oder Reparaturen ohne vollständigen Inhalts- und Abhängigkeitsnachweis löschen oder überschreiben. Kein Force-Push.
- Den vollständigen gemeinsamen Quellstand zuerst auf GitHub prüfen, danach **denselben Git-Commit und denselben Tree** unverändert nach GitLab übertragen und dort mit frischem Checkout, neuem Import und denselben verbindlichen Prüffällen erneut prüfen. Gleicher Dateibaum bei verschiedenen Commit-IDs ist eine Inhaltsgleichheit, kein Nachweis identischer Commit-Provenienz.
- Produktfehler, Unterschiede der Buildbedingungen, zusätzliche GitLab-Prüfbefunde und Infrastruktur-/Berechtigungsfehler getrennt dokumentieren. Fehlender Runner, fehlende Berechtigungen, übersprungene Gates oder Billingblockaden ergeben niemals eine Freigabe.
- Jede Reparatur verändert den Kandidaten. Danach die betroffenen Nachweise erneuern und die vollständige finale Abnahme auf der gemeinsamen neuen Revision durchführen. Keine Testgrenze senken, kein fehlerhaftes Gate löschen.
- Vor APK-Auslieferung Quellcommit, Ressourcen, eingebetteten nativen Pin/PCK, Versionsidentität, SHA-256 und tatsächliche Signatur prüfen. Alte APKs nicht umbenennen oder als neue Integration ausgeben.
- Bestehende Spiel-, Daten-, Besitzer-, Signatur-, Kosten- und Main-Schutzregeln gelten weiter. Dieser Zusatz autorisiert keine Schlüsselausgabe, keinen Kontenwechsel, keine Installation und keinen Main-Merge.
- Der Status der technischen Verankerung und der Status einer konkreten Produktabnahme sind verschieden. Ein gespeicherter Standard oder ein bestandener Vertragstest bedeutet keine bestandene Spiel-, PCK-, APK- oder Geräteprüfung.


**Geltung:** Alle KI-/Codex-/Astra-/Claude-/Sol-Coding-Aufgaben in diesem Repository.
**Zweck:** Keine unerreichbaren, ausschließlich im Cloud-Workspace liegenden Implementierungen mehr.
**Stand:** 2026-10-20. Aktuelle Arbeitsaufträge/PR-Ketten weiterhin vor Änderungen prüfen.

## Verbindliche Auslieferungsregel: Android-APK direkt für Google Chrome

**Ausdrücklicher dauerhafter Auftrag des Projektinhabers vom 22.10.2026.**
Wenn ein Entwickler oder KI-Modell Änderungen an Lumo Lernen/Lumo Kart erhält, gehören **ohne gesonderte Nutzer-Nachfrage** die vollständigen Schritte zur Lieferung: Quellcode integrieren, relevante Tests korrigieren/ausführen, vollständige signierte ARM64-Test-APK bauen, APK-Provenienz und -SHA-256 prüfen, echte Android-Emulator-Tour durchlaufen und **eine unveränderliche neue .apk per öffentlich erreichbarem direkten HTTPS-Link** bereitstellen. Ausnahmen/Blockaden unverzüglich exakt dokumentieren; nie eine alte APK als neuen Stand ausgeben oder bestandene Tests vortäuschen.

**Auslieferung ausschließlich für den Anwender per Chrome:** Bevorzugter Download ist ein öffentliches GitHub-Release-Asset `https://github.com/Ullmann27/lumo-lernen/releases/download/<version-tag>/<dateiname>.apk`, ausdrücklich eine einzelne `.apk` ohne ZIP, GitHub-Actions-Anmeldung, ChatGPT-Sandbox oder Python-Interpreter. Vor Link-Ausgabe prüfen, dass Release, Asset und Datei-Größe tatsächlich existieren. Die Version muss inkrementiert sein; ältere Releases unverändert lassen. Versionsname, versionCode, Commit, Godot-Revision, Signaturfingerprint und SHA-256 mitliefern. Keine unbestätigte öffentlich erreichbare URL erfinden.

**Keine halbfertige Entwicklerantwort als Abschluss:** Die Beschreibung „wir brauchen noch einen Build“ ersetzt nicht den automatischen Buildversuch. Arbeite weiter bis zur verifizierten APK und zum direkten Link, sofern technisch/zeitlich verfügbar; wenn ein Systemlimit die Ausführung stoppt, hinterlasse einen gepushten reproduzierbaren Wiederaufnahmezustand. Keine Kostenauslösung ohne Freigabe. Installierte Kinderprofile und Daten erhalten; Debug/Preview-Signaturen niemals mit Play-Produktionssignierung verwechseln.

## ZUERST: Zugang und Wiederaufnahme (vor umfangreicher Entwicklung)
1. \`git status --short --branch\`, \`git branch --show-current\`, \`git log -1 --oneline\`, \`git remote -v\` prüfen. Bevor eine ältere Checkout-Version aktualisiert oder ein Branch gewechselt wird, ALLE eventuell vorhandenen lokalen Änderungen sichern. **Niemals \`git reset --hard\`, \`git clean -fd\` oder Force-Push als "Reparatur".**
2. Bei fortgesetzten Cloud-Tasks zuerst die aktuell vorhandenen uncommitteten Dateien prüfen (z. B. \`lumo_home_hero.dart\`, \`lumo_materials.dart\`, \`lumo_scene_atmosphere.dart\`, \`lumo_design_system.dart\`). Falls sie noch im Workspace vorhanden sind, sind das priorisierte Rettungsobjekte! Nicht durch altes GitHub-Checkout überschreiben.
3. \`python3 tools/lumo_autosave.py check\` ausführen; bei gefilterten Dateien Auswahl prüfen. Vor dem ersten größeren Arbeitsblock den Cloud-Checkpoint-Wächter starten:
   \`\`\`bash
   nohup python3 -u tools/lumo_autosave.py watch --interval 120 > /tmp/lumo-autosave.log 2>&1 < /dev/null &
   \`\`\`
   Der Watcher ist **Best Effort**; Cloud-Aussetzung kann ihn stoppen. Nicht darauf verlassen.
4. **Nach jedem nützlichen abgeschlossenen Patch und mindestens einmal ungefähr alle 5 Minuten** ausdrücklich \`python3 tools/lumo_autosave.py once\` aufrufen. Das ist eine Ausführungsregel, nicht bloß ein Vorschlag. Bei Push-Fehlern arbeiten nicht einfach fortsetzen, sondern zuerst Schreibzugang oder einen anderen sicher zugänglichen Handoff wiederherstellen.
5. Vor einem langen Test/Flutter-Build, bei drohendem Limit und vor jeder Antwort über "fertig" nochmals \`once\` aufrufen und den tatsächlich gepushten Commit-SHA ausgeben. Läuft ein Test länger, die vorhandene Remote-Sicherung vorher erstellen.

## Grenzen der automatischen Sicherung
- Das Skript darf ausschließlich in \`Ullmann27/lumo-lernen\` oder \`Ullmann27/lumo-godot\` pushen.
- Es wechselt von \`main\`/\`master\`/detached HEAD auf einen neuen \`checkpoint/lumo-cloud-...\`-Branch. Kein Merge nach \`main\`, kein Force-Push.
- Es sichert **nur bekannte Projekt- und Grafikdateitypen**. Geheimnisse, signierte Schlüssel, sensible Konfiguration, große/unbekannte Dateitypen, fremde Verzeichnisse und bereits von Hand gestagte Inhalte dürfen nicht automatisch eingecheckt werden. \`[LUMO-CHECKPOINT]\`-Meldungen genau lesen; wichtige ausgeschlossene Originalgrafiken sicher und geprüft nachtragen.
- Commits heißen ausdrücklich \`checkpoint(...)[skip ci]\`; es sind Zwischenstände und **keine funktionalen/visuellen Qualitätsfreigaben**.
- Automatisches Pushen hängt vom GitHub-Schreibzugang im aktuellen Workspace ab. Ein GitHub-PR kann keine nicht gepushten lokalen Änderungen abrufen.
- Vor einem finalen Draft-PR: neuen Commit ohne \`[skip ci]\` erzeugen, echte Screenshots/Tests veröffentlichen und \`STATUS.md\`/\`CONTINUE.md\` aktualisieren.

## Aktuelle visuelle Produktionspriorität
Die **Lumo-Lern-App** und die vorgegebenen originalen Fuchs-/Lernwelt-/Mathe-/Story-/Quiz-/Eltern-Referenzbilder sind vorrangig. Original-Lumo (orange-weißer Fuchs, blaue Fliegerbrille, dunkelblaue Jacke) bleibt. Bestehende Lernmodule/Schreibtrainer/Journal/Lernstände erhalten. Erst danach das eigenständige Godot-Projekt Lumo Kart weiter gestalten. Keine fremde Figur, keine harte Umstellung auf überholte Oktober-Bases.

## Notfall, wenn die Session nicht mehr erreichbar ist
1. Andere Sitzung: letzten \`checkpoint/lumo-cloud-...\`-Branch in GitHub suchen, Sha prüfen, auf eigenem Rettungszweig fortsetzen.
2. Ursprüngliche Session ist wieder zugänglich: \`git status\`, vorhandene Scratch-Dateien/Änderungen retten, \`python3 tools/lumo_autosave.py once\` ausführen, erst danach bauen.
3. Fehlt jeder Cloud-Commit, ist der genaue lokale Code über GitHub nicht nachweisbar und muss anhand des letzten gesicherten Commits und der Testprotokolle rekonstruiert werden. Niemals eine Cloud-Wiederherstellung erfinden.

Ausführlicher Ablauf: \`docs/CLOUD_RECOVERY_PROTOCOL_2026-10-20.md\`.

## Play-Store-Agentennetz (14.11.2026)
Fuer neue delegierte Aufgaben gelten auch docs/agent-network/LUMO_PLAYSTORE_AGENT_TREE_20261114.md und die Copilot-Rollen in .github/agents/. Die Dateien starten keine Agent-Sessions; echte Agentenausfuehrung und Kosten benoetigen eine autorisierte Laufzeit. Tiefe maximal 3, hoechstens 3 parallele Sessions, main unveraendert. Gefordert sind reale sichtbare Lern-/Spielegewinne, keine Versionsnummer statt Funktion.

## Zusätzlicher Quellen-Vorabcheck

Die technische Ergänzung steht in `docs/engineering/SOURCE_PROVENANCE_CHECKS.md`; die Repository-Zuordnung in `config/dual-platform.json`. `tools/ci/source_parity.py` muss seine begrenzte Prüftiefe ausdrücklich ausweisen. Seine Metadatenquittung und lokalen Negativtests ersetzen weder den bestehenden Vertrag `game.dual-ci-provenance/v1` noch die Pflichtprüfungen und die endgültige Provider-/Artefaktabnahme. Vor einer Änderung aktuelle parallele Integrationszweige erneut lesen und erhalten.

Die Host-Anbindung und ihre tatsächlichen Grenzen stehen in `docs/integration/2026-11-30/DUAL_CI_ANDROID_CANDIDATE.md`. `ci/dual-platform-policy.json` legt die Pflichtbereiche fest. Ein Diagnosebau mit originalem GitHub-Checkout muss Produktcommit, Tree und GitLab-Konfigurationscommit getrennt nachweisen; er ersetzt weder Remote-Synchronisierung noch Zweiplattform-, APK- und Gerätefreigabe.

Vor jeder APK-Versionsvergabe `config/android-version-reservations.json` und die aktuellen Läufe/Artefakte beider Plattformen lesen. Laufende fremde Kandidaten nicht mit abweichenden Binärdaten unter derselben Nummer ersetzen. Paketidentität berücksichtigen; eine Reservierung ist kein fertiger Build.


## Gemeinsamer nativer Kandidaten- und APK-Bauweg – 30.11.2026

Für beauftragte LUMO-Arbeiten gilt ergänzend
[docs/architecture/LUMO_CLOUD_APK_BUILD.md](docs/architecture/LUMO_CLOUD_APK_BUILD.md).
Geeignete lokale und bereits autorisierte Cloud-Umgebungen dürfen denselben
Bauweg ausführen; verfügbare Ressourcen, reale Kontingente und erlaubte Kosten
vorher prüfen. RAM-Dateisysteme sind kein zusätzlicher unabhängiger RAM.

- Nativer Kandidat ausschließlich über den vorhandenen nativen Produzenten
  `tools/cloud/lumo_candidate.py`; Host-APK weiterhin über
  `scripts/build_unified_apk.sh`. Keine zweite Spiel- oder APK-Pipeline.
- Ein explizites `--native-candidate` übernimmt das tatsächlich geprüfte PCK
  nach vollständiger Commit-/Tree-/Ressourcen-/Manifest-/Engine-/Hashprüfung.
  Der normale Export bleibt der Standard. Der aktive Pin wird nur mit dem
  gemeinsam festgelegten aktuellen nativen Quellstand geändert.
- Ein Kandidat bleibt ausdrücklich ohne Gesamtfreigabe. Alle vorhandenen
  GitHub-/GitLab-, Signatur-, Android-, Speicher-/Upgrade- und
  Veröffentlichungsprüfungen gelten weiter.
- Den ursprünglichen Familien-/Testsignierer, die bestehende Paketkennung und
  kompatible Daten behalten. Keine neue Produktionssignatur. Vor der nächsten
  Buildnummer Remotezweige, Reservierungen und echte Artefakte erneut lesen.
- Große Imports und Kompilierungen bei engem Speicher seriell koordinieren.
  Nur eigene reproduzierbare temporäre Dateien nach Herkunftsprüfung bereinigen;
  historische Originale erst nach tatsächlich bestätigter Sicherung.
- Jede arbeitsfähige Stufe sofort auf einem isolierten GitHub-Zweig sichern.
  Bei Runtimeverlust ausschließlich gesicherte Originalbytes rekonstruieren;
  kein alter Lauf und keine alte APK gelten als Prüfung des neuen Commits.

## APK-Produktion und direkte Auslieferung – 30.11.2026

Vor APK-, Download- oder Sicherungsaufgaben den [gemeinsamen Produktions- und
Auslieferungsstandard](docs/APK_PRODUCTION_AND_DELIVERY.md) und das
[konkrete Projektprofil](PROJECT_APK_PROFILE.md) lesen. Der dort dokumentierte
Ablauf gehört zur Projektgrundlage: vorhandenen geeigneten Bauweg und Signierer
verwenden, unveränderte Originalbytes prüfen, den direkten APK-Download vollständig
zurücklesen und Herkunft sowie unabhängige Sicherung nachvollziehbar festhalten.

Bauanbieter, Downloadanbieter, Archivierung und Geräte-/Produktabnahme getrennt
nachweisen. Eine Dateibereitstellung erklärt offene Entwicklungs- oder
Qualitätsaufträge nicht für abgeschlossen. Alle bisherigen Quell-, Ressourcen-,
Daten-, Signatur-, Kosten- und Branchschutzregeln bleiben erhalten. Dieser
Dokumentationszusatz startet keinen Build, ändert keine Kandidatenpins und
bewirkt keinen automatischen Merge oder eine automatische Handyinstallation.

## Abschlussprüfung am normalen App-Einstieg

Bei jeder Funktionsrunde die relevanten offenen PRs und Quellzweige beider LUMO-Repositories anhand von Thema, Inhalt und Abhängigkeiten prüfen, unabhängig vom Autor. Den übernommenen Stand und die noch unverbundenen Arbeiten mit Pfad und Commit festhalten. Bestehende Zweige erhalten. Änderungen nach ihrer fachlichen und technischen Eignung integrieren.

Eine Funktion gilt als in der App angeschlossen, wenn sie von der regulären Startseite oder vom vorgesehenen echten Lernweg aus mit normalen Eingaben erreichbar ist und Daten, Darstellung und Rückweg zusammen funktionieren. Für den Abschluss den Kinderweg tatsächlich durchlaufen: Einstieg, Aufgabe, Hilfe, Eingabe, Rückmeldung, nächste Aufgabe und Rückkehr. Bei neuen Aufgaben den sichtbaren Einflug sowie seine ruhige Alternative kontrollieren. Für den Tutor zusätzlich Schließen/Wiederöffnen, unveränderte Eingabe und das sofortige Stoppen seiner Medien prüfen.

Bei der Übergabe die geprüfte Revision, den tatsächlich durchlaufenen Pfad, neu angeschlossene Bestandteile, verbleibende Lücken und die konkrete Auswirkung für das Kind benennen. Widgetprüfung, gestartete Android-App, Update, Gerätetest und Freigabe mit ihren jeweiligen Belegen ausweisen.

## APK-Produktion und Auslieferung: verbindlicher Zusatz vom 30.11.2026

Vor jedem APK-, Build-, Download- oder Sicherungsauftrag den [gemeinsamen Produktions- und Auslieferungsstandard](docs/APK_PRODUCTION_AND_DELIVERY.md) und das [Projektprofil](PROJECT_APK_PROFILE.md) lesen. Den vorhandenen funktionierenden Bauweg, geprüfte Original-APKs und bestehende Signierer übernehmen. Bauanbieter und Downloadanbieter getrennt nachweisen; vor einem Downloadlink die vollständigen APK-Bytes zurücklesen und ihre SHA-256 prüfen.

Historische Branch-, Versions- und Testangaben in älteren Abschnitten sind kein aktueller Produktnachweis. Aktiven Quellstand und vorhandene Kandidaten zuerst anhand des Projektprofils und der tatsächlichen Repository-Köpfe prüfen. Bestehende Qualitäts-, Zugriffs- und Branchschutzregeln bleiben erhalten. Diese Dokumentation startet keinen Build und ersetzt weder Geräteabnahme noch offene Entwicklungsaufträge.

Bei einem neuen Projekt diesen Standard, ein eigenes Projektprofil und einen Verweis aus der dortigen `AGENTS.md` übernehmen. Keine Zugangstokens oder privaten Download-URLs in diese öffentlichen Projektdateien schreiben.
