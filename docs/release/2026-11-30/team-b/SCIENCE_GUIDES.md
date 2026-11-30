# Sachunterricht: 34 zusätzliche lokale Lernführungen

Stand: 30. November 2026, nach Produktfreeze. Zusatzauftrag von Team-B-Koordination nach Abschluss des Storepakets. Implementiert in `lib/features/learning/lab/learning_workshop_science_guides.dart`; B1 hat die Registrierung in `learning_workshop_catalog.dart` übernommen und geprüft.

## Konkreter Umfang

Die Ergänzung entspricht exakt den 34 fehlenden Einträgen des vorher erzeugten Inventars: Klasse 1 zehn, Klasse 2 acht, Klasse 3 elf, Klasse 4 fünf. Die vier vorhandenen Sachunterrichtsführungen bleiben erhalten. Die Ergänzung schließt Kataloglücken; sie beweist keine vollständige Abdeckung des österreichischen Lehrplans und keinen gemessenen Lernerfolg.

Jede Führung enthält drei konkrete Erklärungsschritte, zwei alternative Zugänge, eine geschlossene oder klar begrenzte Kontrollfrage, ausdrücklich richtige Antworten, eine Begründung und mindestens einen auf eine bestimmte Fehlantwort zugeschnittenen Hinweis. Es wird keine offene persönliche Selbstauskunft als falsch bewertet. Beispielprofile, Abstimmungen, Messreihen und Lernrouten sind als Beispiele erkennbar. Kein Cloudzugriff, keine neue Abhängigkeit und keine Änderung bestehender Lernstände.

| Klasse | Ergänzte Themen |
|---|---|
| 1 | Verkehr; Familie und Gemeinschaft; Zeit und Kalender; Körper; Tag und Nacht; Wetter; Jahreszeiten; Tiere; Wer bin ich?; Monate und Wochentage |
| 2 | Zeit und Kalender; Verkehr; Berufe; Körper; Familie und Gemeinschaft; Pflanzen; Jahreszeiten; Tiere |
| 3 | Ernährung; Bundesländer Österreichs; Verkehr; Pflanzen; Körper; Zeit und Kalender; Wetter; Familie und Gemeinschaft; Berufe; Tiere; Österreich-Reise |
| 4 | Ökosysteme; Geschichte; Geografie Österreich; Kontinente und Ozeane; Diagramme lesen |

## Fachliche Entscheidungen

- **Tag/Nacht/Jahreszeiten:** Die Erddrehung erklärt Tag und Nacht. Die geneigte Erdachse erklärt den jahreszeitlichen Lichtunterschied; eine vermeintliche besondere Sonnennähe im österreichischen Sommer wird nicht als Ursache gelehrt. Sommer-/Winteraussagen sind auf Österreich begrenzt, einzelne Wettertage werden nicht verallgemeinert.
- **Tiere:** Federn werden als Vogelmerkmal genutzt, Fliegen nicht als notwendiges Merkmal. Die sechs Insektenbeine beziehen sich ausdrücklich auf den typischen erwachsenen Körperbau. Spinnen werden getrennt behandelt. Beim Schmetterling werden Ei, Raupe, Puppe und Falter unterschieden; die fehlerhafte Verallgemeinerung, jede Puppe stecke in einem Kokon, wird nicht übernommen.
- **Pflanzen:** Wasseraufnahme an der Wurzel, Lichtnutzung in grünen Blättern sowie Blüte/Frucht/Samen sind getrennt. Nicht jede Blüte wird als garantiert fruchttragend dargestellt. Die Begriffe Bestäubung und Befruchtung werden nicht gleichgesetzt.
- **Körper/Ernährung:** Reine Sachinformationen zu Hören, Gelenken, Muskeln, Herz, Lunge und Lebensmittelherkunft. Keine Diagnose, Dosierung, individuelle Ernährungsempfehlung oder körperliche Belastungsübung. Herkunft von Haferflocken und Kuhmilch ist keine Bewertung einer Ernährungsweise.
- **Verkehr:** Die Beispiele sind Papier-/Modellsituationen und ersetzen keine Begleitung auf einem realen Schulweg. Rot an der Fußgängerampel, eingeschränkte Sicht und tote Winkel werden unterschieden. Gute Sicht allein wird nicht als Erlaubnis zum unachtsamen Losgehen erklärt.
- **Österreich:** Bundesland, Landeshauptstadt, Bundeshauptstadt und Nachbarstaat werden getrennt. St. Pölten gehört zu Niederösterreich, Linz zu Oberösterreich. Die Lernroute ist kein aktueller Fahrplan. Es werden keine wechselnden Bevölkerungs- oder Regierungszahlen verwendet.
- **Geschichte:** 1918, 1955 und 1995 dienen als belegte Zeitleistenpunkte. Der Staatsvertrag wird als 1955 unterzeichnet bezeichnet; Neutralitätsgesetz und Staatsvertrag werden nicht gleichgesetzt.
- **Kontinente/Ozeane:** Ein verwendetes Schulmodell wird ausdrücklich benannt. Die Einteilung wird nicht als einzig mögliche universelle Kontinentenzahl ausgegeben. Benannte Ozeanbereiche gehören zum verbundenen Weltmeer. Die Kontrollfrage unterscheidet Atlantik und Europa und hängt nicht von einer umstrittenen Zählkonvention ab.
- **Daten/Diagramme:** Wetterwerte und Pflanzenzahlen sind eigens erstellte Beispiele. Grad Celsius, gleiche Messzeit und Zeichenschlüssel werden vor dem Vergleich genannt. Ein Kreis entspricht zwei Pflanzen; ein Kreis Unterschied bedeutet daher zwei Pflanzen Unterschied.

## Primärquellen und Abruf

Alle folgenden Quellen wurden am **30. November 2026** recherchiert. Die Texte der Lernführungen sind neu formulierte Beispiele. Es wurden keine Lehrbuchseiten, Bilder oder Tabellen in die App kopiert.

| ID | Quelle | Geprüfte Grundlage |
|---|---|---|
| SC01 | [oesterreich.gv.at – Fußgänger im Straßenverkehr](https://www.oesterreich.gv.at/de/themen/mobilitaet/Fussgaenger) | Ampel, Aufmerksamkeit, Sichtgrenzen und tote Winkel. |
| SC02 | [ESA Kids – Tag, Nacht und die Jahreszeiten](https://kids.esa.int/de/lessons_day_night_and_the_seasons/) | Erddrehung, Tageslicht/Nacht. |
| SC03 | [NASA Space Place – What Causes the Seasons?](https://spaceplace.nasa.gov/seasons/en/) | Achsenneigung, Nord-/Südhalbkugel; Jahreszeiten nicht als bloßer Abstandseffekt. |
| SC04 | [GeoSphere Austria – Messwerte Wetterstationen](https://www.geosphere.at/de/karten/aktuelles-wetter/messwerte-wetterstationen) | Wettergrößen, Temperatur und Einheiten. Beispielwerte in der App sind keine abgeschriebenen aktuellen Messdaten. |
| SC05 | [Naturhistorisches Museum Wien – Frisch gemausert](https://www.nhm.at/presse/pressemitteilungen/frisch-gemausert-pressekonferenz) | Federn als Vogelmerkmal. |
| SC06 | [Verband der Naturparke Österreichs – Insektenfibel](https://www.naturparke.at/fileadmin/user_upload/Naturparke/Bilder-PDFs-Naturparke-Oesterreich/4-Schulen-Kindergaerten/Materialien/Insektenfibel_ARGE_Naturparke_c_Georg_Derbuch.pdf) | Erwachsene Insekten und Spinnen, unterschiedliche Beinzahl; Larven gesondert. |
| SC07 | [Naturparke – Materialien für Schulen und Kindergärten](https://www.naturparke.at/netzwerk-mach-mit/schulen-und-kindergaerten/materialien/) | Schmetterlingsentwicklung. Nur der belegte Stadiengang wird verwendet, keine pauschale Kokonbehauptung. |
| SC08 | [Gesundheit.gv.at – Bewegungsapparat](https://www.gesundheit.gv.at/krankheiten/koerper/bewegungsapparat/koerperhaltung.html) | Knochen, Gelenke und Muskeln; Unterrichtsbeispiel, keine Behandlungsempfehlung. |
| SC09 | [Gesundheit.gv.at – Herz, Kreislauf und Gefäße](https://www.gesundheit.gv.at/krankheiten/herz-kreislauf/info.html) | Herzpumpe und Gasaustausch in der Lunge. Zahlen zu Erwachsenenpuls/-leistung werden nicht auf Kinder übertragen. |
| SC10 | [Vorarlberger Bildungsservice – Die Wurzel](https://bio.vobs.at/botanik/b-wurzel.php) | Wasser-/Mineralstoffaufnahme und Verankerung. |
| SC11 | [öbv, Originalverlag – BioTOP 1, Aufbau von Pflanzen](https://www.oebv.at/flippingbook/9783209115379/104/) | Blätter, Blüten, Samen-/Fruchtbildung. Fachverantwortliche Verlagsquelle, kein amtlicher Gesetzestext. |
| SC12 | [Bundeszentrum für Ernährung – Projekttage Ernährung](https://www.bzfe.de/schule-und-kita/material-fuer-die-schule/grundschule/projekttage-ernaehrung) | Lebensmittelherkunft/Getreide als sachlicher Unterrichtszugang. Keine Mengenempfehlungen übernommen. |
| SC13 | [Bundesministerium – Berufsprofil Bäckerei](https://www.bmwet.gv.at/Themen/Lehre-und-Berufsausbildung/lexicon/B/Baeckerei.html) | Teigherstellung, Formen und Backen als berufliche Tätigkeiten. |
| SC14 | [Amtliches Migrationsportal – Geografie und Bevölkerung](https://www.migration.gv.at/de/leben-und-arbeiten-in-oesterreich/oesterreich-stellt-sich-vor/geografie-und-bevoelkerung/) | Neun Bundesländer, Hauptstädte und acht Nachbarstaaten. Zeitabhängige Einwohnerzahlen nicht übernommen. |
| SC15 | [Österreichisches Parlament – Bund und Länder](https://www.parlament.gv.at/verstehen/politisches-system/bund-laender) | Föderale Gliederung Österreichs. |
| SC16 | [Parlament – Geburt der Republik](https://www.parlament.gv.at/verstehen/historisches/1918-1945/geburt-der-republik) | Ausrufung der Ersten Republik 1918. |
| SC17 | [Parlament – Staatsvertrag und Neutralität](https://www.parlament.gv.at/verstehen/historisches/1945-1995/staatsvertrag) | Unterzeichnung des Staatsvertrags 1955; Trennung von Neutralitätsbeschluss. |
| SC18 | [Bundeskanzleramt – Geschichte der EU](https://www.bundeskanzleramt.gv.at/agenda/europa/die-europaeische-union/geschichte-der-eu.html) | Österreichischer EU-Beitritt 1995. |
| SC19 | [BBC Teach – The World, Lehrnotizen](https://teach.files.bbci.co.uk/teach/geography/primary_geography_explain_this/the_world_notes.pdf) | Beispiel einer sieben Kontinente verwendenden Schuleinteilung; Ozeannamen. Keine Übernahme der vollständigen Unterrichtsvorlage. |
| SC20 | [NOAA – How many oceans are there?](https://oceanservice.noaa.gov/facts/howmanyoceans.html) | Ein verbundenes Weltmeer und geografisch benannte Bereiche. |
| SC21 | [Umweltbundesamt – Ökosystemintegrität](https://www.umweltbundesamt.de/themen/luft/luftschadstoffe-oekosysteme/wirkungen-auf-oekosysteme/oekosystemintegritaet) | Zusammenwirken von Lebewesen und Umweltbedingungen. |

Alltagssituationen zu Abwechseln, Interessen und Gesprächsregeln sind ausdrücklich gewählte pädagogische Beispiele. Sie werden nicht als allgemeines Gesetz, wissenschaftlich gemessene Wirkung oder vollständig geprüfte Sozialkompetenz ausgegeben. Kalender-/Rechenkontrollen haben ihre notwendigen Angaben direkt im Aufgabentext.

## Validierung und unabhängige Prüfung

`dart format lib/features/learning/lab/learning_workshop_science_guides.dart` wurde erfolgreich ausgeführt. B1 hat alle 34 Führungen fachlich gegengelesen und keine falsche Musterlösung gefunden. Die gemeldeten Präzisierungen wurden eingearbeitet und nochmals gegengelesen: Wörter für Tagesabschnitte statt des grammatisch anderen Begriffs Zeitwörter, verständliche Abgrenzung eines durch Verletzung fehlenden Beins, konkrete Wetterbeobachtung statt unklarer Immer-Formulierung, genaue Vorgabe von Tageszahl und Monatsname, zusätzliche Antwort „das Puppenstadium“, getrennte Nord-/Südamerika-Chips, eindeutige Diagrammfrage und ausdrücklich verlangte Namen/Farbnamen bei begrenzten Antworten.

Der anschließend von B1 ausgeführte reine Dart-Probelauf ist in [b1-science-catalog-probe.json](evidence/b1-science-catalog-probe.json) festgehalten und wurde von B3 eingesehen: **3.431 Prüfungen bestanden**, darunter 34 unabhängig angelegte Science-Antwortpaare, alle **38 Sachunterrichtskombinationen** und global **238 von 238 vorhandenen Katalogkombinationen**, ohne fehlende oder doppelte Guidekombination. Die 93 ursprünglichen Führungen und neun ursprünglichen Modelle bleiben erhalten; insgesamt sind 16 interaktive Modelle registriert. Der Probelauf ist ausdrücklich kein Androidlauf und kein Lehrplanvollständigkeitsnachweis. Die vorhandene Antwortprüfung wurde durch diese Inhalte nicht verändert.

Die zusätzlichen 35 Deutschführungen sowie die 40 Rechtschreib-/Schreibführungen von B1 wurden im Gegenzug von B3 vollständig gelesen. Geprüft wurden Musterlösungen, Begriffsverwendung, begrenzte Antwortfragen, Groß-/Kleinschreibung und die Grenze zwischen einer Textkontrolle und einer tatsächlichen Handschrift-/Motorikprüfung. Dabei wurde kein weiterer fachlicher Freigabeblocker gefunden; die vorgeschlagene klarere Umlautformulierung hat B1 übernommen.

Die Autorenprüfung hat zusätzlich den Tagesabschnittssatz präzisiert: Auf Abend und Nacht folgt der nächste Morgen. Hinweise zu internen Veröffentlichungsthemen oder medizinischer Prüfung stehen in diesem Bericht, nicht in den Kinderaufgaben. Produktdateien wurden nach dem bestätigten Freeze nicht mehr geändert.
