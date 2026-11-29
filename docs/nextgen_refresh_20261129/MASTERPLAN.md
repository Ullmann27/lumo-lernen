# LUMO Next Generation - Gesamtrefresh

**Arbeits- und Produktionsplan vom 29. November 2026**

## 1. Ergebnis und Entscheidungsgrundlage

LUMO benötigt eine konsistente Produktführung, eine erheblich breitere Lernwerkstatt und eine gezielte Qualitätssteigerung der Spielassets. Ein vollständiger Neubau wäre fachlich und technisch unzweckmäßig: Zahlreiche Lernangebote, Fortschrittssysteme, praktische Projekte und räumliche Spielmenüs sind bereits vorhanden. Der Refresh verbindet diese Bestände, ergänzt die belegten Lücken und führt neue Grafik erst nach gesonderter Sichtprüfung in den gemeinsamen App-Stand ein.

Dieses Dokument trennt **gelesenen Bestand**, **neue Implementierung**, **Prüfergebnis** und **Produktionsauftrag**. Ein Konzept ist keine ausgelieferte Funktion. Ein erfolgreicher Logiktest ist keine Grafik- oder Geräteabnahme. Aktuelle Kommandoergebnisse und Freigabegrenzen stehen ergänzend im Abschluss- und Prüfbericht.

Die unveränderlichen Ausgangspunkte sind Flutter `15dd5623ff1ed1152a87f2575af5b612df6fe53f`, Version `0.15.18+2101`, und Godot `76e9da9c572ddfdb050a7e5f7da3479cf8086515` mit Engine `4.6.3`. Der tatsächliche Flutter-Integrationszweig heißt `integration/lumo-final-release-20261126`. Die beiden Default-Zweige `main` stehen noch auf älteren Oktoberquellen. Deshalb wird der neue Stand auf isolierten Refresh-Zweigen aufgebaut; es gibt keinen Main-Merge.

### Belegter Ausgangsbestand

| Bereich | Im Quellstand vorhanden | Konsequenz für den Refresh |
| --- | --- | --- |
| Lernatelier | 6 Lernmodelle und 35 konkrete Lab-Aufgaben | Modelle erhalten; Angebot und Auffindbarkeit deutlich ausbauen. |
| Weitere Lernangebote | 20 registrierte Lernmodule, 60 praktische Aktivitäten, bestehende Fach-/Klassen-Übungsziele | Angebote zentral erschließen, nicht parallel neu programmieren. |
| Baby Lumo | Separater PR #557, 2D-Rig des violetten Hoodies mit gelbem Stern, zustandsabhängige Animation und eigene Audiohüllkurve | Die acht geänderten Dateien selektiv übernehmen und im neueren Gesprächsmodus erneut prüfen. |
| Kart | 24 auswählbare Designs, 14 Meshy-Nahhüllen, 3 mechanische Plattformfamilien, 10 Fahreroptionen | Vollständige Sichtprüfung je Design statt pauschalem Ersatz. |
| Fahrer | 9 Nicht-Lumo-Fahrer mit je 3 GLB-Stufen; Lumo separat | Tatsächliche Silhouette, Sitzhaltung und aktive LOD-Umschaltung prüfen. Vorhandene Modelle nicht als fehlend darstellen. |
| Garage | Aktiver 3D-Showroom mit SubViewport, drehbarer Vorschau, Plattform, Trophäen, Licht und Profilstaffelung | Bildaufbau, Materialwirkung, Kamera und Bedienführung verbessern. Der Quellbefund ist nicht „nur 2D“. |
| Spielewelt | 13 sichtbare Portale mit konkreten Flutter- oder Godot-Zielen | Alle Wege mit Start, Spielhandlung, Pause, Ergebnis und Rückkehr abnehmen. |
| Asset-Stichprobe | Comet, Glider und Phantom: jeweils eine 2048²-Albedo, keine Normal-/AO-/Metallic-Roughness-Map, Roughness 1, Metallic 0 | Diese drei Nahhüllen gezielt materialtechnisch überarbeiten; Befund nicht auf alle Assets übertragen. |

Die dreieckigen Flächen der drei gelesenen Meshy-Hüllen betragen 19.053, 18.624 und 19.123. Diese Werte beschreiben die untersuchten Karosserien, nicht komplette Fahrzeuge mit Rädern, Fahrer, Effekten und Schatten. Vorhandene Aurora-/Fallback-Materialien besitzen bereits differenziertere Lackarten und teilweise Normalinformationen.

### Erste tatsächlich umgesetzte Arbeit

Die erste Implementierungswelle baut einen gemeinsamen, suchbaren Lernwerkstatt-Einstieg mit Klassen-, Fach- und Angebotsfiltern. Sie ergänzt 40 lokale Erklärstationen, jeweils mit drei konkreten Erklärungsschritten, Beispiel, Fehlhinweis und Selbstcheck. Vorhandene Übungsziele, Module und Praxisaufträge werden über ihre realen Routen geöffnet. Der Schreibtrainer und die vorhandenen Journal-/Fortschrittsschreiber bleiben zuständig.

Baby Lumo wurde aus seinem getrennten Zweig in den neueren Gesprächsstand übertragen und anhand tatsächlicher Audio-Besitz- und vollständiger Antwortbestätigung abgesichert. Eine weitere Integrationskorrektur verhindert, dass ein beliebiger bereits installierter Godot-Build unbemerkt den vorgegebenen 4.6.3-Build ersetzt.

Der Kart-Materialadapter wurde inzwischen mit neun echten Vergleichsbildern und zwölf vollständigen Garagen-/Werkstattaufnahmen geprüft. Ein eigener Sternenretter-Pilot mit drei LODs und Godot-Studiobildern ergänzt die Produktionsplanung. Die zweite Lernwerkstattwelle bringt sechs echte Modelltypen in acht Erklärstationen; 41 zugehörige Prüfungen und 96 relevante Sprachprüfungen sind bestanden. Quell-/APK-Gates werden weiterhin getrennt geführt. Die ausführlichen Unterberichte heißen `LEARNING_WORKSHOP.md` und im Godot-Repository `KART_GAMES_PRODUCTION.md`.

## 2. Wichtigste Schwächen und Priorität

| Priorität | Konkreter Befund oder offener Nachweis | Verbindlicher nächster Schritt |
| --- | --- | --- |
| Kritisch | Integrationszweig, Default-Zweige und Baby-Lumo-PR liegen auseinander. | Exakte Quellpaarung und geprüfte selektive Integration; keine pauschalen Merges älterer Zweige. |
| Kritisch | Start-/Rückkehrprobleme wurden früher vom Nutzer gemeldet; sie sind damit nicht für 2101 erneut reproduziert. | Frische Tour aller 13 Portale mit den tatsächlich gebauten APK-Bytes. Keine alten Fehlermeldungen als neu bestätigte Bugs ausgeben. |
| Kritisch | Gerätebildrate, Hitzeverhalten und vollständige Android-Abnahme des Refresh sind noch offen. | Physische Fold-/Tablet-Messung und unveränderliche APK-Herkunft vor Leistungsfreigabe. |
| Hoch | Lernatelier ist gegenüber den verfügbaren und gewünschten Inhalten zu schmal. | Zentraler Katalog, lokale Hilfen und schrittweise flächendeckende Hilfepakete. |
| Hoch | Gute vorhandene Lernangebote sind über mehrere Einstiege verteilt. | Einheitlicher Fach-/Themenbaum, eindeutige Rücknavigation, echte Fortsetzung. |
| Hoch | Drei untersuchte Meshy-Nahhüllen besitzen ein sehr einfaches Material. | PBR-Neuaufbau mit Materialmasken und nachvollziehbaren Vorher-/Nachher-Bildern. |
| Hoch | Nutzer empfindet Kart-Präsentation trotz vorhandener 3D-Technik als flach. | Fahrzeuganteil, Perspektive, Licht, Kontrast und Fokus am echten Bildschirm verbessern. |
| Mittel | Lernfilme und alternative Hilfen sind nicht als einheitlicher Inhaltsdienst organisiert. | Gemeinsamer Offline-Vertrag mit Untertiteln, Schritten, Versions- und Themenbindung. |
| Mittel | Spiele benötigen eine einheitliche Präsentations- und Qualitätsmatrix. | Gemeinsame Einstiegsmuster, Anpassbarkeit, Speicher-/Abbruchregeln und Abschlussdarstellung. |
| Später | Zusätzliche Fahrzeugfamilien und vollständiger 3D-Baby-Lumo sind neue Produktionen. | Erst nach Abnahme eines Referenzpakets skalieren. |

## 3. Gemeinsame Produktidentität

Die gemeinsame Sprache ist warm, ruhig und präzise. Lumo erklärt ohne Druck und lobt konkrete Handlungen: „Du hast die fünf Plättchen in zwei und drei geteilt.“ Eine falsche Antwort erzeugt einen passenden nächsten Schritt. Fehlversuche führen nicht zu beschämenden Meldungen oder Verlust erworbener Fortschritte.

Das visuelle Fundament bleibt mitternachtsblau mit hellen Inhaltsflächen beziehungsweise klar lesbaren hellen Textflächen, Cyan als Orientierung und sparsamen warmen Belohnungsakzenten. Fachfarben kennzeichnen Bereiche; sie ersetzen keine Beschriftung. Große ruhige Flächen, eine klare Hauptaktion und wenige gleichzeitig bewegte Elemente sind verbindlich. Baby Lumo bleibt die Lernbegleitfigur; der Kartfahrer behält seine eigene vorhandene Ausstattung. Beide Rollen werden nicht durch ein fremdes Maskottchen vereinheitlicht.

Gemeinsame Komponenten erhalten zentrale Werte für Abstände, Rundungen, Schriftgrößen, Fokus, Kontrast, Animation und Touchflächen. Mindestens 48 x 48 logische Einheiten für bedienbare Ziele bleiben Voraussetzung. Auf dem Fold werden Inhalt und Hilfe sinnvoll nebeneinander angeordnet; auf dem Außendisplay bleibt die Aufgabe die wichtigste Fläche. Große Schrift reduziert Spalten und lässt Karten wachsen. Hintergrundanimationen ruhen bei unsichtbaren Ansichten und im Ruhemodus.

**Produktprüfung:** Ein Kind erkennt auf jedem Bildschirm, wo es ist, was es als Nächstes tun kann und wie es zurückkommt. Technische Begriffe wie Renderer, PCK oder Modell-Revision gehören in Diagnose und Elternbereich, nicht in den normalen Lernweg.

## 4. LUMO Lernen - Struktur und Navigation

Der Lernbaum erhält drei fachliche Ebenen: Fach beziehungsweise Kompetenzbereich, Thema und Lernziel. „Lesen“, „Rechtschreiben“ und „Schreiben“ bleiben attraktive direkte Einstiege. Ihre Kompetenzzuordnung wird mit Deutsch verknüpft, sodass dieselbe Leistung nicht mehrfach als unabhängiger Fortschritt zählt. Logik verbindet mehrere Fächer; praktische und kreative Angebote werden als Tätigkeiten dargestellt.

Der normale Weg lautet: **Start - Lernen - Fach - Thema - Verstehen oder Üben**. Start zeigt eine überschaubare nächste Lernhandlung und eine echte Fortsetzung. Die freie Themenwahl bleibt sichtbar. Klassenwahl im Katalog ist eine Ansichtseinstellung; sie verändert nicht die eingeschriebene Profilklasse. Freiwilliges Vor- und Zurücklernen verwendet die vorhandenen klassenübergreifenden Wege.

Ein Themenbildschirm benötigt das Lernziel in einem Satz, Voraussetzungen, eine Erklärung, eine passende Aufgabe, erreichbare Hilfe und einen echten Fortschrittsstatus. Hilfen dürfen nicht nur die richtige Antwort wiederholen. Falsche Antworten werden nach belegbarem Fehlertyp behandelt: beispielsweise Stellenwertverwechslung, ausgelassener Zehnerschritt oder Missverständnis eines Frageworts. Ohne ausreichende Information fragt Lumo nach, statt einen Fehlergrund zu erfinden.

Neue Inhaltsmetadaten sind als Produktionsvertrag vorzusehen: stabile Kompetenz- und Themenkennung, Unterrichtsbereich, Klasse beziehungsweise Lernvoraussetzungen, Schwierigkeit, Sprache, Autor-/Prüfstand, Hilfetyp, Aufgabenroute, Erklärungsversion und Offline-Abhängigkeiten. Ein zentraler Validator muss doppelte IDs, ungültige Routen, fehlende Lösungen und widersprüchliche Klassenbindungen erkennen.

## 5. Lernwerkstatt - vollständiges Ausbaukonzept

### 5.1 Facharchitektur und Themenbaum

| Bereich | Zielumfang | Passende Lernobjekte und Aktivitäten |
| --- | --- | --- |
| Mathematik | Mengen/Zahlen, Zerlegung, Plus/Minus, Zehnerübergang, Einmaleins, Division, Rechenstrategien, Sach-/Textaufgaben, Geld, Zeit, Größen, Geometrie, Brüche, Daten/Diagramme, Muster; Dezimalzahlen passend einordnen | Plättchen, Zehnerfelder, Zahlenstrahl, Stellenwertblöcke, Gruppenfelder, Waage, Uhr, Münzen, Maßband, Falt-/Teilmodelle, reale Datensammlungen |
| Deutsch/Sprache | Buchstaben/Laute, Silben, Reime, Wortbildung, Satzbildung, Wortarten, Fälle, Zeitformen, Rechtschreibmuster, Groß-/Kleinschreibung, Satzverständnis | Laut-/Buchstabenkarten, Silbenbögen, Wortfamilienbäume, Satzstreifen, Veränderungsproben und Hörbeispiele |
| Lesen | Wörter und Sätze, Sinn erfassen, Reihenfolge, Informationen finden, Strategien | Kurze sorgfältig geschriebene Texte, Markieren, Bild-/Satzzuordnung, W-Fragen, Vorhersagen mit anschließender Textprüfung |
| Schreiben | Buchstabenform, Wortabstände, Sätze, Planen, freies Formulieren, Überarbeiten | Bestehender Schreibtrainer, Satzbaukasten, Bildergeschichte, Schreibplan und Journal/Portfolio |
| Sachunterricht | Tiere, Pflanzen, Wetter/Jahreszeiten, Körper, Familie/Gemeinschaft, Berufe, Österreich, Orientierung/Geografie, Geschichte, Umwelt, Wasser, Strom, Kontinente/Ozeane, Alltag | Beobachtungen, Sortieraufgaben, lokale Karten, Zeitleisten, ungefährliche Experimente und begründete Vermutungen |
| Fremdsprache | Wortschatz, Alltagsbegriffe, Hören/Sprechen, einfache Sätze, Lesen/Schreiben im passenden Umfang | Bild-Wort-Verknüpfung, Hördialog, Nachsprechen, Bewegung, lokale Audiopakete; Englisch als erstes Sprachpaket |
| Logik | Muster, Reihen, Zuordnungen, Schlussfolgern, Kombinieren, Denkstrategien | Lege- und Wegeaufgaben, Mengenbedingungen, kleine Suchbäume, begründete Entscheidungen |
| Musik | Puls, Rhythmus, Klang, Laut/Leise, Melodie, gemeinsames Musizieren | Klatschen, Hören, nachspielen, eigene Klangfolge und Aufnahme nur bei freigegebener Funktion |
| Kunst und Gestaltung | Wahrnehmen, Farbe, Form, Komposition, eigene Bildidee | Zeichnen, Collage, Beobachtungsskizze, Werkgespräch und Portfolio |
| Technik und Design | Materialien, Bauen, Stabilität, Mechanik, einfache technische Zusammenhänge | Papierbrücke, Verbindungen, Rollmodell, Entwurf - Versuch - Verbesserung; geeignete Begleitung gemäß Auftrag |
| Bewegung und Sport | Koordination, Bewegungsideen, Rhythmus, Balance, Zusammenarbeit | Freiwillige kurze Bewegungsaufträge mit Alternativen und ruhiger Rückkehr; keine erfundene Kamera-Leistungsbewertung |
| Verkehrs- und Mobilitätsbildung | Aufmerksamkeit, Schulweg, Signale, Sichtbarkeit, sicheres Verhalten | Beobachtung, Wegplan, begründete Entscheidung und praktische Erkundung mit passender Begleitung |

Die Themenliste ist der Produktumfang. Sie ist keine pauschale Bescheinigung vollständiger Lehrplanabdeckung. Für Österreich werden die konkrete RIS-Fassung und die zugehörigen Fachkompetenzen separat zugeordnet. Die neuen Lehrpläne gelten 2026/27 aufsteigend für alle betroffenen Schulstufen. „Lebende Fremdsprache“ ist der maßgebliche allgemeine Fachbereich; ein zusätzlicher bilingualer Englisch-Lehrplan darf nicht versehentlich als allgemeiner Standard verwendet werden. Allgemeine Dezimalrechnung wird ohne eindeutige Zuordnung nicht als Pflichtkompetenz der Volksschule behauptet. Geld- und Maßkontexte sowie ausdrücklich freiwillige Vertiefung sind zu unterscheiden. [Q1, Q2]

### 5.2 Klassenlogik

| Schulstufe | Gestaltungsleitlinie | Beispiele für den Werkstattausbau |
| --- | --- | --- |
| 1 | Handeln, sehen, hören und kurze Sprachschritte | Mengen legen, Zahlen zerlegen, Wörter in Sprechstücke teilen, einfache Sätze verstehen, Pflanzen beobachten |
| 2 | Beziehungen und wiederkehrende Strategien erkennen | Stellenwert, Gruppen/Einmaleins, Uhrzeiten, Wortfamilien, Geschichten ordnen, Wetter dokumentieren |
| 3 | Strategien erklären und in neue Situationen übertragen | Division, schriftliche Verfahren, mehrschrittige Sachaufgaben, begründetes Lesen, Materialversuche |
| 4 | Selbstständiger planen, begründen und überarbeiten | Bruchteile anschaulich vergleichen, Daten lesen, Texte planen, Österreich-/Umweltprojekte, freiwillige Erweiterungen |

Diese Tabelle beschreibt didaktische Schwerpunkte, keine starre Sperre. Lernvoraussetzungen und tatsächliche Kompetenz entscheiden über passende Hilfe. Ein Kind darf Grundlagen einer früheren Klasse aufsuchen, ohne sein Profil herabzustufen.

### 5.3 Hilfesystem

Jedes ausgebaute Thema erhält mindestens einen klaren Erklärungspfad und eine echte Übung. Der vollständige Zielvertrag umfasst zehn Zugänge: erklären, vormachen, zeigen, visualisieren, vereinfachen, in kleine Schritte zerlegen, ein Beispiel geben, selbst ausprobieren, einen typischen Fehler besprechen und einen alternativen Weg anbieten.

Die Bedienung zeigt zunächst drei verständliche Möglichkeiten: **„Zeig es mir“**, **„Ich probiere es“**, **„Anders erklären“**. Weitere Optionen werden passend zur Situation angeboten. Die Reihenfolge ist frei; Lumo erzwingt keine lange Animation vor jeder Aufgabe.

Beispiel Zehnerübergang: Bei 8 + 5 liegen acht Plättchen sichtbar im Zehnerfeld. Das Kind bewegt zwei der fünf weiteren Plättchen in die freien Plätze. Drei bleiben übrig. Danach verbindet die Darstellung 10 + 3 mit 13. Ein zweiter Weg verwendet den Zahlenstrahl. Eine neue Aufgabe ohne eingeblendetes Ergebnis prüft den Transfer. „Erklärung angesehen“ oder „Lösung eingeblendet“ wird nicht als unabhängige Beherrschung gewertet.

### 5.4 Fortschritt und Daten

Anzeigen unterscheiden Entdecken, Üben mit Hilfe und selbstständiges Lösen. Die Bezeichnungen können vereinfacht werden, ihre Bedeutung muss erhalten bleiben. Hilfenutzung, Fehlversuche und selbstständige Folgeleistungen bleiben unterscheidbar. Ein freiwilliger Selbstcheck der neuen Erklärstationen vergibt keine Schulnote, keine unabhängige Kompetenz und keine zusätzliche Belohnung.

Praktische Aufgaben werden durch Ergebnis und Reflexion sichtbar: „Was habe ich gemacht? Was habe ich beobachtet? Was ändere ich?“ Fotos oder Sprachaufnahmen sind optional und nur über bestehende Freigaben erreichbar. Ein Klick auf „fertig“ beweist weder musikalische noch sportliche oder technische Kompetenz.

### 5.5 Umsetzung in Wellen

Welle 1 verbindet die vorhandenen Angebote, liefert die 40 neuen Erklärstationen und sichert konkrete Routen. Welle 2 ergänzt pro priorisiertem Thema echte Manipulation, zweite Erklärung und passende Fehlerrückmeldung. Welle 3 erweitert Lesestrategien, Sprachaufnahmen und Sachunterrichtsprojekte. Welle 4 schließt verbliebene Kompetenzlücken nach einer redaktionellen Abdeckungsmatrix. Neue Mengenangaben zählen nur tatsächlich geschriebene und erreichbare Inhalte.

## 6. Lokale Lernfilme und Mikrotutorials

Der erste Ausbau verwendet kurze steuerbare Erklärsequenzen, vorzugsweise aus bereits vorhandenen Flutter-/Godot-Lernobjekten. Zielgröße sind etwa 20 bis 60 Sekunden pro Gedankenschritt; dies ist eine Gestaltungsvorgabe, keine wissenschaftlich festgelegte optimale Länge. Jedes Tutorial hat ein Lernziel, Untertitel, Pause, Wiederholen, einzelne Schritte und eine anschließende Handlung.

Der Inhaltsvertrag enthält Thema, Klasse, Voraussetzungen, Schwierigkeit, Sprache, Hilfetyp, Laufzeit, Audio-/Untertitelpfad und Versionskennung. Kernsequenzen laufen lokal. Optionale spätere Downloadpakete benötigen Größenanzeige, Integritätsprüfung, Platzkontrolle und saubere Offline-Verfügbarkeit. Automatischer Streaming-Zwang oder externe Videoplattformen sind nicht erforderlich.

Erste sechs Produktionsaufträge: Zehnerübergang, Stellenwert, Einmaleins als Gruppen, Division als Verteilen, Silben/Wortfamilien und Uhrzeit. Baby Lumo kann den nächsten Schritt ankündigen und erklären; das eigentliche Modell bleibt im Vordergrund. Ein vorhandenes Erklärwidget wird weiterverwendet, wenn es denselben Vertrag erfüllen kann. Ein Video allein ersetzt keine interaktive Übung.

## 7. Baby Lumo - Integration und Ausbau

Die Originalidentität bleibt erhalten: kleiner Fuchs, violetter Hoodie, gelber Stern. Der geprüfte PR beschreibt ein artikuliertes 2D-Rig. Ein vollständiges 3D-Skelett ist damit nicht belegt. Die Übernahme erfolgt selektiv auf den neueren Gesprächscode, damit dessen bestehender freiwilliger Gesprächsmodus und Schutz vor veralteten Antworten erhalten bleiben.

Sichtbare Zustände sind bereit, zuhören, nachdenken, sprechen und Pause. Die Mundbewegung wird ausschließlich von der tatsächlich zugeordneten hörbaren Wiedergabe und deren verfügbarer Hüllkurve gesteuert. Fehlt eine solche Hüllkurve, wird keine präzise Lippen- oder Phonemsynchronität behauptet. Fremde Audiowiedergabe darf den Tutor nicht animieren. Stoppen, Profil-/Aufgabenwechsel, Hintergrund und unsichtbare Ansicht beenden beziehungsweise pausieren die passende Aktivität.

Für die Produktgestaltung erscheint Lumo beim Begrüßen, bei angeforderter Hilfe, bei einer passenden Rückfrage und bei kurzen Abschlussreaktionen. Während konzentrierter Arbeit bleibt er klein oder zurückgenommen. Ein Pop-in darf Antwortflächen nicht verdecken. Er wiederholt nicht ungefragt lange Erklärungen, startet das Mikrofon nicht selbsttätig und macht Ermutigung nicht von einer künstlichen Beziehungspflicht abhängig.

Späterer 3D-Auftrag: Modellturnaround anhand der vorhandenen Figur, kindgerechte Proportionen, saubere Topologie, UV/PBR, geeignete Gesichtssteuerung, geprüfte Mundformen, Körper-/Kopf-/Pfoten-/Schweifbewegung und mehrere Detailstufen. Erst nach sichtbarem Qualitätsgewinn ersetzt dieses Modell die Hybridlösung. Ein Kartmodell wird nicht als Ersatz-Baby ausgegeben.

## 8. LUMO Kart - gezieltes Next-Gen-Konzept

Die Qualität entsteht aus einer klaren Silhouette, gutem Material, glaubwürdiger Mechanik, lesbarer Kamera und einer zusammenhängenden Präsentation. Weitere Effekte allein beheben keine weichen Texturen oder schwache Formen.

Jedes der 24 Designs erhält eine Auditzeile für Vorder-/Seiten-/Rückansicht, Räder/Achsen, Cockpit/Lenkrad, Sitzanker, Fahrerhaltung, Karosserieproportion, Lack/Kunststoff/Gummi/Metall/Glas, Texturen, UVs, LOD-Wechsel, Kollision und Erkennbarkeit in Rennentfernung. Die Prüfung muss auch die abweichenden nahen Meshy-Hüllen und die weiter entfernten Flottenmodelle vergleichen: Eine gute Nahansicht allein verhindert keinen sichtbaren Formwechsel.

Die vorhandenen mechanischen Plattformen bleiben. Neue Hüllen erhalten korrekt vermaßte Anker für Fahrer, Lenkrad, Räder, Stoßfänger, Auspuff und Effekte. Eine normalisierte Importbox darf nicht ohne Kontrolle ein langes Fahrzeug ungleichmäßig strecken. Die Physik wird nicht durch hochpolygonale Rendergeometrie ersetzt.

### Materialaufträge

Lack erhält kontrollierte Rauheit und bei Bedarf eine sparsame Klarlackwirkung. Kunststoff bleibt weniger metallisch, Gummi deutlich rauer, blankes Metall nutzt passende Metallizität. Leuchten verwenden klare Emissionsmasken. Glas wird nur dort transparent, wo es für die Silhouette nötig ist. Die 2K-Albedo bleibt bei geeignetem Detailgrad nutzbar; eine pauschale 4K-Vergrößerung erzeugt keine neuen Details.

Der Zielatlas enthält Base Color, Tangent-Normal und sinnvoll gepackte AO/Roughness/Metallic-Kanäle plus getrennte Emissions-/Lackmaske. Originaldateien bleiben erhalten. Die Godot-Dokumentation beschreibt die Materialkanäle und die Unterschiede zwischen StandardMaterial3D und ORMMaterial3D; daraus folgt keine automatische Qualitätsfreigabe eines konkreten Modells. [Q3]

Der aktuelle Adapterentwurf behandelt konservativ nur geeignete opake Albedo-Materialien. Bereits reichhaltige PBR-, transparente oder anderweitig nicht unterstützte Materialien werden erhalten. Serienfarben werden nicht neu eingefärbt. Die Lackmaske ist eine begrenzte Übergangslösung; korrekt produzierte Materialmasken bleiben der nachhaltige Auftrag.

## 9. Neue Wunsch-Karts

Die folgenden Fahrzeuge sind eigenständige Produktionsvorschläge. Ihre Beliebtheit ist noch nicht durch Kindertests belegt. Überschneidungen mit vorhandenen Designs werden zuerst geprüft; gute bestehende Karts werden thematisch weiterentwickelt statt nur umbenannt.

| Priorität | Konzept | Unverwechselbare Details |
| --- | --- | --- |
| Hoch | Sternenblitz - Super-Sport | Kompakte breite Spur, prägnante Lichtsignatur, gut lesbare Flügel, tiefes Cockpit |
| Hoch | Dino-Donner | Robuste Dino-Schnauze, weiche Panzerplatten, Schwanz als Heckform, kräftige Räder |
| Hoch | Sternenretter - Feuerwehr | Gerollter Schlauch, Werkzeugfach, klare rot-weiße Form, abschaltbares Blaulicht ohne aggressives Blinken |
| Hoch | Mondmagie - Einhorn | Perlmuttflächen, sternförmige Leuchten, kurze magische Schweifspur, klare mechanische Basis |
| Mittel | Brummkoloss - Monster | Große Reifen, sichtbar arbeitende Federung, kantiger freundlicher Aufbau |
| Mittel | Kometenrakete | Doppeldüse, stabile Radbasis, Hitzeschutzdetails, kurzer gut lesbarer Boost |
| Mittel | Blaulichtflitzer - Polizei | Eigenes Lumo-Design, Lichtbalken, Funkantenne, blaue Akzente ohne reales Hoheitszeichen |
| Mittel | Buddelboss - Baustelle | Kleine bewegliche Schaufel, robuste Gelenke, Baustellenstreifen, geschütztes Cockpit |
| Mittel | Orbit-Buggy - Weltraum | Rover-Räder, Sauerstoff-/Werkzeugmodule, faltbare Antenne, Sternenkarte |
| Mittel | Schatzsegler - Piraten | Holz/Metall-Kontrast, kleines Segelmotiv, Schatzkiste und Tauwerk |
| Mittel | Pfotenflitzer - Tierfamilie | Unterschiedliche echte Tier-Silhouetten statt identischer Körper mit anderen Farben |
| Mittel | Burgwächter - Ritter | Schildform, kleine Zinnen, robuste Beschläge, freundliche Wappenmotive |
| Später | Zuckerwirbel | Bonbonfarben, klar getrennte glänzende/raue Flächen, Waffel-/Lakritzdetails |
| Mittel | Neonfunke | Dünne emissive Linien, dunkle robuste Flächen, gut sichtbare Kontur ohne überstrahlte Ansicht |
| Später | Wolkenschweber - Hover | Sichtbare Schubmodule, glaubwürdige Höhenführung, gesondert geprüfte Fahrdarstellung |
| Mittel | Waldpfad - Offroad | Profilreifen, Unterbodenschutz, Gepäck, Federweg und kontrollierte Staubfahne |
| Mittel | Schneestern | Eis-/Schneeakzente, wintertaugliche Räder, warme Leuchten, klare Sichtbarkeit auf heller Strecke |
| Später | Sternenkutsche | Elegante Kutschenlinie, robuste Räder, schwebender Schmuck nur als Detail, für alle Kinder offen |
| Später | Robo-Pilot | Mechanische Arme als Dekoration, Paneldetails, Statuslicht und freundliche Roboterfront |

Ein erstes Referenzpaket umfasst vier bewusst unterschiedliche Motive. Erst nach Material-, Anker-, LOD- und Renntest wird die restliche Familie produziert. Alle Fahrzeuge müssen mit vorhandener Steuerung und fairen Spielregeln funktionieren; kosmetische Wünsche begründen keine ungeprüften stärkeren Werte.

## 10. Blender- und Asset-Produktion

Der verbindliche Weg je Kart ist: Konzept/Zielbild, Blockout, High-Poly, spielgeeignetes Low-Poly, UVs, PBR-Texturen, LOD0/1/2, Godot-Material, Fahreranker/Kollision, Vorschau-Render, Garagen-Render und Ingame-Abnahme. Jeder Schritt liefert überprüfbare Dateien, keine bloße Statusmeldung.

**Abgabe je Asset:** editierbare Blender-Masterdatei mit benannten Collections, GLB-Exporte, Texturquellen, LOD-Varianten, Maße/Pivots/Anker, Lizenz-/Herkunftseintrag, Exportversion, Prüfsummen und Vergleichsbilder. Ein Manifest dokumentiert Dreiecke, Materialzahl, Texturgrößen, Bounding Box, Vorwärtsachse und fehlende Abhängigkeiten. Der Import muss ohne manuelle Nachkorrektur reproduzierbar sein.

Für den ersten Referenzkart werden Körper, Räder, Achsen, Sitz, Lenkrad und Sonderteile getrennt prüfbar aufgebaut. Die Detailreduktion bewahrt Silhouette, Räder und Fahrerposition. Die Kollisionsform bleibt einfach. Fahrer werden nicht durch beliebiges Skalieren passend gemacht. Materialgrenzen, Flächenrichtung, Normalen/Tangenten, überlappende Geometrie und flackernde Oberflächen sind echte Abnahmepunkte.

**Priorisierte Assetaufträge:** zuerst die drei materialgeprüften Nahhüllen; dann die übrigen 11 Meshy-Hüllen in einer identischen Mess-/Sichtmatrix; danach Fahrer-Silhouetten und Sitzkontakt; anschließend das gemeinsame Garagen-Licht-/Materialpaket. Neue Wunsch-Karts beginnen nach Freigabe des Referenzpakets. Neue Streckendetails werden nur dort erzeugt, wo ein tatsächlicher Kameravergleich eine Lücke zeigt.

## 11. Garage und Menüführung

Die vorhandene 3D-Garage wird zur klar geführten Fahrzeugbühne. Das gewählte Fahrzeug erhält den wichtigsten Bildbereich. Der Hintergrund bleibt räumlich, aber ruhiger und dunkler als Karosserie und Fahrer. Ein Hauptlicht zeichnet die Formen, ein Fülllicht erhält dunkle Flächen und ein zurückhaltendes Kantenlicht trennt die Silhouette. Reflexionen sollen Material erklären, nicht die ganze Ansicht überstrahlen.

Bedienung: Fahrzeug auswählen, drehen/ansehen, eine konkrete Kategorie verändern, Ergebnis vergleichen und bestätigen. Eine eindeutige Rückkehr führt zur Strecke beziehungsweise zum Rennen. Kamera-Presets für Gesamtansicht, Cockpit, Räder und Sonderteil ergänzen die freie Drehung. Gesten über einem UI-Element dürfen nicht gleichzeitig die Kamera bewegen. Bestätigte Teile, Besitz und Auswahl bleiben profilgebunden erhalten.

Die Hauptnavigation führt mit wenigen klaren Entscheidungen zu **Rennen**, **Garage** und den bereits vorhandenen weiteren Spielmodi. Streckenauswahl zeigt echte Vorschauen, Schwierigkeit und markante Eigenschaften. Ladeanzeigen verwenden tatsächliche Ladephasen statt erfundener Prozentwerte. Ergebnisbildschirme priorisieren Platzierung, verständliche Leistung, neue echte Freischaltung und nächste Aktion. Trophäen stammen aus gespeicherten Ergebnissen.

Für schmale Displays stehen Auswahl und Aktionen unter der Bühne, auf breiten Flächen seitlich. Die Vorschau aktualisiert sich bei Interaktion; dekorative Dauerbewegung ist abschaltbar. Auf niedrigen Profilen bleiben Raumwirkung, Silhouette und Materialtrennung erhalten, während Schattenauflösung, Partikel und Hintergrunddetails sinken.

## 12. Rennpräsentation und Performance

Die Rennrunde erhält abgestimmte Startaufstellung, überspringbare Vorschau, deutliches Startsignal, verständlichen Boost und einen klaren Zieleinlauf. Kleine Fahrwerks-, Fahrer- und Kamerareaktionen vermitteln Bewegung. Eine optionale Kamerawackelstärke bleibt begrenzt; der Blick auf Kurve und Strecke hat Vorrang.

Reifen-/Driftspuren werden begrenzt und wiederverwendet. Für Kompatibilitätsprofile sind geeignete einfache Spurmeshes oder andere ausdrücklich unterstützte Verfahren zu wählen. Staub, Wasser, Matsch und Schnee unterscheiden sich nach Untergrund. Item-Effekte zeigen Ursache, Wirkung und Ende. Kollisionsfeedback ist sichtbar und hörbar, ohne den nächsten Steuerimpuls zu verdecken.

Godot 4.6 unterscheidet Compatibility, Mobile und Forward+. Die offizielle Dokumentation empfiehlt für mobile Projekte Mobile oder Compatibility entsprechend Hardware und Funktionsbedarf; ein Rendererwechsel kann Material- und Lichtanpassungen erfordern. Ein Wechsel zu Vulkan ist deshalb ein eigenes Vergleichspaket und kein pauschaler Qualitätsschalter. [Q4]

### Vorgeschlagene Startbudgets - noch keine Messwerte

| Profil | Visueller Schwerpunkt | Messziel und Freigabe |
| --- | --- | --- |
| Leicht | Klare Konturen, niedrigere interne Auflösung, wenige Effekte, vereinfachte Schatten/Umgebung | Stabile Bedienung und konsistente Darstellung auf dem tatsächlich getesteten Tablet |
| Ausgewogen | Gute Materialtrennung, mittlere Details, kontrollierte Partikel | 60 FPS als Entwicklungsziel; geeignete Senkung bei längerfristiger thermischer Belastung |
| Hoch | Bessere Texturfilterung, feinere Schatten, mehr sichtbare Details | Gemessene Framezeiten, Speicher und Temperatur auf physischem Fold7 |
| Sehr hoch | Zusätzliche Nahdetails und ausgewählte Effekte nur mit belegtem Nutzen | Separater längerer Lasttest; keine automatische Freigabe wegen Gerätepreis oder GPU-Namen |

60 FPS entsprechen rechnerisch ungefähr 16,7 ms pro Bild. Für die Abnahme zählen außerdem langsame Frames, lange Aussetzer, Ladezeit, Spitzenspeicher, Verhalten nach mehreren Rennen und Rückkehr aus dem Hintergrund. Zahlen für Dreiecks- und Effektbudgets werden nach dem Referenzkart und einer repräsentativen Strecke festgeschrieben. Ungeprüfte starre Grenzen für sämtliche Szenen wären Scheingenauigkeit.

## 13. Erweiterungsplan für alle Spiele

| Spiel | Gezielte Aufwertung | Abnahme einer fertigen Erweiterung |
| --- | --- | --- |
| Lumo World | Lesbare Weltkarte, verständliche Missionen, lebendige Orte, deutliche Verknüpfung von Erkundung, Dorf und Bauen | Mission finden/abschließen, Weltzustand speichern, Neustart und Rückkehr ohne Fortschrittsverlust |
| Cards | Bessere Tisch-/Handkartenlesbarkeit, verständliche Regelhilfe, ruhige Gegnerzüge, sauberer Ergebnisraum | Vollständige Partie in jedem angebotenen Modus, gültige Züge, Unterbrechung und Ergebnisbuchung |
| Quizshow | Fachlich passende Fragepools, verständliche Joker, stärkere Bühnenführung | Tatsächlicher Start, vollständiger Fragenlauf, Joker/Abbruch/Ergebnis ohne doppelte Belohnung |
| Memory | Themenkollektionen, klare Paar-Rückmeldung, abgestufte Brettgrößen | Merkphase, Auswahl, passende Paarlogik, Fehlerfall und gespeicherte Sammlung |
| Puzzle | Bessere Teilekonturen, passende Hilfen, stimmige Arbeitsfläche, weitere Bilder | Stück greifen/platzieren, drehen falls angeboten, speichern und unverändert fortsetzen |
| Jump & Run | Früh sichtbarer Weg, sichere Start-/Rücksetzpunkte, fairer Einstieg, klare Hindernisse | Jede angebotene Strecke tatsächlich laden; Laufen/Springen, Tod/Checkpoint, Ziel und Rückkehr |
| Rhythm | Eigene kurze Stücke, Latenzausgleich, Rhythmusaufbau und lesbare Notenbahnen | Hörbarer Ton, reproduzierbare Eingabezeit, Pause/Fortsetzung und unterstützte Ausgabegeräte |
| Schach | Geführte kleine Lernstellungen, klare Zuganzeige, passende Gegnerstufen | Legale Züge, Matt/Patt, Rochade/Umwandlung, Speichern und verständliche Hilfe |
| Sternenjagd | Gut erkennbare Wellen, abwechslungsreiche Sternmuster, klare Treffer- und Abschlussrückmeldung | Direkter Portalstart, vollständige drei Wellen, Ergebnis und erneuter Einstieg |
| Sternenpost | Erkennbare Zustellziele, kurze Geschichten, abwechslungsreiche Flugabschnitte | Brief annehmen, Ziel erreichen, Zustellung/Belohnung und Speicherung |
| 4 Gewinnt | Sauberer Brettfokus, verständlicher Gegner, Analyse nach der Partie | Gültiger Einwurf, Sieg/Unentschieden, Neustart, lokaler Zweispielermodus |
| Logikspiele | Weitere sorgfältig geprüfte Rätsel, Strategiehinweise, ruhige Darstellung | Eindeutige Lösung beziehungsweise klar erklärtes offenes Ziel; Klassen-/Schwierigkeitszuordnung |
| Lumo Kart | Referenzkart, starke Garage, vollständige Referenzrunde und danach Flotten-/Streckenskalierung | Material-/Mechanik-/Renn-/Speicher-/Performance-Nachweise für denselben Quellstand |

Die vorhandenen vier World-Missionspakete enthalten laut Code-/JSON-Inventar 4, 5, 3 und 12 Missionen. Das ist ein Bestand, keine Bewertung ihrer spielerischen Qualität. Prototyp-Markierungen im offenen Weltkern werden gesondert erfasst. Weitere Inhalte sollen diesen Kern vervollständigen und sinnvolle Entscheidungen ermöglichen, statt nur Karten und Sammelzahlen zu vermehren.

## 14. Konkrete Arbeits- und PR-Pakete

| Paket | Dateien beziehungsweise Zuständigkeit | Ergebnis und Annahmekriterium |
| --- | --- | --- |
| NG-01 Lernwerkstatt | Flutter `learning/lab/`, vorhandene Aktivitätenroute, zielgerichtete Tests | Suchbarer tatsächlicher Bestand; 40 erreichbare Erklärstationen; richtige Klasse/Fach/Route; keine falsche Kompetenzbuchung |
| NG-02 Baby Lumo | Conversation-Controller, Agent-Header, 2D-Rig/Avatar, bestehende Lebenszyklustests | Originalfigur im neuen Gesprächsstand; fremdes Audio, Stoppen, Pause und schmale Layouts geprüft |
| NG-03 Build-Herkunft | Godot-Installer, Request-Manifeste, bestehende APK-Prüfung | Falsche Engine wird abgewiesen; Flutter-/Godot-SHA, Version, Signatur und APK-Hash stimmen überein |
| NG-04 Materialreferenz | Godot Materialadapter/Shader, drei Originalmodelle, Rendervergleich | Farbe/UV/PBR erhalten; echte Sichtprüfung bei identischer Kamera und Beleuchtung; erst danach App-Pin |
| NG-05 Lernfilm-Vertrag | Vorhandene Erklärwidgets, Inhaltsmetadaten, lokale Audiopakete | Sechs fachlich geprüfte steuerbare Sequenzen mit Untertiteln und passender Folgeaufgabe |
| NG-06 Kart-Showroom | Bestehende Garage/Kamera/UI und gemeinsame Ressourcenprofile | Guter Fahrzeugfokus auf Phone/Fold, klare Gesten, keine Auswahl-/Kaufverluste, inaktive Vorschau stoppt |
| NG-07 Flotte und Fahrer | Blender-/Assetproduktion und reale Spielinstanzen | Je Design Sichtmatrix, Materialpaket, Anker/Kollision, LODs, Vorschau und vollständiger Renntest |
| NG-08 Spielequalität | Je tatsächlicher Flutter-/Godot-Route ein verantwortliches Paket | Alle 13 Portalwege, Speicherstände, Abbruch/Resume und Ergebnisfluss geprüft; gezielte Erweiterungen danach |

Die ersten Flutter-Pakete liegen auf `refresh/lumo-nextgen-20261129`, aufgesetzt auf dem aktuellen Integrationsstand. Der Godot-Materialzweig bleibt als eigener Draft reviewbar. Folgepakete werden auf dem akzeptierten gemeinsamen Stand angelegt; niemand beginnt dafür wieder am veralteten `main`. Ein neuer Flutter-Pin erfolgt erst nach überprüfbarer Übernahme eines Godot-Pakets. Ein Draft-PR ist keine Aufforderung zum ungeprüften Merge.

## 15. Definition von fertig

Ein Paket ist fertig, wenn seine neue Funktion sichtbar erreichbar ist, die fachliche beziehungsweise spielerische Wirkung stimmt, passende Tests für Erfolg und Fehlerfälle bestehen und keine alten Daten verloren gehen. Für visuelle Änderungen gehören echte Bilder aus dem zu prüfenden System dazu. Eine Blender-Ansicht eines Einzelassets wird entsprechend beschriftet und ersetzt keinen Godot- oder Android-Nachweis.

Die gemeinsame APK benötigt eine vollständig dokumentierte Paarung beider Repositories, eine neue eindeutige Version, bekannte Testsignatur, Prüfung der eingebetteten Daten, Installations-/Updateprüfung und eine Tour der relevanten Lern-/Spielwege. Eine große Dateigröße ist kein Qualitätsnachweis. Eine kleinere Datei ist ohne Inhaltsvergleich kein Beleg fehlender Funktionen.

Der aktuelle Arbeitsblock liefert überprüfbare erste Verbesserungen und einen vollständigen Produktionsplan. Die Gesamtvision „Next Generation“ bleibt offen, bis ihre visuellen, didaktischen, spielerischen und physischen Geräteziele tatsächlich abgenommen sind. Die verbleibende Arbeit wird deshalb als konkrete Produktionspakete und nicht als angeblich fertiges Produkt übergeben.

## Quellen und weiterführende Arbeitsunterlagen

- Q1: [RIS - Lehrplan der Volksschule, Anlage A, abgerufen am 29.11.2026](https://www.ris.bka.gv.at/NormDokument.wxe?Abfrage=Bundesnormen&Anlage=1&Gesetzesnummer=10009275).
- Q2: [Pädagogik-Paket - FAQ zu den neuen Lehrplänen](https://paedagogikpaket.at/massnahmen/lehrplaene-neu/faq.html).
- Q3: [Godot 4.6 - StandardMaterial3D und ORMMaterial3D](https://docs.godotengine.org/en/4.6/tutorials/3d/standard_material_3d.html).
- Q4: [Godot 4.6 - Renderer und Funktionsunterschiede](https://docs.godotengine.org/en/4.6/tutorials/rendering/renderers.html).
- [Flutter-Ausgangsstand und Version](https://github.com/Ullmann27/lumo-lernen/blob/15dd5623ff1ed1152a87f2575af5b612df6fe53f/pubspec.yaml).
- [Verbindliche Godot-Paarung](https://github.com/Ullmann27/lumo-lernen/blob/15dd5623ff1ed1152a87f2575af5b612df6fe53f/config/godot-source.json).
- [Bisheriger Lernatelier-Katalog](https://github.com/Ullmann27/lumo-lernen/blob/15dd5623ff1ed1152a87f2575af5b612df6fe53f/lib/features/learning/lab/learning_lab_catalog.dart).
- [Tatsächliche Spielportale](https://github.com/Ullmann27/lumo-lernen/blob/15dd5623ff1ed1152a87f2575af5b612df6fe53f/lib/features/games/spielwelt/spielwelt_routes.dart).
- [Baby-Lumo-PR #557](https://github.com/Ullmann27/lumo-lernen/pull/557) und [separater technischer Lauf](https://github.com/Ullmann27/lumo-lernen/actions/runs/46034943452).
- [Godot-Fahrzeugintegration](https://github.com/Ullmann27/lumo-godot/blob/76e9da9c572ddfdb050a7e5f7da3479cf8086515/scripts/games/kart_production_vehicle.gd).
- [Vorhandene 3D-Garage](https://github.com/Ullmann27/lumo-godot/blob/76e9da9c572ddfdb050a7e5f7da3479cf8086515/scripts/games/kart_garage_showroom.gd).
- Ergänzende genaue Arbeitsumfänge: `EXECUTION_SCOPE.md`, `LEARNING_WORKSHOP.md`, `KART_GAMES_PRODUCTION.md` und der aktuelle Abschluss-/Prüfbericht.
