# Lernwerkstatt – lokale interaktive Modelle

Stand: 29.11.2026. Zweite Produktwelle nach der bereits gelieferten Suchwerkstatt mit 40 Erklärstationen. Dieser Bericht trennt die neue Implementierung von den Prüfungen der ersten Welle.

## 1. Tatsächlicher Funktionsumfang

Sechs explizite Modelltypen sind an acht vorhandene Stationen gebunden. Ein Kind verändert jeweils einen fachlichen Zustand; Bild, Mengen, Gleichung und Rückmeldung werden daraus abgeleitet. Die Zuordnung steht direkt in den Guide-Metadaten. Weder Fragetext noch Lösung oder Übersetzung werden nach Schlüsselwörtern durchsucht, um ein Modell zu erraten.

| Station / vorhandene Klasse | Modell | Tatsächliche Handlung und fachlicher Zusammenhang |
|---|---|---|
| `guide-g1-ten` · 1 | Zehnerübergang, `8 + 5` | Blaue Steine vom Vorrat ins Zehnerfeld und daneben bewegen; zuerst ergänzen zwei die Acht zur Zehn, drei bleiben übrig. Zurücklegen und Neustart sind möglich. Die Gesamtmenge bleibt erhalten. |
| `guide-g2-times` · 2 | Gleiche Gruppen | Ein Tippen legt auf jeden der drei Teller genau einen Stein. Wiederholte Addition und Multiplikation zeigen denselben Zustand. Drei Vierergruppen ergeben zwölf. |
| `guide-g3-division` · 3 | Gerechtes Verteilen | Zwölf reale Modellsteine einzeln auf drei Teller verteilen. Auch eine ungleiche Aufteilung lässt sich ausprobieren und korrigieren. Der Vorrat verhindert eine dreizehnte Ablage; erst zwölf verteilte Steine in gleich großen Gruppen ergeben die Zielbeziehung. |
| `guide-g4-fraction` · 4 | Teile desselben Ganzen | Eine gleich große Fläche in zwei, vier oder acht gleich große Teile unterteilen und Teile markieren. Drei Viertel und sechs Achtel werden durch exakte ganzzahlige Kreuzmultiplikation als gleicher Anteil erkannt. Ein echter Teilungswechsel entfernt die alte Auswahl; erneutes Antippen derselben Teilung erhält sie. |
| `guide-g1-syllables` · 1 | Silben legen | Die ausdrücklich vorgegebenen Bausteine `Ba`, `na`, `ne` in beliebiger Reihenfolge legen, einzeln zurücknehmen und zu `Banane` verbinden. Das vorhandene Originalbild ergänzt das Wort. |
| `guide-g2-writing` · 2 | Satzstreifen | Die drei Wörter von `Der Hund bellt.` ordnen. Wortgrenzen und Satzpunkt bleiben sichtbar. Das Satzmodell ersetzt weder Handschrift noch Journalarbeit. |
| `guide-g3-water` · 3 | Vereinfachter Wasserkreislauf | Vorgänge in einer fachlich definierten Reihenfolge wählen; die Zeichnung zeigt Gewässer, den Weg unsichtbaren Wasserdampfs, Tröpfchen in einer Wolke und Regen. Eine falsche Reihenfolge gibt einen Hinweis und verändert den Zustand nicht. Nach dem Sammeln kann der Weg erneut beginnen. |
| `guide-g2-clock` · 2 | Analoge und digitale Uhr | Viertelstunden und Stunden vor- oder zurückstellen. Ein gemeinsamer Zeitwert bewegt beide tatsächlichen Zeiger und die digitale Anzeige. Um 3:30 liegt der Stundenzeiger zwischen 3 und 4. Die Uhr läuft über zwölf in beide Richtungen weiter. |

Die Klassen sind die vorhandenen Guide-Zuordnungen. Der neue Code behauptet keine vollständige amtliche Kompetenzabdeckung; die redaktionelle Lehrplanzuordnung aus dem Hauptkonzept bleibt eine gesonderte Aufgabe. Für die achte Station wurde die Uhr gewählt. Ein zusätzliches englisches Bild-Wort-Modell mit ungeprüften oder künstlich erzeugten Genauigkeitsbildern wurde nicht eingeführt.

## 2. Architektur und Integration

`learning_workshop_model_definitions.dart` enthält typisierte fachliche Metadaten und deren Gültigkeitsregeln. Tokenfolgen besitzen explizite Indizes; Uhrziele müssen mit den angebotenen Viertelstundenaktionen erreichbar sein. Die Uhr-Zielerklärung gehört zur jeweiligen Definition. Bruchäquivalenz akzeptiert keinen Nullnenner.

`learning_workshop_visuals.dart` ist ein lokaler Flutter-Renderer mit begrenztem Zustand. Er verwendet `QuantityBridgeBoard`, `FractionBuildBoard` und `LearningTokenWorkbench` aus dem vorhandenen Modul. Gruppen, Uhr und Wasser ergänzen diese Bausteine. Die Diagramme sind aus fachlichen Daten gezeichnet; es gibt keine gerenderten Fantasiezahlen oder Bildgeneratorabhängigkeit.

Der Guide bindet das konfigurierte Modell zwischen Lernziel und vorhandener Schritt-Erklärung ein. Modellzustand bleibt beim Scrollen innerhalb des Guides erhalten. „Modell neu starten“ setzt ausschließlich den aktuellen Selbstversuch zurück. Ein tatsächlicher Kinderprofilwechsel aktiviert die bestehende Guide-Sperre und entfernt die alte Interaktion. Die ursprünglichen Erklärschritte, Hilfen, Folgeübung, Lab-Welten, Aktivitäten, Schreibtrainer- und Journalrouten bleiben erhalten.

Kein Modell importiert Profil-, Lernstands- oder Belohnungsschreiber. Es gibt keine Speicherung eines bestandenen Modells, keinen Sterngewinn und keinen Beherrschungsnachweis durch das Ausprobieren. Die anschließend wirklich geöffnete Übung besitzt weiterhin ihren eigenen Antwortkontext.

## 3. Bedienung und technische Grenzen

Die neuen Aktionen besitzen mindestens 48 dp Zielgröße. Große Schrift wird übernommen; Teller und Aktionsleisten umbrechen bei schmaler Fläche. Analoge Zifferblätter und Flächenmodelle bleiben innerhalb ihrer verfügbaren Breite; die separate Zeitanzeige und erklärender Text sind zusätzlich lesbar. Eine Semantikbeschreibung benennt Uhrzeit, Zeiger und Wasserzustand.

Alle Modelle funktionieren mit den vorhandenen lokalen Ressourcen. Es wurden keine Pakete und keine externen Audio-, Video- oder KI-Dienste ergänzt. Die Modelle laufen ohne dauernden Animationsticker. Die größte Gruppenanordnung umfasst vier Gruppen mit maximal sechs Zielsteinen je Gruppe; die Oberfläche erzeugt beim Teilen höchstens acht Bruchteile. Ein Gerätetest muss den integrierten Android-Stand dennoch gesondert prüfen; daraus folgt keine gemessene 60-FPS-Zusage.

Der Wasserkreislauf ist eine erklärte Vereinfachung. Wasserdampf wird als unsichtbar bezeichnet; Pfeile markieren seinen Weg. Wolken können Wassertröpfchen oder Eiskristalle enthalten, und die Natur kennt weitere Wege. Das Modell ist keine Wetter- oder Strömungssimulation. Die Uhr ist ausdrücklich eine 12-Stunden-Uhr. Die Silbenstation enthält keine automatische Aussprachebewertung.

## 4. Tatsächlich abgeschlossene Verifikation

Im wiederhergestellten Checkout wurden **41 Tests erfolgreich ausgeführt**: 21 neue Modelltests, zwei neue Capture-Fälle, sechs bestehende Werkstatt-Katalogtests, acht bestehende Navigationsfälle und vier bestehende Lab-Fortschrittstests. Die letzten 18 sind erneut ausgeführte Regressionen; diese Zahl ist nicht als 41 zusätzlich zur ersten Welle neu geschriebene Tests zu lesen.

Die neuen Tests prüfen tatsächliche Taps, veränderte Werte, Vorratserhaltung, Rücknahme, Bruchteilung, Zeigerwinkel, Reihenfolgen, Profilwechsel, Scrollzustand und echte Navigation zur Folgeübung. Sechs Modelltypen wurden bei 320 dp Breite und Textskalierung 2,0 bedient; zwei zusätzlich auf breiter Fläche. Die Tests messen mindestens 48 dp Breite und Höhe für die tatsächlich betätigten Aktionen. Beim Guide-Selbstversuch blieben Tagesanzahl, Journey-Einträge, Sterne, XP und Profilklasse unverändert.

`dart analyze` für den gesamten Lab-Bereich und die drei neuen Test-/Hilfsdateien meldete **No issues found**. Im ersten Modelllauf fand ein Test einen doppelt eingeblendeten Kreislaufhinweis; die Wiederholung wurde entfernt. Der anschließend vollständig grüne Lauf wurde nach der visuellen Prüfung nochmals auf dem endgültigen Code ausgeführt. Dabei wurden die Aktionsschriften vereinheitlicht, die Uhraktionen nach Viertelstunde/Stunde gruppiert und die Ziffern über der Zeigerlinie lesbar gehalten.

**Zwei echte Flutter-Aufnahmen wurden erzeugt und geöffnet:**

- [Uhr am Telefon](evidence/workshop-model-clock-phone.png): echte Uhrstation bei 3:30 nach zwei Viertelstundentaps, 412 × 915 logische Pixel; PNG 824 × 1830 Pixel, 455.442 Bytes; SHA-256 `f4da471fcdeb216df17c157299b634f59b326d4b766e1aad5c3b1df4668e0ccc`.
- [Division auf breiter Fläche](evidence/workshop-model-division-fold.png): echte Divisionsstation mit vier Steinen auf jedem von drei Tellern nach zwölf Taps, 840 × 900 logische Pixel; PNG 1680 × 1800 Pixel, 790.133 Bytes; SHA-256 `4d8ddd706ce1cba4cc03e04b5b73b3489fcd8521d0132f83478b7c822cf1b994`.

Die Bilder zeigen den unveränderten Widgetbaum mit den vorhandenen Nunito-Schriften und Material-Symbolen. Der lange Guide ist scrollbar; eine Aufnahme bildet den sichtbaren Ausschnitt ab. Das sind keine Fotos eines Android-Geräts und kein Nachweis einer bestimmten Bildrate. Android-APK, Signatur, Integration und Gerätetour bleiben Gegenstand der übergreifenden Auslieferung.

Prüfdateien:

- `test/learning/learning_workshop_models_test.dart`
- `test/helpers/learning_workshop_model_harness.dart`
- `test/design/learning_workshop_models_capture_test.dart`

Die tatsächlichen Protokolle liegen in [workshop-model-tests.txt](evidence/workshop-model-tests.txt) und [workshop-model-analyze.txt](evidence/workshop-model-analyze.txt). Reproduktion mit der von der Integration wiederhergestellten Laufzeit:

```sh
PUB_CACHE=/tmp/lumo-nextgen-pub-cache CI=true FLUTTER_SUPPRESS_ANALYTICS=true LUMO_WORKSHOP_MODEL_CAPTURES=docs/nextgen_refresh_20261129/evidence /tmp/lumo-nextgen-flutter-sdk/bin/flutter --no-version-check test --no-pub --reporter expanded test/learning/learning_workshop_models_test.dart test/learning/learning_workshop_catalog_test.dart test/learning/learning_workshop_navigation_test.dart test/learning_lab_progress_test.dart test/design/learning_workshop_models_capture_test.dart
PUB_CACHE=/tmp/lumo-nextgen-pub-cache CI=true FLUTTER_SUPPRESS_ANALYTICS=true /tmp/lumo-nextgen-flutter-sdk/bin/cache/dart-sdk/bin/dart analyze lib/features/learning/lab test/learning/learning_workshop_models_test.dart test/helpers/learning_workshop_model_harness.dart test/design/learning_workshop_models_capture_test.dart
```

## 5. Wiederherstellungsnachweis

Die erste lokale Umgebung fiel vor dem Analyse-/Testlauf der Modellwelle aus. Die vollständig erhaltenen Patchinhalte wurden als ausdrücklich ungeprüfter WIP auf `recovery/lumo-nextgen-models-20261129` gesichert: Commit `2f9877b70df442e8e1b0e61bec114356b71df775`, Tree `c61355b8639bfbea2e54da9de4ae5280c7e9128e`, Elterncommit `af6bdda7eeeb26b54bfaac198298fd033a7640af`. Der gerettete Code entspricht den erhaltenen Patchinhalten vor abschließender Formatierung. Verlorene Formatierungsbytes oder nicht gelaufene Tests wurden nicht behauptet.

Die Integration hat diesen Stand inzwischen in den gemeinsamen Checkout auf Basis des Kandidaten 2102 übernommen. Die in diesem Bericht beschriebenen nachträglichen Modellkorrekturen und Tests entstanden erst nach dieser Wiederherstellung. Der historische WIP-Bericht bleibt als Herkunftsnachweis erhalten.

## 6. Übergabetext für die zentrale Session-Handoff

Lernwerkstatt: Acht der 40 bestehenden Erklärstationen besitzen jetzt sechs explizite lokale Modelltypen – Zehnerübergang, gleiche Gruppen/Division, Brüche, Silben/Satzstreifen, Wasserkreislauf und Uhr. Vorhandene Manipulative werden wiederverwendet; neue Zustände sind auf den Guide begrenzt und schreiben keine Beherrschung oder Belohnung. Die Klassen-/Übungsrouten bleiben erhalten. Die zweite Modellwelle wurde mit 41 erfolgreichen Tests geprüft (23 neue Fälle inklusive zwei Captures, 18 bestehende Regressionen). Analyzer für Lab und neue Tests ohne Befund. Zwei echte PNGs wurden gerendert und visuell geprüft; Berichte und Protokolle liegen in `docs/nextgen_refresh_20261129/WORKSHOP_INTERACTIVE_MODELS.md` und `evidence/workshop-model-*`. Noch keine eigenständige Android-/Gerätefreigabe aus diesem Teilauftrag. Die 68 Tests der ersten Werkstattwelle sind ein eigener, teilweise überlappender Prüfstand.
