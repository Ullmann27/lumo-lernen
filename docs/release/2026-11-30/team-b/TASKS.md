# LUMO Team B – Aufgaben, Befunde und Freigabegrenzen

Stand: 30. November 2026. Produktkorrekturen und externe Freigabevoraussetzungen
werden getrennt bewertet. Die abschließenden Rohprotokolle stehen in `EVIDENCE.md`.

| ID | Priorität | Befund/Aufgabe | Status und konkreter Nachweis |
| --- | --- | --- | --- |
| B1-01 | P1 | 145 der 238 vorhandenen Klassen-/Fach-/Einheitskombinationen ohne Workshop-Führung | Erledigt: 145 neue Führungen; 238/238 vorhandene Kombinationen ohne Duplikate. Die ursprünglichen 93 und neun Modelle sind nachweislich erhalten. `LEARNING.md` |
| B1-02 | P1 | Richtige Varianten, falsche Antworten, Großschreibung, Generatorgrenzen und Fehlerrückmeldungen | Unabhängige Antwortfixtures, struktureller Generatorsweep und gezielte Flutterprüfungen; Schlusszahlen siehe `LEARNING.md` und Rohprotokolle |
| B1-03 | P2 | Interaktive Wort-, Silben- und Satzarbeit | Sieben neue Sprachmodelle mit vorhandenen Bildern; bestehende neun Modelle erhalten |
| B2-01 | P1 | Latenter VisualAid-Service konnte bei direktem aktiviertem Aufruf Namen/Aufgaben an `/visual-aid` senden und fremde Antwortbilder übernehmen | Entfernt, funktionierende lokale Bildhilfe eingesetzt, Negativnetzwerk- und Arithmetikprüfung bestanden. Der vorhandene `learning_content`-Aufrufer deaktivierte Remote bereits; kein tatsächlicher Kinderupload beobachtet. `TUTOR.md` |
| B2-02 | P1 | Baby LUMO mit kontrollierter Sprachausgabe im Workshop | Implementiert; 90 Tests im B2-Block bestanden, einschließlich bestehender Voice-/Mikrofon-/Navigation-/Modellregressionen und zwei Rasterbildern |
| B2-03 | P1 | Freitextverlauf/Extras und servergenerierte Aufgaben unzureichend begrenzt | Rollen, Länge, Sicherheitsprüfung und bekannte Profilnamen berücksichtigt; Erklärungen/Choices/Bildhinweise geprüft. Kein vollständiger PII- oder Providerbeweis |
| B2-04 | P1 | Lokales Lehrerrechnen löste falsche Teilstrings und konnte bei sehr langen Zahlen werfen | Zwölf fehlschlagende Fälle im ursprünglichen 17er-Test reproduziert; vollständiger Parser und Grenzen repariert. Erweiterte 126er-Probe bestanden |
| B2-05 | P1 | Lehrerbilder verwendeten extern erzeugte URLs | Durch vorhandene lokale Lernbilder ersetzt. Auch bei aktiviertem Online-KI-Schalter kein Bildnetzaufruf im Widgettest; unbekannte Motive werden nicht erfunden |
| B2-06 | P1 | Sicherheitsfilter konnte durch lokalen Bild-/Brain-Sofortpfad umgangen werden | Gemeinsame Sicherheitsentscheidung vor beiden Pfaden. Vier neue KI-an/aus-Tests bestanden |
| B2-07 | P1 | Wartende Onlineantwort blieb nach Freigabeänderung gültig | Aktive Anfrage wird geschlossen und alte Antwort verworfen; drei Widerrufsvarianten geprüft |
| B2-08 | P1 | Späte Teacher-Antwort konnte neuere fremde Sprache ersetzen | Automatische Sprache greift nur bei unverändertem Transportbesitz und freiem Player; negative und positive Kontrolle bestanden |
| B2-09 | P2 | Kleine Teacher-Bedienfläche und Profil-/Bewegungsgrenzen | Zurück-/Sendenflächen, Semantik und reduzierte Bewegung verbessert; vier lokale UI-/Profil-/Bild-/Layoutfälle bestanden; final zusammen mit neun Guardfällen auf eingefrorener Quelle erneut bestanden |
| B3-01 | P1 | Alte Datenschutzdatei passt teilweise nicht zu TTS/OCR/Netzwerk | 14 Datenwege mit Quellbelegen und Grenzen dokumentiert; neue vollständige Datenschutzfassung als Entwurf. Die alte `PRIVACY.md` gilt nicht als neue Erklärung |
| B3-02 | P1 | Medien-/Abhängigkeitenrechte und Storeanforderungen | 677 Hostassets, 3.424 native Assetmetadaten, 1.609 weitere Medien und 103 Lockpakete erfasst; alle 99 Hosted-Archive gegen Lock geprüft. `store/README.md` |
| B3-03 | P2 | DE/EN-Texte, Prüferinformationen, Formularvorbereitung | Vorbereitet und technisch validiert. Keine erfundenen Kontakte, Rechtsgrundlagen, URLs oder Providerzusagen |
| RELEASE-01 | P0 Freigabevoraussetzung | Optionaler Cloud-/KI-Betrieb für Kinder | Konkrete Providerverträge, Datenverarbeitung, Inhaltsgrenzen und erforderlicher In-App-Meldeweg nicht abschließend belegt. Lokale Lernhilfe vorhanden; endgültigen Kandidaten entsprechend konfigurieren bzw. ungeklärte Wege vor Veröffentlichung sperren |
| RELEASE-02 | P0 Freigabevoraussetzung | Wesentliche externe Medienrechte | Fehlende erzeugungsbezogene Meshy-/Input-/Tarifbelege und finale Notices klären oder betroffene Medien begründet ersetzen/ausschließen. `store/LICENSE_REVIEW.md` |
| RELEASE-03 | P0 Freigabevoraussetzung | Öffentliche Datenschutzseite und endgültige Storeangaben | Bestehendes autorisiertes Hostingziel, öffentliche Kontaktangaben, tatsächliche Betreiber-/Provider-/Speicherangaben fehlen für den Abschluss. Entwurf vollständig vorbereitet |
| COORD-01 | P1 | Dauerhaft erreichbare Übergabe | PR #578 und mehrere nicht erzwungene Remote-Checkpoints vorhanden; Team A bestätigt Rolle in PR #579. Kein Überschreiben fremder Arbeit |
| QA-01 | P1 | Echte gezielte Ausführung auf Originalabhängigkeiten | Abschluss auf 34a9a3e: 140/140 Tests in 21 Dateien, 0 Fehler/Skips; 1.869 gehashte Inputs vor/nach unverändert. Flutter 3.44.9/Dart 3.12.2, unveränderter Lock. `EVIDENCE.md` |

## Bei Team A verbleibende technische Abnahme

PR #575 und diese Änderungen mit dem aktuellen Team-A-Quellstand verbinden,
betroffene Prüfungen nach Integration wiederholen, identischen Commit/Tree auf
GitLab prüfen, tatsächliche PCK-/APK-/AAB-Bytes und Signatur nachweisen und die
Android-/Update-/Offline-/Fold-/Performanceprüfungen durchführen. Die genauen
Team-A-Gates stehen in dessen eigenem `TASKS.md`; sie werden hier nicht als
bereits bestanden ausgegeben.
