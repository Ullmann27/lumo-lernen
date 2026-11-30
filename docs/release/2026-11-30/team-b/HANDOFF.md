# LUMO Team B – konkrete Übergabe an Team A

**Stand: 30. November 2026. Teillieferung implementiert und gezielt geprüft.**
Keine Gesamtfreigabe, keine neue APK und keine Storeeinreichung.

## Erreichbare Quelle und Zusammenarbeit

[Team-B-PR #578](https://github.com/Ullmann27/lumo-lernen/pull/578)
liegt auf `release/team-b-learning-tutor-store-20261130` und setzt
[PR #575](https://github.com/Ullmann27/lumo-lernen/pull/575) voraus.
Seine genaue Basis ist `6ca8a0182dd932994e0e6cdadb49e6eb3df894e3`.

Der eingefrorene, gemeinsam getestete Produkt-/Teststand ist
**`34a9a3eda60d5a807db025509e1305eb6308a82e`**,
Tree **`c74b152d50a4cd18d23c3325ae38fd22b058430b`**.
Nachfolgende Commits enthalten ausschließlich Abschlussdokumente und Belege;
das finale Eingangsmanifest bindet 1.869 tatsächliche Dateien. PR-Spitze vor
Übernahme erneut abrufen. Vollständige Prüfdaten: [EVIDENCE.md](EVIDENCE.md).

Team As [PR #579](https://github.com/Ullmann27/lumo-lernen/pull/579) wurde bei
`da4b2b0606c118c1bdeac533ebaaa2d407370b28` gelesen. Er weist Lerninhalte,
Tutor und Store ausdrücklich Team B/PR #578 zu. Auch `COORDINATION.md`,
`team-a/HANDOFF.md` und `team-a/TASKS.md` wurden gelesen. Zum gespeicherten
Vergleich gab es keine überlappenden geänderten Dateipfade. Das ist eine
konkrete Koordinationsbestätigung, kein bereits ausgeführter Merge.

## Fertig übergebene Änderungen

1. **145 zusätzliche lokale Führungen:** 238/238 vorhandene Klassen-/Fach-/
   Einheitskombinationen erreichbar, keine doppelte Kombination. Verteilung:
   Mathematik 65, Deutsch 39, Lesen 20, Rechtschreibung 28, Schreiben 20,
   Sachunterricht 38, Englisch 21, Logik 7. Originale 93 Führungen, neun Modelle
   und 27 geprüfte Original-/Schreib-/Journaldateien bleiben erhalten.
2. **Sieben zusätzliche interaktive Sprachmodelle:** echte Wort-/Silben-/
   Satzbausteine, Fehlversuch/Reset/korrekte Anordnung und 48-dp-Ziele geprüft.
3. **Baby LUMO im Workshop:** Originalfigur, explizites Vorlesen, langsamer,
   Pause, Wiederholen; kein automatischer Lesestart beim Öffnen. Eigenes
   Audio-/Profil-/Routen-/Lifecycle-Management und hörbarkeitsgebundener Mund.
4. **Lokale Bild- und Lehrerhilfe:** latenten `/visual-aid`-Upload entfernt;
   Lehrerbilder verwenden feste Originalassets. Unbekannte Motive werden nicht
   durch fremde Bilder ersetzt. Vollständiger lokaler Rechenparser verhindert
   falsche Teilantworten und überlaufende Ganzzahlkonvertierung.
5. **Konkreter Tutor-/Datenschutzschutz:** bekannte Profilnamen und unzulässige
   Verlaufsrollen bleiben aus Cloudkontexten, alle angezeigten Aufgabenfelder
   werden geprüft; Sicherheitsentscheidung auch vor lokalen Sofortpfaden;
   Profil- und Freigabewechsel verwerfen alte Antworten; fremdes neueres Audio
   wird durch eine verspätete Teacher-Antwort nicht ersetzt.
6. **Inhaltliche Storeunterlagen:** DE/EN-Texte, Release Notes, Formulare,
   Eltern-/Support-/Prüferinformationen, vollständiger Datenschutzentwurf,
   14 Datenwege, Quellen-, Medien- und Abhängigkeitsinventare samt Validator.

Berichte: [LEARNING.md](LEARNING.md), [SCIENCE_GUIDES.md](SCIENCE_GUIDES.md),
[TUTOR.md](TUTOR.md), [Storepaket](store/README.md).

## Tatsächlich bestandene Prüfung

Der gemeinsame Schlusslauf auf dem eingefrorenen Stand besteht mit
**140 Tests in 21 Dateien, Exit 0, null Fehlern und null Skips**. Seine Quellen
blieben während der Ausführung unverändert. Enthalten sind neue Fach-/Modell-/
Tutor-/Sicherheitsfälle und bestehende Sprach-, Mikrofon-, Audiobesitz-,
Navigation- und Zehnerwerkstattregressionen.

Zusätzlich bestanden die drei fachlichen Dart-Proben (55.837 / 2.077 / 3.431
Assertions), die 126er-Lehrerprobe und die vorhandenen 64 Themenbindungstests.
Die 17 identischen Rechenfälle reproduzieren zwölf ursprüngliche Fehler und
null Fehler nach der Reparatur. Die 9.520 Generatorbeispiele wurden strukturell
geprüft, nicht sämtlich fachlich einzeln abgenommen.

Drei echte Flutter-Rasterbilder mit Originalressourcen liegen in `evidence/`.
Ihre unveränderten Schlussaufnahmen wurden visuell geprüft. Sie sind keine
Android-Screenshots und kein 3D-/FPS-/Mikrofon- oder nativer Audiobeweis.

## Integrationsfolge für Team A

1. Remote-Spitzen und aktuelle Reservierungen erneut lesen. Aktuelle Team-A-
   Arbeit und alle bisherigen Quellen/Belege erhalten; keine fremden Zweige
   zurücksetzen. Produktbasis bleibt der tatsächlich aktuelle Stand.
2. PR #575 als Voraussetzung prüfen und seine originalen Führungen samt
   Zehnerwerkstatt übernehmen. Anschließend den abgegrenzten Team-B-Diff von
   dieser Basis bis zur finalen PR-578-Spitze integrieren. Nicht nur den
   Belegcommit übernehmen: alle Produktcommits müssen erreichbar sein.
3. Die neuen vier Guide-Part-Dateien und neuen lokalen Helper mitnehmen;
   bestehende Module, Profile, Journal, Schreibtrainer und Ressourcen bleiben
   erhalten. Team B ändert keine Dependencies, Androidversionen, Signierer,
   Godot-Pins, gemeinsamen Produktionsskripte oder zentrale Navigation.
4. `EVIDENCE.md` und `final-flutter-test-files.json` verwenden und die betroffenen
   gezielten Tests auf der integrierten Quelle erneut ausführen. Neue Konflikt-
   reparaturen erfordern erneute Nachweise. Für aktuelle Storetexte die
   Hash-/Datenflussprüfung ebenfalls erneuern.
5. Danach ausschließlich den vorhandenen gemeinsamen nativen/Android-Bauweg
   verwenden, denselben finalen Commit und Tree auf GitLab prüfen und die
   bestehenden Signatur-/Paket-/PCK-/Quellen-/Android-/Update-/Geräteprüfungen
   abschließen. Team B hat keine konkurrierende Produktion gestartet.

## Noch konkret offene Veröffentlichungsvoraussetzungen

| Punkt | Fehlender Beleg oder benötigte Entscheidung | Verantwortliche Fortsetzung |
| --- | --- | --- |
| Optionale Cloud-KI und Sprache | Tatsächlicher Betreiber/Provider, Zulässigkeit des konkreten Kinderbetriebs, Verträge, Retention, Logs, Region und Löschwege; bei generativer Funktion erforderlicher In-App-Meldeweg | Team A/Betreiber: belegen und integrieren oder ungeklärte Wege im endgültigen Veröffentlichungskandidaten sperren. Die lokale Lernhilfe ist bereits funktionsfähig |
| Mikrofon/SDK-Verhalten | `onDevice`-Wunsch beweist nicht bei jedem Android-Recognizer ausschließlich lokale Ausführung; ML-Kit-Diagnostik und finale SDK-/Netzwerkwege beobachten | Team A: nativen Berechtigungs-/Recognizerpfad und tatsächlichen Kandidaten prüfen |
| Medienrechte | Erzeugungs-/Tarif-/Inputbelege je wesentlichem Meshy-Modell und endgültige Notice-Abdeckung | Betreiber/Team A: Belege beschaffen oder betroffene Medien begründet ersetzen/ausschließen; keine Rechte aus einem Ordnernamen ableiten |
| Öffentliche Datenschutzseite | Autorisiertes bestehendes Hostingziel, bestätigte öffentliche Betreiber-/Kontaktangaben und fehlende konkrete Verarbeitungsinformationen | Entwurf unter `store/privacy-draft-de.html` abschließen und auf dem bestätigten Ziel veröffentlichen |
| Storeformulare/Screenshots | Antworten und Aufnahmen des identischen endgültigen APK/AAB, tatsächliche Zielgruppe/Altersfreigabe und konsistente Data-Safety-Angaben | Team A/Betreiber nach Gesamtintegration; keine automatische öffentliche Einreichung |
| Endgültiges Produkt | Gemeinsamer Quellstand, vollständige native Ressourcen/PCK, Signatur, neue APK/AAB, Geräte-/Provider-/Leistungsnachweise | Team A entsprechend eigenem Register in PR #579 |

Die vorhandenen Elternbereiche werden nicht durch einen erfundenen neuen PIN
ersetzt. Es wird nicht behauptet, die ganze App sei offline oder der Filter
erkenne jede Person beziehungsweise jede ungeeignete Formulierung. Der frühere
VisualAid-Aufrufer im Lernbildschirm deaktivierte Remote bereits; die Reparatur
schließt eine latente Service-API-Lücke, keinen beobachteten Datenvorfall.

Die Katalogabdeckung ist kein vollständiger Volksschullehrplan, die Quellprüfung
keine Rechtefreigabe und die lokal bestandene Teilsuite keine Gesamtzulassung.
Diese Grenzen sind in den Storetexten und im Aufgabenregister ausdrücklich
berücksichtigt.
