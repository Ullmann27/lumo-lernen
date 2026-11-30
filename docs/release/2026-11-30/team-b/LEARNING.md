# B1 – Lerninhalte und Lernwerkstatt

Stand: **30. November 2026**. Ausgangsstand: `6ca8a0182dd932994e0e6cdadb49e6eb3df894e3` aus PR #575. Arbeitszweig: `release/team-b-learning-tutor-store-20261130`.

## Ergebnis und überprüfbare Grenze

Die vorhandene Lernwerkstatt enthält jetzt **238 Führungen für exakt 238 vorhandene Kombinationen aus Klasse, Fach und Einheit**. Die 145 zuvor fehlenden Führungen wurden in der bestehenden Architektur ergänzt. Die ursprünglichen 93 Führungen bleiben erhalten. Es gibt im geprüften Katalog weder eine fehlende noch eine doppelt belegte Kombination. Die Klassenverteilung beträgt **70 / 59 / 56 / 53**.

Diese Zahl bezeichnet die Abdeckung des bereits vorhandenen App-Katalogs. Sie bedeutet **keine vollständige Abdeckung aller Kompetenzbereiche des österreichischen Volksschullehrplans**, keine pädagogische Zertifizierung und keinen gemessenen Lernerfolg. Jede neue Führung behandelt ein konkretes Beispiel einer Katalogeinheit. Eine einzelne Kontrollfrage ist kein Nachweis, dass ein Kind eine ganze Einheit beherrscht.

### Verteilung

| Fach im vorhandenen Katalog | Vorher | Ergänzt | Jetzt |
|---|---:|---:|---:|
| Mathematik | 65 | 0 | 65 |
| Deutsch | 4 | 35 | 39 |
| Lesen | 4 | 16 | 20 |
| Rechtschreibung | 4 | 24 | 28 |
| Schreiben | 4 | 16 | 20 |
| Sachunterricht | 4 | 34 | 38 |
| Englisch | 4 | 17 | 21 |
| Logik | 4 | 3 | 7 |
| **Gesamt** | **93** | **145** | **238** |

Die 34 Sachunterrichtsführungen wurden von B3 verfasst und von B1 unabhängig gegengelesen. Ihre konkrete Auswahl und die recherchierten naturkundlichen, geografischen und historischen Primärquellen stehen in [SCIENCE_GUIDES.md](SCIENCE_GUIDES.md). B1 registriert sämtliche Ergänzungen zentral in `learning_workshop_catalog.dart`.

## Was implementiert wurde

Vier zusätzliche lokale Katalogteile verwenden unverändert `WorkshopGuide`, `WorkshopStep`, `WorkshopResponseHint` und die vorhandene Antwortprüfung:

| Datei | Inhalt |
|---|---|
| `lib/features/learning/lab/learning_workshop_language_guides.dart` | 16 Lesen, 17 Englisch, 3 Logik; sieben interaktive Tokenmodelle |
| `lib/features/learning/lab/learning_workshop_german_guides.dart` | 35 Deutschführungen von Laut-/Buchstabenunterscheidung bis Satzgliedern und Zeitformen |
| `lib/features/learning/lab/learning_workshop_writing_guides.dart` | 24 Rechtschreib- und 16 Schreibvorbereitungsführungen |
| `lib/features/learning/lab/learning_workshop_science_guides.dart` | 34 Sachunterrichtsführungen von einfachen Beobachtungen bis Diagrammen und Österreich-Zuordnungen |

Jede neue Führung hat drei ausgearbeitete Hauptschritte, zwei alternative Schritte, ein begrenztes Lernziel, eine konkrete Kontrollfrage, ausdrücklich zugelassene Antworten, eine Begründung und Hinweise zu bestimmten Fehlantworten. Es wurde kein paralleles Curriculum- oder Auswertungssystem eingeführt. Die vorhandenen Übungsziele werden mit unveränderten Fach-/Einheitsschlüsseln erreicht.

Die sieben neuen interaktiven Modelle verwenden den vorhandenen Tokenbaustein: **Katze, Banane, Elefant, Karotte, „This is a ball.“, „I can swim.“ und „Can you help me?“**. Die vier Wörter werden aus echten Silben zusammengesetzt; die drei englischen Sätze aus Wörtern mit sichtbaren Abständen. Verwendete Bildnamen greifen auf die vorhandene LUMO-Objektdarstellung zurück. Es wurden keine neuen fremden Bilder oder zusätzlichen Laufzeitabhängigkeiten eingeführt.

### Antwortverhalten und Bewertungsgrenzen

Wortschatz- und Inhaltsfragen akzeptieren die vorhandene unempfindliche Behandlung von Großschreibung, überflüssigen äußeren Leerzeichen und optionalen Satzendzeichen. Plausible Varianten werden ausdrücklich aufgelistet. Beispielsweise sind bei der englischen Regenaufgabe gerade und typografische Apostrophe sowie die ausgeschriebene Form berücksichtigt. Bei offenen Leseantworten werden passende vollständige Sätze akzeptiert, soweit sie in den geprüften Varianten enthalten sind. Andere Aufgaben nennen ausdrücklich das erwartete Format, etwa nur den Namen oder die Tageszahl mit Monatsnamen. Es gibt keine semantische Freitextbewertung beliebiger Antworten.

**Zwölf Checkpoints prüfen absichtlich Groß-/Kleinschreibung oder genaues Abschreiben.** Sie setzen das vorhandene `caseSensitive` ein. Dadurch kann etwa `hund` nicht die verlangte Form `Hund` ersetzen; beim Abschreiben wird ein fehlender Punkt nicht stillschweigend entfernt. Rechtschreibregeln werden auf passende Wörter und Kontexte begrenzt: Nicht jeder lange Vokal verlangt ein h oder einen Doppelvokal, `Rad` und `Rat` sind verschiedene existierende Wörter, und `nämlich` behält selbstverständlich das h seiner Schlussgruppe ch.

Bei den 16 Schreibvorbereitungen prüft die Texteingabe ausschließlich Zeichen, Wörter, Zahlen oder das Verständnis einer Arbeitsanweisung. Sie bewertet **weder Stiftbewegung noch Handschriftqualität oder Motorik**. Das tatsächliche Nachspuren und Zeichnen wird auf die vorhandenen Schreibbereiche bezogen. Der Schreibtrainer und der Journal-Editor wurden nicht geändert. Die Übungen stellen keine automatisierte Diagnose oder Leistungsbeurteilung dar.

## Gegenprüfung und behobene Befunde

B2 hat die 36 Sprach-/Logikführungen, deren sieben Tokenmodelle und die 35 Deutschführungen unabhängig gelesen. B3 hat die 40 Rechtschreib-/Schreibvorbereitungen und zusätzlich die 35 Deutschführungen unabhängig gelesen. B1 hat alle 34 Sachunterrichtsführungen einschließlich ihrer Kontrollfragen, Lösungen und Erklärungen unabhängig gelesen. Das sind interne Agentenreviews, keine externe fachpädagogische Abnahme.

Aus diesen Reviews und der erneuten Autorenkontrolle wurden unter anderem folgende konkrete Verbesserungen übernommen:

- Die Leseaufgabe zu einer mitgenommenen Trinkflasche prüft nun tatsächlich den behandelten Grund, nicht nur den Getränkenamen. Vollständige richtige Antwortsätze zu Garten, Tisch und Stiftübergabe wurden ergänzt.
- Grammatikformulierungen zum Perfekt und zu zusammengesetzten Nomen wurden berichtigt; besprochene Wortgruppen sind als solche kenntlich gemacht.
- Der Titel zur Vorlage „Mia malt.“ nennt korrekt zwei Wörter. `heute` wird nicht mit dem grammatischen Begriff „Zeitwort“ für ein Verb verwechselt.
- Die Sachunterrichtsaufgabe zum Monatswechsel verlangt ausdrücklich Tageszahl und Monatsnamen. Beim Schmetterling ist auch „das Puppenstadium“ zulässig. Die Diagrammfrage nennt beide verglichenen Pflanzenmengen.
- Das Kontinentbeispiel bezeichnet seine verwendete Einteilung ausdrücklich als Schulmodell. Nord- und Südamerika erhalten getrennte Darstellungsbausteine. Eine bestimmte Kontinentenzahl wird nicht als einzig mögliche Einteilung behauptet.

Nach den Korrekturen blieb in den 145 neu verfassten Kontrollfragen kein konkret festgestellter falscher Lösungswert offen. Dies ist eine Aussage über den durchgeführten Review, kein Beweis der Fehlerfreiheit sämtlicher möglicher Lerninteraktionen.

## Tatsächlich ausgeführte Prüfungen

Umgebung: Dart **3.12.2 stable**, Linux x64; vorhandene lokale Flutter-Installation. Es wurden keine Android-/Godot-Builds gestartet. Der Flutter-Testslot war mit der Teamkoordination exklusiv abgestimmt.

| Prüfung | Beobachtetes Ergebnis | Rohbeleg |
|---|---|---|
| Sprach-/Logikprobe, reale Produktimporte | **55.837 Prüfungen bestanden**; 36 explizite richtige/falsche Antwortpaare; 48/48 Lesen-/Englisch-/Logikkombinationen; sieben Modelle und sämtliche 74 möglichen Tokenanordnungen | [b1-language-probe.json](evidence/b1-language-probe.json) |
| Deutsch-/Schreibprobe | **2.077 Prüfungen bestanden**; 75 explizite richtige/falsche Antwortpaare; 12 strikte Schreibcheckpoints; 87/87 vorhandene Fachkombinationen | [b1-german-writing-probe.json](evidence/b1-german-writing-probe.json) |
| Sachunterricht und Gesamtkatalog | **3.431 Prüfungen bestanden**; 34 explizite Antwortpaare; 38/38 Sachunterrichtskombinationen; 238/238 Gesamtkatalog, keine doppelten Kombinationen; ursprüngliche 93 Guides und neun Modelle registriert | [b1-science-catalog-probe.json](evidence/b1-science-catalog-probe.json) |
| Gezielter Flutterblock, sechs Testdateien | **37 Tests bestanden, Exitcode 0** | [b1-flutter-focused.log](evidence/b1-flutter-focused.log) |
| Originaldateien/geschützte Schreib- und Journalbereiche | **27 Dateien byteidentisch zum Ausgangscommit**, darunter die zwei Original-Guide-Dateien mit insgesamt 93 IDs, die ursprünglichen Modelldefinitionen und deren Darstellung | [b1-source-manifest.json](evidence/b1-source-manifest.json) |

Die Generatorprüfung ist Teil der Sprachprobe: **238 Kombinationen × fünf Seeds × acht Aufgaben = 9.520 erzeugte Aufgaben**. Geprüft wurden exakte Klassen-/Fach-/Einheitsidentität, befüllte Inhalte, Antwortoptionen, eindeutige akzeptierte Antwortkarte und der vorhandene `TaskQualityGuard`. Die **880 Freieingabe-/Nachspuraufgaben** wurden entsprechend ihrem tatsächlichen Eingabetyp behandelt. Diese Prüfung ist eine Struktur- und Konsistenzprüfung; sie ist **keine vollständige menschliche Fachprüfung aller 9.520 Aufgabentexte**. Der Generator selbst wurde durch B1 nicht geändert. Die gesonderten gefundenen Rechenparserprobleme im lokalen Lehrerbereich hat die Teamkoordination übernommen; deren Nachweise gehören in den zentralen Bericht.

Der Flutterblock enthält die bestehenden Katalog- und Modelltests sowie drei neue Inhaltswrapper und einen neuen Interaktionstest für die sieben zusätzlichen Tokenmodelle. Jedes neue Modell wurde mit echten Pointer-Taps bei **320 dp Breite und Textskalierung 2** falsch zusammengesetzt, zurückgesetzt, richtig zusammengesetzt und erneut zurückgesetzt. Der vorhandene Testhelfer prüft dabei erreichbare Touchflächen von mindestens **48 × 48 dp**. Es trat in diesen Tests keine Layout-/Widgetausnahme auf. Die alten Prüfungen für Modellzustand, Profilwechsel und unveränderte Lernwerte liefen ebenfalls erfolgreich. Dies ist kein Nachweis für reale Android-Bildrate, alle Gerätegrößen oder den gesamten Appablauf.

Zwei frühe Fehler lagen in selbst geschriebenen Testerwartungen: Die Gesamtzahl der Tokenpermutationen war zunächst mit 92 statt 74 angesetzt; die Summe der Deutsch-/Rechtschreib-/Schreibkombinationen zunächst mit 88 statt 87. Beide Erwartungen wurden anhand der tatsächlichen Daten korrigiert und die Prüfungen erneut erfolgreich ausgeführt. Es wurde kein fehlgeschlagener Lauf als bestanden bezeichnet.

### Reproduktion

Aus dem Repository mit eingerichteter Flutter-Umgebung:

```bash
dart test/learning/learning_workshop_language_probe.dart
dart test/learning/learning_workshop_german_writing_probe.dart
dart test/learning/learning_workshop_science_probe.dart
flutter test --no-pub --concurrency=1 --reporter=expanded \
  test/learning/learning_workshop_catalog_test.dart \
  test/learning/learning_workshop_models_test.dart \
  test/learning/learning_workshop_language_coverage_test.dart \
  test/learning/learning_workshop_german_writing_coverage_test.dart \
  test/learning/learning_workshop_science_coverage_test.dart \
  test/learning/learning_workshop_language_models_test.dart
```

Die eingefrorenen 14 B1-Produkt-/Testdateien haben den im Manifest aus ihren sortierten Pfad-/SHA256-Paaren gebildeten Gesamtabdruck:

`6efc9e6598e45442f88a20aff9fd6f2a382551929072f5619b9df03ece3056c5`

Dieser Abdruck identifiziert die überprüften Dateien. Er ist kein Git-Commit und kein signierter Release. Den endgültigen Commit und die Übernahme koordiniert Root.

## Österreichischer Lehrplan und fachliche Primärquellen

Abrufdatum der folgenden Recherche: **30. November 2026**. Es wurden die tatsächlichen Quellen geöffnet; Umfang und Schlussfolgerungen bleiben begrenzt.

1. **[BMB: Volksschul-Lehrplan](https://www.bmb.gv.at/Themen/schule/schulpraxis/lp/lp_vs.html)** und die dort verlinkte **[aktuelle RIS-Anlage A, Lehrplan der Volksschule](https://www.ris.bka.gv.at/NormDokument.wxe?Abfrage=Bundesnormen&Anlage=1&Artikel=&Gesetzesnummer=10009275&Paragraf=&Uebergangsrecht=)**. Die gelesenen Deutschabschnitte unterscheiden unter anderem Lesen, Verfassen von Texten sowie (Recht-)Schreiben und Sprachbetrachtung; sie behandeln Lesestrategien, Überarbeiten, orthografische Strategien, Wortbildung, Zeitformen und Satzglieder. Die Ergänzungen bieten dazu begrenzte Beispiele. Es wurde keine vollständige Zuordnung jeder offiziellen Kompetenz zu allen Appinhalten oder zu jeder Schulstufe erstellt. Gerade Textproduktion, Gesprächshandeln, Leseflüssigkeit und Handschrift können durch die neuen kurzen Texteingaben nicht umfassend geprüft werden.
2. **[BMB: Rechtschreibung](https://www.bmb.gv.at/Themen/schule/schulpraxis/ba/rechtschreibung.html)** sowie **[Rat für deutsche Rechtschreibung: aktuelles Regelwerk](https://www.rechtschreibrat.com/regeln-und-woerterverzeichnis/)**. Verwendet wurde das recherchierte Amtliche Regelwerk 2024 als fachlicher Rahmen, keine frei erfundene Rechtschreibnorm.
3. **[IDS/grammis: Laut-Buchstaben-Zuordnung](https://grammis.ids-mannheim.de/rechtschreibung/6144)**, **[Groß-/Kleinschreibung](https://grammis.ids-mannheim.de/rechtschreibung/6161)** und **[Substantivierungen, insbesondere § 57](https://grammis.ids-mannheim.de/rechtschreibung/6194)**. Sie stützen die Unterscheidung von Buchstaben und Lauten sowie die kontextbezogenen Großschreibbeispiele wie `nach dem Spielen` und `etwas Schönes`. Die Regelwerkparagraphen werden hier als Sprachregeln angeführt, nicht als juristische Einzelfallberatung.
4. **[Ophuis-Cox et al., 2024: The effects of summarization and factual retrieval practice on text comprehension and text retention in elementary education](https://pubmed.ncbi.nlm.nih.gov/38127533/)**, DOI [10.1037/xap0000507](https://doi.org/10.1037/xap0000507). Gelesen wurde der Originalabstract. Das Experiment mit 57 Dritt-/Viertklasskindern trennt Behalten und Textverständnis: Faktenabruf begünstigte das Behalten; Zusammenfassen zeigte gegenüber Faktenabruf Vorteile beim Verständnis, gegenüber erneutem Lesen keinen entsprechenden Unterschied. Daraus wird hier die begrenzte Gestaltungsentscheidung abgeleitet, konkrete Verständnisbeispiele und Begründungen mit kurzen Selbstkontrollen zu verbinden. Die Studie untersucht diese LUMO-Version nicht und begründet keine Wirksamkeitsgarantie.
5. **Sachunterricht:** Die 21 konkreten Primärquellen und die jeweilige Verwendung stehen in [SCIENCE_GUIDES.md](SCIENCE_GUIDES.md). Eigene Kalender-, Abstimmungs-, Wettertabellen- und Pflanzenzahlen sind als Beispiele erkennbar, nicht als echte Messdaten oder persönliche Kinderdaten.

Die neuen Inhalte funktionieren lokal mit vorhandenen Widgets und gespeicherten Katalogdaten. Aussprache, freie Textqualität, Handschrift und umfassende Kompetenzentwicklung benötigen andere Formen der Beobachtung und Prüfung. Die Fertigstellung des B1-Pakets lässt die Gesamtfreigabe, Android-/Gerätetests, Storeangaben und externe pädagogische Abnahme ausdrücklich bei den dafür vorgesehenen Arbeitspaketen.
