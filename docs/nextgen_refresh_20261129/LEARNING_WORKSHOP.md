# LUMO Lernen und Lernwerkstatt – Audit, Umsetzung und Ausbauplan

**Stand:** 29. November 2026. **Untersuchte Ausgangsrevision:** `15dd5623ff1ed1152a87f2575af5b612df6fe53f`. Dieser Bericht unterscheidet den untersuchten Bestand, den tatsächlich implementierten Ausbau und weitere Produktionsaufträge. Die Klassenangaben im Angebot sind keine Behauptung einer vollständig geprüften Lehrplanabdeckung.

## 1. Ergebnis und wichtigste Entscheidung

Die vorhandene Lernwerkstatt besitzt bereits einen sorgfältig entwickelten interaktiven Lernablauf, aber nur sechs spezialisierte Themenwelten. Gleichzeitig enthält die App erheblich mehr Übungsstoff, interaktive Module und praktische Projekte, die von diesem Einstieg aus bislang nicht zusammenhängend erschlossen waren. Deshalb wird der bestehende Lernablauf erhalten und um ein gemeinsames, durchsuchbares Lernzentrum ergänzt.

**Tatsächlich umgesetzt:** ein neuer Werkstatt-Einstieg mit Suche, Klassen-, Fach- und Angebotsfilter; **40 vollständig ausgearbeitete lokale Erklärstationen mit 120 Lernschritten**, jeweils einem konkreten Selbstversuch, einem Hinweis und einer erklärten Lösung; direkte Wege zu den vorhandenen Lernmodellen, interaktiven Modulen, Übungen und praktischen Aktivitäten. Die Erklärstationen sind Text- und Schrittangebote mit visualisierten Wort-/Zahlenbausteinen. Sie sind keine fertig produzierten Videos und keine neuen 3D-Lernmodelle.

Der Ausbau benötigt keinen zusätzlichen Cloudanbieter, keine neue Bibliothek, keine Kontoanmeldung und keine Medien-Downloads. Anschauen oder Beantworten eines Beispiels erzeugt keinen Beherrschungsnachweis. Beim Stöbern in einer anderen Klasse bleibt die Profilklasse unverändert.

## 2. Nachgewiesener Bestand

| Bereich | Im Quellstand nachgewiesen | Konsequenz |
|---|---|---|
| Spezialisierte Lernwerkstatt | 6 `LabTopic`-Welten, zusammen 35 `LabProblem`-Objekte | Inhaltlich schmal; technisch wertvoll und zu erhalten |
| Lernablauf | Beispiel, Modell bauen, neue Aufgabe, Transfer, Rückblick | Ausbau auf dieser Grundlage statt paralleler Lernstandslogik |
| Hilfen | Fünf ausformulierte Hinweise je LabProblem; Unterstützung wird im bestehenden Lauf berücksichtigt | Hilfe darf die anschließende Eigenleistung nicht vortäuschen |
| Interaktive Module | 20 registrierte Themen-IDs mit vorhandenen Ziel-Widgets | Gemeinsamer Einstieg ist möglich; zwei IDs können dieselbe fachlich passende Screen-Klasse verwenden |
| Praktische Aktivitäten | 60 Projekte/Aktivitäten, 15 pro Klasse, in 8 Themen-/Fachbereichen | Nicht neu erfinden oder in Multiple Choice umwandeln |
| Lokale freie Übungsziele | 238 Kombinationen aus Klasse, Fach und Thema bei `currentGradeOnly: true` | Suchbar machen; die Zahl beschreibt vorhandene Softwareangebote, keine amtlich bestätigte Vollständigkeit |
| Schreib- und Journalfunktionen | Vorhandene Schreib-Renderer und Journal-Zugänge | Modular verlinken und erhalten |
| Profil- und Fortschrittslogik | Bestehende Profil-Leases, Generationenprüfung, Lernstandsdatensätze und separate freie Übungsabläufe | Keine zweite Klassenmutation oder ungesicherte Fortschrittsmigration einführen |

**Primäre Codebelege:** [Lab-Katalog](../../lib/features/learning/lab/learning_lab_catalog.dart), [bestehender Lab-Ablauf](../../lib/features/learning/lab/learning_lab_screen.dart), [Modulregistrierung](../../lib/features/learning_modules/learning_module_registry.dart), [Aktivitätskatalog](../../lib/core/curriculum/primary_activity_catalog.dart), [Aufgabengenerator und verfügbare Themen](../../lib/core/school_exercise_generator.dart), [freie klassenübergreifende Übung](../../lib/features/learning/cross_grade_practice_screen.dart).

Die sechs Lernwelten sind Zehnerbrücke, Wortwerkstatt, Englisch, Natur/Wasser, Bruchteile und Muster. Die genaue Verteilung der 35 Aufgaben lautet 8/6/6/4/6/5. Bruchteile setzen im vorhandenen Lab die 4. Klasse voraus, die englische Lab-Welt die 2. Klasse. Diese Schranken wurden nicht entfernt. Ein jüngeres Kind kann eine lokale Erklärstation einer anderen Klasse ansehen; daraus entsteht keine Umstufung des Kinderprofils.

### Ehrliche Schwächen

1. **Entdeckung und Orientierung:** Die sechs Welten suggerieren einen viel kleineren Umfang als tatsächlich in den übrigen Lernmodulen vorhanden ist. Ein Kind braucht einen thematischen Einstieg, auch wenn es den Namen eines Moduls nicht kennt.
2. **Erklärtiefe:** Eine verfügbare Übung ist noch keine gute Erklärung. Selbst nach diesem Ausbau haben viele der 238 Ziele noch keine eigene neue Erklärstation und kein individuell passendes visuelles Lernmodell.
3. **Facharchitektur:** Deutsch, Lesen, Schreiben und Rechtschreibung sind für Kinder hilfreiche Einstiege. Für eine spätere Kompetenzbilanz müssen sie auf gemeinsame sprachliche Kompetenzen abgebildet werden, damit dieselbe Leistung nicht mehrfach gezählt wird.
4. **Voraussetzungen:** Ein vollständiger geprüfter Voraussetzungenbaum für alle Themen fehlt. Klassen allein beschreiben keine Verständnislücke.
5. **Medien:** Die neuen Stationen können lokal gelesen und schrittweise bedient werden. Eine neue vertonte oder animierte Videobibliothek wurde nicht produziert.
6. **Fachfreigabe:** Technische Korrektheit, klassengerechte Darstellung und 238 erreichbare Ziele ersetzen keine vollständige fachdidaktische Redaktion mit überprüfter Zuordnung jedes Inhalts zum österreichischen Lehrplan.
7. **Visuelle Tiefe:** Lesbarkeit, klare Flächen und konsistente Fachfarben sind verbessert. Fachspezifische neue Manipulative, hochwertige Illustrationen und Baby-Lumo-Szenen bleiben konkrete Produktionsarbeit.

## 3. Österreichischer Bezugsrahmen

### Geprüfte Primärquellen

| Quelle | Verwendung und Einschränkung |
|---|---|
| [RIS: konsolidierte Lehrplanverordnung](https://www.ris.bka.gv.at/GeltendeFassung.wxe?Abfrage=Bundesnormen&Gesetzesnummer=10009275) und [Anlage A](https://www.ris.bka.gv.at/NormDokument.wxe?Abfrage=Bundesnormen&Anlage=1&Gesetzesnummer=10009275) | Am 29.11.2026 geöffnet. Schulart, Fachbezeichnungen, Kompetenzbereiche und Klassenprogression geprüft. Die Gesamtverordnung enthält weitere Schularten und besondere Angebote; deren Inhalte dürfen nicht versehentlich dem Regelunterricht zugeschrieben werden. |
| [Pädagogik-Paket: Lehrpläne neu, FAQ](https://paedagogikpaket.at/massnahmen/lehrplaene-neu/faq.html) | Amtliche Erläuterung der gestuften Einführung ab 2023/24 bis zur vollständigen Umsetzung 2026/27. |
| [Amtliche Materialien für die 1.–4. Schulstufe](https://www.paedagogik-paket.at/massnahmen/lehrplaene-neu/materialien-zu-den-unterrichtsgegenst%C3%A4nden/65-1-4-schulstufe.html) | Verzeichnis der Fachmaterialien. Einzelne weiterführende Downloads führten zu einer Anmeldung; diese Dokumente werden nicht als gelesen oder geprüft ausgegeben. |
| [BMB-Informationsblatt Lebende Fremdsprache, Oktober 2024](https://www.bildung-stmk.gv.at/dam/jcr:f73b71e8-525a-4b35-974a-3c1b0db925d2/Infoblatt%20Lebende%20Fremdsprache%20Volksschu(9c2e33e).pdf) | Einordnung des Fremdsprachenangebots und der vier Fertigkeiten. Das Dokument ist über die Bildungsdirektion Steiermark abrufbar; Datierung nach Dokumentinhalt. |

**Verifizierte Einordnung:** Die neuen Lehrpläne erreichen 2026/27 die vierte Volksschulklasse. In Mathematik sind Zahlen/Daten, Operationen, Größen sowie Ebene/Raum miteinander und mit Problemlösen, Darstellen und Begründen zu verbinden. Sachunterricht umfasst soziale, naturwissenschaftliche, geografische, historische, technische und wirtschaftliche Perspektiven. Konkrete Bruchvorstellungen gehören zur 4. Klasse; besonders kleine Nenner wie 2, 4 und 8 sind dafür geeignet. Ein allgemeiner Dezimalrechenlehrgang wurde hier nicht als verpflichtender Volksschulkern nachgewiesen. Die entsprechende Station und ihre Übungskarte sind daher ausdrücklich freiwillige Vertiefung. Im regulären Fremdsprachenangebot ist Englisch eine mögliche Sprache. Hören, Sprechen, Lesen und Schreiben gehören zusammen; die 3. Klasse wird seit 2025/26, die 4. seit 2026/27 als Pflichtgegenstand geführt. Der besondere Lehrplan für zweisprachige Klassen darf damit nicht vermischt werden.

**Redaktionelle Entscheidung:** LUMO behält seine kinderfreundlichen acht digitalen Einstiege. „Logik“ wird als fachübergreifendes Denkangebot geführt. Musik, Kunst und Gestaltung, Technik und Design, Bewegung und Sport sowie Verkehrs- und Mobilitätsbildung erhalten passende praktische Aufgaben. Die darunterliegende Kompetenzzuordnung wird in einem eigenen redaktionellen Arbeitspaket geprüft; keine automatische Gleichsetzung von App-Fach und Pflichtgegenstand.

## 4. Implementierter Umfang

### 4.1 Neuer Einstieg

Der überarbeitete [LearningLabHub](../../lib/features/learning/lab/learning_lab_hub.dart) bündelt fünf tatsächlich vorhandene Angebotsarten:

- **Lernmodelle:** die bestehenden sechs spezialisierten Welten mit ihren vorhandenen Phasen und Fortschrittsregeln.
- **Erklärstationen:** 40 neue lokale Schrittfolgen.
- **Interaktive Module:** vorhandene Registry-Ziele, nur für die tatsächliche Profilklasse freigeschaltet, weil ihre ursprünglichen Speicherpfade profilbezogen sind.
- **Aktivitäten und Projekte:** die 60 vorhandenen Arbeitsaufträge mit unverändertem Journalzugang.
- **Freie Übungen:** konkrete vorhandene Klasse/Fach/Thema-Ziele über `CrossGradePracticeScreen`.

Die Suche berücksichtigt Titel, Fach, Thema, Lernziel und bei Aktivitäten auch Arbeitsauftrag und Kompetenztext. Mehrere Suchwörter müssen gemeinsam passen. Groß-/Kleinschreibung, Umlaute, verbreitete Umschreibungen und „Brüche“/„Bruch“ werden vereinheitlicht. Eine erfolglose Suche zeigt einen verständlichen Zustand mit Rückkehr zu den Angeboten der gewählten Klasse; sie erfindet kein Ergebnis.

Die Auswahl der Klasse verändert ausschließlich die Ansicht. Ein klarer Hinweis erscheint beim Stöbern außerhalb der Profilklasse. Themenkarten haben einen Fachakzent, eine konkrete Zielbeschreibung und eine eindeutige Aktion. Auf breiteren Flächen erscheinen zwei Spalten; bei hoher Textvergrößerung fällt das Layout wieder auf eine Spalte zurück. Es gibt keine Liste nur angekündigter, funktionsloser Schaltflächen.

### 4.2 Tatsächlicher Angebotsumfang je Profilklasse

| Klasse | Bestehende zugängliche Lab-Welten | Neue Erklärstationen | Bestehende direkte Module | Bestehende Aktivitäten | Bestehende freie Themen | Sichtbare Angebote bei gleicher Profilklasse |
|---|---:|---:|---:|---:|---:|---:|
| 1 | 4 | 10 | 7 | 15 | 70 | 106 |
| 2 | 5 | 10 | 9 | 15 | 59 | 98 |
| 3 | 5 | 10 | 3 | 15 | 56 | 89 |
| 4 | 6 | 10 | 1 | 15 | 53 | 85 |

Die Lab-Welten werden in mehreren Klassen wieder angeboten und dürfen nicht als zusätzliche neue Welten addiert werden. Die Gesamtzahl einer Klasse ist eine Zahl von Zugängen: Eine Erklärstation und die nachfolgende Übung können dasselbe Thema behandeln. Bei einer anderen Profilklasse können geschützte native Module oder Lab-Welten entfallen.

### 4.3 Die 40 neuen Erklärstationen

| Schwerpunkt | Klasse 1 | Klasse 2 | Klasse 3 | Klasse 4 |
|---|---|---|---|---|
| Mathematik A | Plus als Zusammenlegen | Zehner und Einer | Division als Verteilen | Gleich große Bruchteile |
| Mathematik B | Minus als Wegnehmen | Gleiche Gruppen und Einmaleins | Schriftliche Addition mit Übertrag | Flächen mit Einheitsquadraten |
| Mathematik C | Über die Zehn | Uhrzeit und halbe Stunde | Zweischrittige Textaufgaben | Kommazahlen bei Geld, freiwillige Vertiefung |
| Deutsch | Silben hören und verbinden | Wortfamilien und Wortstamm | Wortarten im Satz | Satzrollen und Dativfrage |
| Lesen | Wer macht was? | Ereignisreihenfolge | Antwort mit Textbeleg | Aussage und Vermutung unterscheiden |
| Rechtschreibung | Namenwort groß beginnen | Wortende durch Verlängern prüfen | Doppelmitlaut am Beispiel Sonne | Satzschlusszeichen |
| Schreiben | Buchstabenform vorbereiten | Wortabstände beim Abschreiben | Abschreiben in Sinnstücken | Schwierige Wortbausteine sichern |
| Sachunterricht | Pflanzenteile beobachten | Wetter messen und vergleichen | Wasserkreislauf und Zustände | Geschlossener Batteriestromkreis |
| Englisch | Begrüßen und Verabschieden | Körperwörter mit Bewegung | Höfliche Bitte | Wochentage im Satz |
| Logik | Wiederkehrende Mustergruppe | Zahlensprünge | Gesicherte Schlussfolgerung | Zwei Bedingungen kombinieren |

Jede Station enthält drei ausgearbeitete Schritte mit konkretem Beispiel, sichtbaren Wort-/Zahlenbausteinen, einer typischen Stolperstelle, einer eigenen kleinen Frage und einer ausformulierten Lösung. Die Darstellung ist lokal und deterministisch. Freie Schülerformulierungen werden nicht von einer KI bewertet. Bei nicht erkannter Eingabe lautet die Rückmeldung bewusst „Noch nicht erkannt“; ein nicht passender Eintrag ist kein belastbarer Nachweis eines fachlichen Fehlers. Bei Schreibaufgaben bleiben notwendige Großschreibung und Satzzeichen Bestandteil der Prüfung; bei Wortschatzantworten darf beispielsweise `Hello!` erkannt werden.

Der Hinweis auf den Lernstand erklärt, dass Selbstprüfen keine Beherrschung bescheinigt. „Weiter üben“ öffnet ein echtes, exakt bezeichnetes vorhandenes Übungsthema. Die Schreibtrainer-Dateien und der Journal-Editor wurden nicht ersetzt oder umgeschrieben.

## 5. Zielarchitektur der großen Lernwerkstatt

### 5.1 Einheitliche Inhaltseinheit

Für die nächste Produktionsstufe bekommt jede redaktionelle Einheit eine stabile ID, einen fachlichen Kompetenzbezug, eine Klasse oder einen Klassenbereich, Voraussetzungen, ein überprüfbares Lernziel, lokale Medien, einen Satz alternativer Erklärwege, typische Fehlvorstellungen, zugängliche Bedienformen und einen geprüften Übungsabschluss. Ein Inhalt kann mehreren Einstiegen zugeordnet sein, ohne mehrfachen Fortschritt zu erzeugen.

Die vorhandenen IDs werden nicht beiläufig umbenannt. Ein späterer kanonischer Kompetenzschlüssel liegt neben den bestehenden Themen-/Speicherschlüsseln. Eine Migration wird erst eingeführt, wenn sie Datensätze verlustfrei zuordnet und durch Import-/Rückwärtskompatibilitätstests abgesichert ist.

Die erste Erweiterung nutzt bewusst vorhandene Kataloge: `WorkshopCatalog` beschreibt die gemeinsame Ansicht; `LabCatalog`, `LearningModuleRegistry`, `PrimaryActivityCatalog` und `Curriculum` bleiben die jeweiligen Quellen für tatsächlich verfügbare Ziele. Eine zusätzliche Datenbank oder ein fremder Content-Dienst ist dafür nicht nötig.

### 5.2 Themenbaum für die weitere Produktion

Die folgende Architektur ist ein **Produktionsplan**, keine Behauptung, dass bereits für jede Zeile ein neues hochwertiges Modell vorhanden ist.

| Bereich | Zu produzierende Themenfamilien | Geeignete Lernobjekte und Tätigkeiten |
|---|---|---|
| Zahlen und Operationen | Mengen, Zahlzerlegung, Stellenwert, Zahlengerade, Plus/Minus, Zehnerübergang, Einmaleins, Verteilen und Aufteilen, Rechenstrategien, schriftliche Verfahren | Verschiebbare Plättchen, Bündel, Stellenwerttafel, Gruppenfelder, nachvollziehbare Überträge |
| Mathematik im Alltag | Sach-/Textaufgaben, Geld, Zeit, Längen, Masse, Volumen, Schätzen und Messen | Bildgeschichte mit Frage und Angaben; Münzen; verbundene analoge/digitale Uhr; Messauftrag mit realen Gegenständen |
| Raum, Form und Daten | Flächen, Körper, Symmetrie, Muster, Lage, Umfang/Fläche, einfache Diagramme, konkrete Bruchteile | Falten, Drehen, Bauen, Einheitsquadrate, Balken mit nachvollziehbarer Skala, gleich große Teile desselben Ganzen |
| Deutsch – Laut und Wort | Buchstaben/Laut-Zuordnung, Anfangs-/Endlaute, Silben, Reime, Wortbildung, Wortstamm/Wortfamilie | Hören und Zeigen, Silben legen, echte Bild-Wort-Paare; Laut und Buchstabe ausdrücklich unterscheiden |
| Deutsch – Satz und Grammatik | Satzbildung, Wortarten, Satzrollen/Fälle, Zeitformen, Satzverständnis | Satzstreifen verändern, Personen/Handlungen darstellen, Kontexte vergleichen, Fragen am ganzen Satz beantworten |
| Rechtschreiben | Groß-/Kleinschreibung, Verlängern/Ableiten, Vokallänge, Doppelmitlaute, häufige Wörter, Satzzeichen | Geprüftes Beispiel, Strategie wählen, schwierige Stelle markieren, auf eine neue geeignete Aufgabe übertragen |
| Lesen | Wörter und Sätze, Sinn, Reihenfolge, Schlüsselwörter, Informationen finden, Textbelege, Vorhersagen und Überprüfen | Kurze gestufte Originaltexte, ruhige Lesefläche, Markierung, Frage vor/nach dem Lesen, Nacherzählen |
| Schreiben | Handschrift, Wörter/Sätze, Planen, freies Formulieren, Beschreiben, Erzählen, Überarbeiten | Bestehender Schreibtrainer; Bild-/Erzählanlass; Journal; Rückmeldung zu einem gewählten Kriterium, keine Scheinautomatik über Textqualität |
| Sachunterricht | Tiere/Pflanzen, Wetter/Jahreszeiten, Körper, Familie/Gemeinschaft, Berufe, Verkehr, Österreich, Karten/Geografie, Geschichte, Umwelt, Wasser, Strom, Kontinente/Ozeane, Natur und Alltag | Beobachtungsauftrag, sortierbare Fundstücke, sichere Modelle, reale Erkundung, Zeitspur, Karte mit konkreter Frage; Inhalte nach Perspektive und Lebenswelt verbinden |
| Lebende Fremdsprache | Alltagswortschatz, kurze Redewendungen, Kategorien, Bild-Wort-Bezug, Hören/Sprechen/Wiederholen, einfache Lese-/Schreibhandlungen | Gesprochene und sichtbare Szene, Zeigen, Rollenspiel, Wiederholung; Sprache konfigurierbar, Englisch ist das vorhandene Startangebot |
| Logik | Muster, Reihen, Zuordnungen, Ausschließen, Bedingungen, Schlussfolgern, Kombination, Denkstrategien | Legen, Ordnen, Wege vergleichen, Gegenbeispiel finden, Entscheidung erklären; nicht nur geratenes Endergebnis |
| Musik | Rhythmus, Puls, Klang, Stimme, Hören, eigene kleine Folge | Klatschen, Stimme, Bodypercussion, einfache Tonfolge, Portfolio; vorhandenen Rhythmuszugang nutzen |
| Kunst und Gestaltung | Farbe, Form, Linie, Material, Bildbetrachtung, Ausdruck | Gestalten, Varianten vergleichen, eigenes Werk erläutern; kein universelles „richtiges Bild“ |
| Technik und Design | Materialeigenschaften, Verbindung, Stabilität, Planen/Bauen/Testen/Verbessern | Brücke, Fahrzeug, Papierkonstruktion; Materialliste, beobachtbares Ziel und sichere Begleitung |
| Bewegung und Sport | Koordination, Balance, Rhythmus, Kooperation, einfache Bewegungsfolgen | Kurze sichere Tätigkeiten mit Platzbedarf und Varianten; keine ungesicherte KI-Bewertung von Körperleistung |
| Verkehrs- und Mobilitätsbildung | Wahrnehmen, sichere Wege, Sichtbarkeit, Rollen, Orientierung, nachhaltige Mobilität | Situation besprechen, Weg beobachten, erwachsen begleitetes Erproben; eine App-Antwort ersetzt keine sichere Praxis |

### 5.3 Klassen- und Voraussetzungenlogik

Klasse 1 beginnt bei konkretem Handeln, mündlichem Beschreiben, kurzen Anweisungen und begrenzter Leselast. Klasse 2 verbindet diese Vorstellungen mit stabileren Symbolen, wiederkehrenden Strategien und kurzen selbstständigen Aufträgen. Klasse 3 macht Mehrschrittigkeit, Vergleichen, Begründen und Verknüpfen sichtbarer. Klasse 4 stärkt Transfer, Planung, Überprüfung und das Erklären eigener Wege.

Diese Linie ist eine didaktische Produktionsentscheidung. Für jedes konkrete Thema wird zusätzlich geprüft, welche Klasse und welche amtliche Kompetenz tatsächlich passen. Ein älteres Kind kann Grundlagen wiederholen, ohne als „zu langsam“ bezeichnet zu werden. Ein jüngeres Kind kann freiwillig entdecken, ohne dass fortgeschrittenes Material als Pflichtpensum erscheint.

Beispiel eines Lernwegs: Mengen bis zehn sicher sehen → Zehn zerlegen → Ergänzen zur Zehn → Zehnerübergang mit Modell → andere Aufgabe mit gewählter Hilfe → neue Aufgabe ohne eingeblendete Lösung → spätere Anwendung in einer kurzen Sachgeschichte. Jede Kante hat einen sachlichen Grund; bloße Bildschirmbesuche schalten keinen Beherrschungsstatus frei.

### 5.4 Hilfen und belastbarer Fortschritt

Die zukünftigen fünf Hilfestufen lauten: Aufmerksamkeit auf die relevante Stelle lenken; mit wenigen eigenen Worten erklären; ein passendes Modell zeigen; einen anderen vollständig gelösten Fall vormachen; die Aufgabe in kleine ausführbare Schritte zerlegen. Das bestehende Lab-System bleibt dafür die technische Referenz.

Eine Sitzung merkt die höchste tatsächlich genutzte Unterstützung. Nach einer Lösungseinblendung wird dieselbe Antwort nicht rückwirkend als unabhängig gespeichert. Hilfe ist erwünscht und wird nicht bestraft; der Fortschritt beschreibt trotzdem ehrlich, ob das Kind etwas mit Unterstützung oder in einer neuen Aufgabe selbstständig geschafft hat. Ein zukünftiger Status kann „angesehen“, „mit Hilfe ausprobiert“, „selbst angewendet“ und „später bestätigt“ unterscheiden. Die neuen Erklärstationen schreiben derzeit keinen dieser zusätzlichen Statuswerte.

Praktische Projekte speichern ein Werk, eine kurze Notiz oder eine Selbstreflexion im vorhandenen Journal. Ihre Qualität wird nicht aus Klickzahl, Verweildauer oder einem einzelnen Multiple-Choice-Ergebnis abgeleitet.

## 6. Lern-App-UX und visuelle Sprache

Der bevorzugte Weg lautet: Start mit einem klaren nächsten Angebot; Themenübersicht mit sichtbarer Klasse; Erklärung oder Aktivität; anschließend passendes eigenes Anwenden. Start, Fach, Thema und Rückweg müssen unterscheidbar bleiben. Eine Rückkehr darf den gewählten Filter nicht ohne Anlass vergessen. Beim tatsächlichen Profilwechsel wird dagegen der profilbezogene Zustand neu geladen.

Der implementierte Werkstatt-Einstieg verwendet eine ruhige dunkelblaue Basis, gut lesbare helle Schrift, klare Fachakzente, wenige wiederkehrende Kartenformen und 48-dp-Mindesthöhen für getestete Aktionen. Farbe unterstützt die Orientierung, ersetzt aber weder Bezeichnung noch Symbol. Lange Texte dürfen umfließen; Fold-/Tabletbreite wird für nebeneinanderliegende Angebote genutzt. Große Schrift erzeugt wieder eine einspaltige Ansicht.

Der nächste visuelle Schritt sind fachliche Modelle: Plättchen statt ausschließlich beschrifteter Mengen, wirklich teilbare Flächen statt einer Bruchziffer, veränderbare Satzstreifen statt bloßer Wortaufzählung. Das Modell muss dieselbe Aufgabe und denselben Zustand wie die Erklärung repräsentieren. Dekorative Animationen erhalten keinen Vorrang vor Textkontrast, Verständlichkeit oder stabiler Bedienung. Die zweite Produktwelle hat diesen Schritt für acht vorhandene Stationen mit sechs expliziten Modelltypen umgesetzt; ihr gesonderter Nachweis steht in Abschnitt 11.

Baby Lumo sollte auf Wunsch eine Hilfestufe präsentieren, kurz auf das relevante Objekt zeigen und nach der Erklärung Platz machen. Die neue Station wird dafür an den bestehenden Gesprächs-/Lernkontext angebunden, ohne automatisch Antworten vorzuschlagen oder für das Kind zu bestätigen. **Diese zusätzliche Verbindung der 40 Stationen wurde in diesem Paket noch nicht umgesetzt.** Der gesonderte Baby-Lumo-Integrationsstand wird im Gesamtbericht geführt.

## 7. Offline-Mikrotutorials und Lernvideos

### Produktionsformat

Ein Mikrotutorial umfasst eine konkrete Frage, ein nachvollziehbares Modell, höchstens einen neuen Gedanken pro Abschnitt und eine anschließende Handlung. Als Anfangsziel werden ungefähr 30–75 Sekunden pro kleiner Sequenz angesetzt; die tatsächliche Länge richtet sich nach Verständlichkeit und wird mit Kindern geprüft. Das ist ein Produktionsziel, keine gemessene Wirksamkeitsaussage.

Das lokale Inhaltsformat enthält Thema/Klasse, Voraussetzung, Lernziel, Szenen/Schritte, Textfassung, Untertitel, optional lokale Audiodateien, referenzierte Modellzustände, einen Merksatz und eine passende Folgeaufgabe. Alle Medien werden mit Herkunft, Lizenz, Dateigröße, Sprache und Version im vorhandenen Assetbestand geführt. Ein Schüler muss eine Sequenz anhalten, überspringen, erneut ansehen und ohne Ton verstehen können.

Flutter kann für einfache Darstellungen die vorhandenen Widgets und Manipulative animieren. Godot wird nur eingesetzt, wenn eine räumliche Handlung tatsächlich hilft. Für solche Szenen gibt es dieselbe Text-/Bildfassung als Rückfallweg. Video-MP4-Dateien sind für ausgewählte schwer darstellbare reale Handlungen sinnvoll, nicht als Pflichtformat für jede Erklärung.

Die ersten Produktionssequenzen sollten Zehnerübergang, Stellenwert, gleiche Gruppen, Aufteilen/Verteilen, Uhrzeit, Bruchteile, Textaufgaben, Silben, Verlängern und Textbelege behandeln. Zunächst wird jeweils ein vollständiger vertikaler Fall mit Modell, Text, optionalem Ton, Pause, Folgeaufgabe und korrektem Unterstützungsnachweis abgenommen. Erst danach wird die Serie vervielfältigt.

### Abnahme

Im Flugmodus müssen Kerntext, Modell, Bedienelemente und bereits installierte Medien funktionieren. Das Laden einer Sequenz darf nicht die ganze Videobibliothek in den Speicher holen. Eine Klassen-/Profiländerung beendet alte Antwortkontexte. Reduzierte Bewegung und ausgeschaltete Stimme bleiben wirksam. Geräteprüfungen umfassen schmales Telefon, Fold außen/innen, Tablet, große Schrift und ein leistungsschwächeres Android-Gerät. Kein neuer Cloudvideo- oder Spracherkennungsdienst ist hierfür erforderlich.

## 8. Prioritäten und konkrete Aufgabenpakete

| Priorität / Paket | Auftrag und betroffene Stellen | Nachprüfbares Abnahmekriterium |
|---|---|---|
| Kritisch – Profil-/Lernstandsschutz | Bei neuen Wegen die vorhandenen Leases, Klassen- und Übungsnamespace-Regeln erhalten; `LearningLabHub`, Guide, `CrossGradePracticeScreen` | Klassenstöbern ändert keine Profilklasse; alte Profilaktionen wirken nicht im neuen Profil; Beispielhilfe erzeugt keine unabhängige Beherrschung |
| Hoch – Gemeinsame Werkstatt, in diesem Paket umgesetzt | `learning_workshop_catalog.dart`, `learning_workshop_guides.dart`, `learning_workshop_guide_screen.dart`, `learning_lab_hub.dart` | Suche und Filter liefern reale Ziele; 40 vollständige Stationen; alle Originalwelten und 60 Aktivitäten bleiben verfügbar |
| Hoch – Präzise Projektroute, umgesetzt | Optionales `activityId` in `curriculum_activities_screen.dart` | Gewähltes Projekt öffnet genau seinen vorhandenen Auftrag; Journal-/3D-Aktionen bleiben erhalten; übrige Aufrufer funktionieren ohne ID unverändert |
| Hoch – Fachliche Zuordnung | Neue redaktionelle Zuordnungstabelle für alle 238 verfügbaren Übungsziele und 40 Stationen; Abgleich mit Regel-Lehrplan, Fachredaktion je Bereich | Jede Zuordnung hat Quelle/Kompetenz, Klasse, Prüfstatus und begründete Erweiterungsmarkierung; kein unreviewter Vollständigkeitswert in der App |
| Hoch – Konkrete Mathematikmodelle | Vorhandene Lab-Manipulative gezielt um Stellenwert, Einmaleins-Gruppen, Division, Uhr und Geld erweitern | Modell, Aufgabe und Hilfe teilen denselben Zustand; jede neue Darstellung besitzt eine zugängliche Alternative und mindestens zwei unterschiedliche Transferfälle |
| Hoch – Lesen/Schreiben | Originaltexte in gestuften Längen, Informationssuche, Reihenfolge, Beleg; bestehende Schreibtrainer-/Journal-Wege verbinden | Keine Bewertung freier Erzählqualität als exakt richtig/falsch; Textfragen aus dem Text lösbar; eigene Arbeit bleibt profilbezogen erhalten |
| Hoch – Alternative Hilfen | Je häufigem Fehlertyp ein anderer Erklärweg; Erstfokus Zehnerübergang, Stellenwert, Wortende und Textverständnis | Nicht nur derselbe Satz langsamer; Hilfe bleibt nach Wiederholung als benutzt markiert; neue Selbstaufgabe enthält keine eingeblendete Lösung |
| Mittel – Sachunterrichtswerkstatt | Beobachtungs-/Experimentkarten für die sechs Perspektiven; Materiallisten, sichere Durchführung, Journalbeleg | Wissenschaftlich korrekte Begriffe und klare Beobachtung/Deutung; keine Experimente mit Netzstrom; Strom nur vorgesehenes Batteriematerial und Begleitung |
| Mittel – Praktische Module ausbauen | Vorhandene 60 Projekte mit Varianten, echten Beispielen und zugänglichen Alternativen vertiefen | Jedes neue Projekt hat Material, Durchführung, Reflexion und reale Tätigkeit; kein künstlicher Schultest für Kunst, Sport oder Musik |
| Mittel – Mikrotutorial-Serie | Lokaler Szenenrenderer bzw. bestehende Animation; zuerst zehn inhaltlich priorisierte Sequenzen | Flugmodus, Untertitel/Textfassung, Pause/Wiederholen, geringere Bewegung, reale Folgeaufgabe, dokumentierte Medienherkunft |
| Mittel – Baby-Lumo-Anbindung | Neue Guides an vorhandenen Lernkontext und Sprachbus binden; Zustände zuhören/denken/sprechen; Hilfe nur auf passende aktuelle Aufgabe | Kein stale task event; keine automatische Antwortabgabe; Sprache aus/stop wirksam; Mundanimation folgt tatsächlichem Audiozustand |
| Später – Voraussetzungen und Empfehlungen | Kanonische Kompetenzzuordnung neben vorhandenen Speicherschlüsseln; behutsame Empfehlung passender Grundlagen | Keine Doppelzählung von Deutsch-Unterbereichen; Empfehlungen sind erklärbar und verwechseln fehlende Daten nicht mit Unfähigkeit |
| Später – Umfangreiche Medien-/3D-Bibliothek | Nur nach erfolgreichen konkreten Lernmodellen und Android-Messungen ausweiten | Gemessene Speicher-/Bildratenbudgets; kontrollierte lokale Installationsgröße; skalierbare Darstellungen statt ungebremster Effektmenge |

### Liefer- und Branchstruktur

Die laufende Arbeit gehört in den isolierten Refresh-Zweig. Kein Direktmerge nach `main`. Für weitere überprüfbare Pakete eignen sich voneinander unabhängige PRs `workshop-catalog-and-guides`, `curriculum-mapping-review`, `math-manipulatives`, `reading-writing-paths`, `offline-microtutorials` und `companion-workshop-context`. Diese Namen sind eine geplante Aufteilung; sie behaupten keine bereits angelegten zusätzlichen PRs.

Die fachliche Zuordnung muss vor Aussagen wie „vollständig für alle vier Klassen“ abgeschlossen sein. Eine APK-Freigabe benötigt zusätzlich den echten integrierten Android-Build und Gerätetest; Widgetaufnahmen allein erfüllen diese Abnahme nicht.

## 9. Technische Änderungen und Nachweis

### Dateien

- Neu: `lib/features/learning/lab/learning_workshop_catalog.dart` – einheitliche Metadaten, Suche und sichere Zielzusammenführung.
- Neu: `lib/features/learning/lab/learning_workshop_guides.dart` – 40 ausformulierte lokale Erklärstationen.
- Neu: `lib/features/learning/lab/learning_workshop_guide_screen.dart` – Schritte, Hinweis, Selbstversuch, Lösung und tatsächlich getappte Folgeübung.
- Überarbeitet: `lib/features/learning/lab/learning_lab_hub.dart` – suchbares responsives Lernzentrum unter Erhaltung des ursprünglichen Lernmodellwegs.
- Eng begrenzt ergänzt: `lib/features/learning/curriculum_activities_screen.dart` – optionaler Filter auf eine ausgewählte vorhandene Aktivität; keine Änderung an Journal oder Schreibtrainer.
- Neu: zwei fachliche/Navigationstests unter `test/learning/` und ein echter Render-Test unter `test/design/learning_workshop_capture_test.dart`.

### Tatsächlich ausgeführte Prüfungen

Am 29.11.2026 liefen **33 Tests** aus den beiden neuen Werkstattdateien, dem neuen Capture-Test und den bestehenden Lab-Katalog-/Runtime-/Progressdateien erfolgreich. Sie prüfen unter anderem alle 40 echten Übungsziele, 20 Registry-IDs, 60 Aktivitätsziele, Großschreibung, Umlaute, Klassenstöbern, tatsächliche Navigation, Selbstprüfung ohne Fortschrittsgewinn und Layouts bis 320 logischen Pixeln bei Textskalierung 2,0. Der vollständige bestehende Generatorvertrag sowie der Cross-Grade-Vertrag liefen anschließend mit **35 weiteren erfolgreichen Tests**. Der Generatorvertrag prüft alle verfügbaren Klasse/Fach/Thema-Kombinationen mit sechs festen Seeds und Aufgabenqualitätskontrolle.

`dart analyze lib/features/learning/lab` meldete **No issues found**. Der reguläre Flutter-Analyzer war während der ersten Läufe durch unvollständige Verzeichnisse der isolierten SDK-Kopie blockiert (`dev`, anschließend `examples`), nicht durch einen nachgewiesenen Werkstatt-Compilerfehler. Der integrierte Abschlusslauf und APK-Status werden im Gesamtbericht dokumentiert.

**Visuelle Prüfung:** Sechs unveränderte PNG-Aufnahmen stammen aus dem echten Flutter-Widgetbaum mit den vorhandenen Nunito-Schriften und Material-Symbolen. Eine bei der Prüfung erkannte fehlende Schriftvererbung der neuen Dropdowns wurde korrigiert und neu gerendert. Das sind reproduzierbare Softwareaufnahmen in logischen Telefon-/Foldgrößen, keine Fotos eines Galaxy Z Fold7 und kein Nachweis einer bestimmten Android-Bildrate.

- [Telefon: Werkstatt](evidence/workshop-phone.png)
- [Telefon: Suchergebnis](evidence/workshop-phone-search.png)
- [Telefon: Erklärstation](evidence/workshop-phone-guide.png)
- [Breites Layout: Werkstatt](evidence/workshop-fold-open.png)
- [Breites Layout: Suchergebnis](evidence/workshop-fold-open-search.png)
- [Breites Layout: Erklärstation](evidence/workshop-fold-open-guide.png)

Reproduzierbare Befehle mit dem hier verwendeten isolierten SDK:

```sh
LUMO_WORKSHOP_CAPTURES=docs/nextgen_refresh_20261129/evidence /tmp/lumo-nextgen-flutter-sdk/bin/flutter test --no-pub --reporter expanded test/learning/learning_workshop_catalog_test.dart test/learning/learning_workshop_navigation_test.dart test/learning_lab_catalog_test.dart test/learning_lab_runtime_test.dart test/learning_lab_progress_test.dart test/design/learning_workshop_capture_test.dart
/tmp/lumo-nextgen-flutter-sdk/bin/flutter test --no-pub --reporter expanded test/learning/volksschule_exhaustive_generator_contract_test.dart test/learning/cross_grade_contract_test.dart
/tmp/lumo-nextgen-flutter-sdk/bin/cache/dart-sdk/bin/dart analyze lib/features/learning/lab
```

## 10. Grenzen dieses Lieferpakets

Die neue Werkstatt ist ein funktionierender Ausbau mit konkretem Inhalt. Sie ersetzt keine vollständige neue Lehrwerksreihe. Noch offen sind eine fachredaktionell freigegebene Kompetenzmatrix, Erklärungen für alle übrigen Themen, weitere echte Manipulative, eine neue lokale Video-/Audiobibliothek, automatische Wiederaufnahme der neuen Textstationen und deren direkte Baby-Lumo-Anbindung. Die bestehenden Lernmodelle besitzen bereits ihren eigenen weitergehenden Ablauf und werden deshalb nicht auf den einfacheren neuen Erklärstationstyp reduziert.

Es wurden in diesem Teilauftrag keine Schulnoten geändert, keine vorhandenen Kinderprofile migriert, keine neuen Cloudanbieter eingebunden und kein produktiver Hauptzweig gemergt. Der fertige Android-Build, Gerätemessungen und die koordinierte GitHub-/PR-Lieferung liegen im übergreifenden Integrationspaket und müssen dort mit ihrem tatsächlichen Status ausgewiesen werden.

## 11. Zweite Produktwelle: Modelle tatsächlich ausprobieren

Nach der ersten Werkstattlieferung wurden acht der 40 Stationen um sechs typisierte lokale Modelle erweitert: Zehnerübergang, gleiche Gruppen/Division, Brüche, Silben/Satzstreifen, Wasserkreislauf und Uhr. Kinder bewegen Mengen, ordnen Bausteine, verändern Teilungen oder stellen Zeiger. Bestehende Lab-Manipulative werden wiederverwendet; die Zuordnung erfolgt über explizite Metadaten. Aus dem Selbstversuch entsteht kein Beherrschungs- oder Belohnungseintrag.

Auf dem endgültigen Modellcode liefen **41 Tests erfolgreich**, darunter 23 neue Fälle einschließlich zweier echter Capture-Tests und 18 bestehende Regressionen. Der Lab-/Test-Analyzer meldete keine Befunde. Die neuen Bilder zeigen eine Telefon-Uhrstation bei 3:30 und zwölf Steine auf drei Tellern in einer breiten Ansicht. Die Prüfzahlen dieser zweiten Welle dürfen wegen der erneut ausgeführten Regressionen nicht ungeprüft zu den 68 Tests der ersten Welle addiert werden.

Implementierung, wiederhergestellte Quellen, Schutz der Profile, genaue Testaufteilung, Bildhashes, Reproduktionsbefehle und ein Text für die zentrale Übergabe stehen im [Bericht zu den interaktiven Modellen](WORKSHOP_INTERACTIVE_MODELS.md). Die bisherigen Grenzen zu kompletter Fachredaktion, lokalen Videos, Baby-Lumo-Anbindung und Android-Gerätenachweis bleiben bestehen.
