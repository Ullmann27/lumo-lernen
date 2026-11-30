# Team A – laufendes Release-Register

Stand: 30. November 2026. **Quellreparaturen und begrenzte Tests sind erfolgt;
der Gesamtauftrag ist nicht abgeschlossen.** P0 kennzeichnet auch zwingende
Veröffentlichungsgates und behauptet nicht automatisch einen belegten Exploit.
„Implementiert“ bedeutet ohne Paketbeleg nicht „ausgeliefert“.

| ID | Priorität | Aufgabe / Befund | Tatsächlicher Stand und verbleibender Nachweis |
| --- | --- | --- | --- |
| A-001 | P1 | Native Vollrücksetzung übersah neuere Spielstände | Repariert. Identische elf Regressionen: vorher sieben Fehler, danach null. Gemeinsam mit Backups26 PASS/0 Skip; neuer APK-Reset-/Migrationslauf offen |
| A-002 | P1 | Play-Bauer und sichere Wiederverwendung des nativen Kandidaten | Implementiert, zwei Eingabe-/Ausgabe-Aliasfehler reproduziert und behoben.24+10+29 begrenzte Tests bestanden; tatsächlicher AAB-Bau offen |
| A-003 | P0 Gate | Tatsächliche Play-Downloadgröße | APKS-Messwerkzeug implementiert/getestet; kein echtes finales APKS und keine echte Bundletool-Messung vorhanden |
| A-004 | P1 | Sitzwurzel springt beim Jubeln | Native PR248/PR251 integriert. Originalmodell/Engine: sechs Fehler vorher,63/63 nachher, identischer Import ebenfalls63/63. Vollständiger neuer PCK und Android-Rennen offen |
| A-005 | P1 | Identische Commit-/Tree-Übertragung nach GitLab | Neue geschützte Git-Helfer integriert; bisherige exakte Commits nicht im verbundenen Projekt nachgewiesen. Autorisierter tatsächlicher Git-Transport fehlt |
| A-006 | P0 Gate | Produktionssignierung | Vier erforderliche Play-Signierungswerte fehlen lokal; globaler Schlüssel-/Storestatus unbekannt. Vorhandenen vorgesehenen Upload-Schlüssel sicher anbinden |
| A-007 | P0 Gate | Endgültige Android-Abnahme | Keine neue APK/AAB, kein verfügbarer Emulator/AVD/KVM oder Testgerät beobachtet. Paketinstallation,16K, Update, Offline und Lifecycle vollständig offen |
| A-008 | P1 | Offene Quellzweige sicher integrieren | PR575, finalerPR578, PR573 und eigene Quellen im Host; PR248/PR247 plus Hub im Nativezweig. Optionaler Filmzweig getrennt; Version/Pin nicht voreilig ersetzt |
| A-009 | P0 Gate | Vollständig integriertes Produktpaket | Gemeinsamer Hostproduktstandf4e5fa75 gesichert; Quellintegration beendet, gemeinsame Flutter-/PCK-/Paketabnahme offen |
| A-010 | P1 | Exakte native Engine und Ressourcen | Original4.6.3-Engine und ursprüngliche native Belege gehasht wiederhergestellt. Vollständige aktuelle native Assets/Import/Export nicht ausgeführt |
| A-011 | P1 | Render-Produktion/-Auslieferung | Pipeline-Minutenblockade vor Kompilierung beobachtet; Lieferdienst ready=false. Vor erneutem Versuch tatsächlichen Stand prüfen; alte fertige APK nicht wegen Transfer erneut bauen |
| A-012 | P2 | Fold7-/Tablet-/schwächere-Geräte-Leistung | Messprotokoll und ausdrücklich ungemessene Ziele in ANDROID_ACCEPTANCE.md; keine physischen FPS-/Wärme-/Akkuwerte |
| A-013 | P0 Gate | Unabhängige vollständige Providerprüfungen | Lokale Helpertests und Quellmetadaten ersetzen keine GitHub-/GitLab-Produktläufe. Quote/Transport/Runner separat lösen |
| A-014 | P0 Gate | Kindersicherheit, Datenwege, Rechte | B-Inventare und A-Kandidatensperre vorhanden; vollständiger Paketnetzverkehr und wesentliche native Medienrechte noch offen |
| A-015 | P0 Gate | Drei unabhängige Abschlussdurchgänge | Noch nicht begonnen, weil erstmalige vollständige Releasefähigkeit fehlt. Bisherige begrenzte Gegenreviews sind keine drei Gesamtabnahmen |
| A-016 | P0 Build | Kapazität der aktuellen Runtime | Workspace nahezu voll, shared tmpfs verbraucht RAM; wiederholter Compiler-SIGKILL. Nur eigene bytegleich gesicherte Duplikate bereinigt; fremde Arbeit erhalten |
| A-017 | P1 Testinfra | API 36-Test übersprang vorhandenen Kotlincompiler | Discovery nach Projektkonvention repariert. Tatsächlicher Compile ohne spezielle Compilerverzeichniseinstellungen bestanden; Skip-Gate nicht abgesenkt |
| A-018 | P1 Abhängigkeit | Optionaler Kartauftakt verlangt fehlenden Film | In kompletter Gitbaumprüfung fehlt lumo_kart_action_v1.ogv am referenzierten nativen Commit; HostPR571 nicht aktiviert, bestehender Einstieg erhalten |
| A-019 | P1 Herkunft | Veraltetes2110-Register | Ursprüngliche Paket-/Herkunftsbelege eingearbeitet. Historischer Gesamtbau-Exit 1 und fehlende Gerätefreigabe bleiben; kein frischer Rückdownload behauptet |
| A-020 | P0 Gate | Ungeklärte externe KI-/Aufgaben-/Sprachdienste | Feste technische Sperre implementiert, fünf Dart-Modusproben PASS, begrenzte Transportfälle beobachtet. Volle Widget-/Altdaten-/Android-/Netzwerkprüfung offen |
| A-021 | P1 | Hub→World verwendet falsche Ausgangssitzung | Host und Native repariert;37 JVM-Fälle PASS, echte native Methode RED→GREEN. Sechs Flutterfälle im insgesamt fehlgeschlagenen Lauf; finale Flutter-/PCK-/Android-Abnahme offen |
| A-022 | P1 Prüfung | Mikrofon wählt keinen Online-Fallback | Bestehender on-device-only Quellvertrag bestätigt; vier API 36/JVM-Tests PASS. Tatsächlicher OS-Dienst, Modelle und Berechtigungsfehler am Gerät offen |
| A-023 | P0 Testgate | Integrierte Flutter-Abnahme endet am Compiler | Sieben Versuche: sechs ausgeführt, einer vorab blockiert, keiner insgesamt bestanden. SIGKILL(-9) beobachtet; Verursacher/OOM nicht belegt. Bei geänderten Ressourcen erneut prüfen |
| A-024 | P1 Continuity | Schutzgerechte Quellübergabe und aktuelle Vorranghinweise | Host/Nativ integriert, unabhängiger Merge-Review,39 Host-Helpertests PASS/0 Skip. Historische Nachweise erhalten; keine tatsächliche GitLab-/Code-Studio-Parität |
| A-025 | P0 Gate | Datenschutzseite, Kontakt und Storeformulare | Vollständiger neuer HTML-Entwurf und DE/EN-Prüfertext quellengebunden;31 statische HTML-Prüfungen PASS. Betreiberangaben, öffentliches Hosting und finale Formularantworten offen |
| A-026 | P1/P2 | Vollständige fachliche/pädagogische Endabnahme |238 bestehende Katalogkombinationen erreichbar, B-Schlusslauf140 PASS. Generatorstichproben strukturell; nicht alle Inhalte/Lehrplanstufen manuell fachlich vollständig abgenommen |
| A-027 | P1/P2 | Alle Spiele im tatsächlichen Androidpaket |18 native Eintritts-IDs plus13 Flutterportale aus Quellen abgeglichen. Nicht18 behauptete Spiele: Hub/Lernen enthalten. Jedes reale Spiel am finalen Paket einzeln und wiederholt prüfen |
| A-028 | P0 Gate | A–E-Auslieferungsartefakte | Quell-/Belegpaket und Entwürfe gesichert. Neue APK, Play-AAB, Samsung-Paket, vollständige Storeunterlagen und unabhängiger Binärrückdownload fehlen |
| A-029 | P1 Betrieb | Fünf neueste verifizierte APKs und Sicherung | Vorhandene Originale erhalten; keine Altbestände ohne Sicherungsnachweis gelöscht. Fünf vollständige neue/alte geprüfte Dateien und Code-Studio-Identität nicht neu nachgewiesen |
| A-030 | P2/P3 | Vollständiger visueller Feinschliff/Storegrafiken | Drei tatsächliche B-Flutter-Raster gelesen. Gesamte Android-UI, alle 3D-Szenen, native Screenshotfamilien, finale Icons/Featuregrafik am Produkt noch abnehmen |

Siehe[RELEASE_READINESS.md](RELEASE_READINESS.md) für konkrete nächste Schritte,
[EVIDENCE.md](EVIDENCE.md) für Grenzen der Nachweise und
[HANDOFF.md](HANDOFF.md) für die verlustfreie Fortsetzung.
