# LUMO-Gesamtrefresh – Lieferabdeckung und offene Abnahmen

**Stand: 29.11.2026.** Unabhängiger Dokumentabgleich des vollständigen Nutzerauftrags. Diese Datei ergänzt ausschließlich Planung, Zuordnung und Abnahmekriterien. Für diesen Abgleich wurden keine neuen Produkttests ausgeführt und keine App-, Spiel-, Asset- oder Buildquellen geändert. Aktueller CI-/APK-/Release-Status gehört in den zentralen Integrationsbericht; ältere Protokolle werden hier nicht auf neue Quellstände übertragen.

## 1. Ergebnis und Leseschlüssel

**Alle 16 verlangten Ergebnisarten besitzen konkrete Fundstellen. Alle 19 gewünschten Kartthemen und alle zwölf Produktionsschritte sind beschrieben.** Der Themenbaum erfasst die acht digitalen Lernbereiche und die fünf ausdrücklich gewünschten praktischen/kreativen Bereiche. Die Spieleplanung umfasst die 13 im Auftrag genannten Portale/Spiele sowie fünf weitere im Godot-Bericht identifizierte Bereiche.

Damit ist die konzeptionelle Abdeckung umfangreich. Die vollständige didaktische, grafische und spielerische Abnahme des Gesamtprodukts ist weiterhin offen. Besonders fehlen eine redaktionell freigegebene Kompetenz-/Inhaltsmatrix, die Sichtabnahme sämtlicher Fahrzeuge/Fahrer, vollständig durchgespielte Spiel- und Missionsmatrizen und gerätebezogene Leistungsnachweise. Abschnitt 8 macht daraus ausführbare Produktionsaufträge mit Liefergegenständen und Abschlusskriterien.

| Kennzeichen | Bedeutung |
|---|---|
| **I – implementiert / geprüft** | Eine konkrete neue Funktion mit benanntem Ausführungsnachweis ist dokumentiert. Die Aussage gilt ausschließlich für den angegebenen Prüfstand. |
| **B – Bestand belegt** | Vorhandener Code, Inhalt oder Asset ist im Audit identifiziert; damit ist noch keine neue vollständige Spielsitzung oder Qualitätsfreigabe nachgewiesen. |
| **P – Produktionsauftrag** | Ziel, Arbeit und Abnahme sind beschrieben; die daraus entstehende Funktion oder Assetserie ist noch nicht als geliefert ausgewiesen. |
| **N – nicht nachgewiesen** | Der geforderte Abschlussbeleg fehlt in den hier geprüften Unterlagen. Das bedeutet nicht automatisch, dass eine Funktion im Repository fehlt. |

### Geprüfte Hauptunterlagen

| Kürzel | Dokument | Fundstellen werden nach den vorhandenen Abschnittsnummern angegeben |
|---|---|---|
| **MP** | [MASTERPLAN.md](MASTERPLAN.md) | Gesamtauftrag, Bestandsbefunde, alle Konzepte, acht übergreifende Arbeitspakete, Definition von fertig |
| **LW** | [LEARNING_WORKSHOP.md](LEARNING_WORKSHOP.md) | Lernbestand, Fächer, 40 Stationen, 60 vorhandene Projekte, Hilfen, Klassen, lokale Medien und erste Prüfungen |
| **WM** | [WORKSHOP_INTERACTIVE_MODELS.md](WORKSHOP_INTERACTIVE_MODELS.md) | Zweite Modellwelle: sechs Modelltypen in acht Stationen, endgültiger 41-Fälle-Lauf und zwei echte Aufnahmen |
| **KG** | `Ullmann27/lumo-godot`, [KART_GAMES_PRODUCTION.md](../../../lumo-godot/docs/nextgen_refresh_20261129/KART_GAMES_PRODUCTION.md) | Aktive Garage, Flotte, Materialstichprobe, 19 Motive, zwölf Produktionsstufen, alle Spiele, Qualitätsgates |

Der KG-Link setzt bei einer lokalen Gesamtauslieferung die beiden Repositories als benachbarte Verzeichnisse voraus. Zusätzlicher eingesehener Vorbeleg für Baby Lumo: [baby-integration-flutter.log](evidence/baby-integration-flutter.log), Abschluss **17 bestandene Fälle** einschließlich zweier Capture-Fälle. Das ist ein vorhandener Protokollstand, kein in diesem Dokument neu ausgeführter Lauf.

## 2. Die 16 ausdrücklich verlangten Ergebnisse

| Nr. | Verlangtes Ergebnis | Konkrete Fundstelle | Status und tatsächliche Aussagegrenze | Verbleibender Abschlussauftrag |
|---:|---|---|---|---|
| 1 | Klare Analyse des aktuellen Zustands | MP §1–2; LW §2–4; KG §1–3 und §8 | **B/P:** Quelleninventar, Routen, Inhalte und drei binär untersuchte Nahhüllen sind dokumentiert. **N:** vollständige aktuelle Sicht-/Geräteprüfung aller Module. | COV-A01: Bestands- und Durchspielmatrix mit Belegen pro tatsächlichem Ziel; Quellenbefund von reproduziertem Fehler trennen. |
| 2 | Wichtigste Schwächen | MP §2; LW „Ehrliche Schwächen“; KG §3.3 | **B/P:** Orientierung, Erklärungstiefe, fehlende Vollzuordnung, Materialunterschiede, mögliche LOD-Differenzen und flacher Nutzer-Gesamteindruck benannt. Risiken sind von nachgewiesenen Fehlern getrennt. | COV-A01/COV-K01: jede offene Qualitätsvermutung mit Vergleichsbildern oder Reproduktion bestätigen oder ausdrücklich verwerfen. |
| 3 | Prioritätenliste | MP §2 und §14; LW §8; KG §3.3 und §9 | **P:** kritisch/hoch/mittel/später vorhanden. Fahrzeugwellen waren zwischen MP und KG unterschiedlich zugeschnitten. | Die verbindliche Reihenfolge dieses Abgleichs steht in §5 und §8; keine gleichzeitige ungetestete 19-Fahrzeug-Welle. |
| 4 | LUMO-Gesamtrefresh-Konzept | MP §3–15; KG §8.3 | **P**, mit ersten **I**-Paketen: gemeinsame Sprache, visuelle Identität, Navigation, Lernen, Spiele, Skalierung und Datenerhalt beschrieben. | COV-U01 und COV-Q01: gemeinsame Komponenten-/Navigationsabnahme über Lernen und Spiele; sichtbare Wirkung am integrierten Stand nachweisen. |
| 5 | Großes Lernwerkstatt-Konzept | LW §5–8; MP §5–6; WM §1–3 | **I:** suchbarer Einstieg, 40 Stationen und acht Stationen mit sechs Modelltypen. **P:** vollständiger Themen- und Hilfenausbau. **N:** geprüfte lückenlose Kompetenzabdeckung. | COV-L01 bis COV-L04: redaktionelle Matrix, weitere Hilfepakete, praktische Werkstätten und lokale Mikrotutorials. |
| 6 | Lumo-Lernen-Modernisierungskonzept | MP §4; LW §4 und §6 | **I:** Werkstattfilter, klare Klassenansicht und tatsächliche Folgerouten. **P:** Start-/Fach-/Themenführung und Voraussetzungenbaum für die gesamte Lern-App. | COV-U01: Start → Fach → Thema → Verstehen/Üben einschließlich Rückkehr und ehrlichem Fortschrittsstatus als vollständigen Referenzweg umsetzen. |
| 7 | Baby-Lumo-Integrations- und Ausbaukonzept | MP §7 und NG-02; vorhandenes Baby-Protokoll; LW §6 | **I/B:** selektive 2D-Rig-Integration und separater lokaler Prüfnachweis dokumentiert. **P:** wiederkehrende Tutorführung und spätere 3D-Produktion. **N:** direkte Anbindung der 40 neuen Guides; vollständiges 3D-Skelett nicht belegt. | COV-B01: aktuelle Guide-/Aufgaben-ID, angeforderte Hilfe, Audiozuordnung, Stop/Lifecycle, ruhiger Pop-in und freie Antwortfläche gemeinsam abnehmen. |
| 8 | Lumo Kart Next-Gen-Upgrade-Konzept | MP §8 und §11–12; KG §2–5, §7, §10 | **B/P:** vorhandene 3D-Technik und Zielqualität beschrieben. Materialadapter als begrenzter Kandidat mit technischem Vorbeleg; keine daraus abgeleitete vollständige Grafikauslieferung. | COV-K01 bis COV-K04: komplette Sichtmatrix, echte PBR-Piloten, kohärente Garage, gemessene Referenzrunde. |
| 9 | Fahrzeug-Refresh-Konzept | MP §8 und §10; KG §3 und §5 | **B/P:** alle verlangten Bauteile als Auditdimensionen, Plattform-/Ankererhalt, PBR und LOD-Verträge vorhanden. **N:** Abnahme jedes der 24 Designs und sämtlicher Fahrer. | COV-K01/K02: 24 Designzeilen, zehn Fahrerzeilen und dazugehörige vollständige Bilder/Anker-/LOD-Nachweise. |
| 10 | Liste neuer Wunsch-Karts | MP §9; KG §6 | **P:** alle 19 Themen vorhanden. Namen sind Arbeitsnamen; tatsächliche Kinderpräferenzen und neue ausgelieferte Fahrzeuge sind nicht nachgewiesen. | §5 ordnet beide Namenslisten eindeutig zu und legt die ersten Produktionswellen fest. Auswahltests bleiben ein eigener Nachweis. |
| 11 | Garage- und Menü-Redesign | MP §11; KG §7.1 | **B/P:** vorhandener Showroom erhalten; Hauptmenü, Modus, Fahrzeug, Fahrer, Tuning, Strecke, Laden, Ergebnis und Freischaltung beauftragt. | COV-K03: eine tatsächliche Bühne mit vollständigem Auswahl-/Zurück-/Fortsetzenfluss; keine parallele zweite Garage. |
| 12 | Erweiterungskonzept aller übrigen Spiele | MP §13; KG §8.1–8.3 | **B/P:** alle ausdrücklich genannten Spiele sowie Lumo Lauf, Bauwelt, Dorf, Schatzsuche und Kart-Parcours behandelt. **N:** komplette neue Durchspiel- und Erweiterungsabnahme. | §7 und COV-G01: je Spiel ein kleines abgeschlossenes Inhaltspaket und eine vollständige Route inklusive Pause, Ergebnis und Rückkehr. |
| 13 | Branch-/PR-Struktur | MP §14; LW „Liefer- und Branchstruktur“; KG §9 | **B/P:** isolierter Refresh-Zweig und sinnvolle Folgepakete beschrieben. Vorgeschlagene Branch-/PR-Namen sind keine Behauptung, dass diese Remotes bereits existieren. | COV-Q01: akzeptierte Basen, Verantwortliche, Abhängigkeiten, Rücknahme und tatsächlich angelegte PRs im zentralen Handoff erfassen. |
| 14 | Konkrete Asset-/Blender-/Render-Aufträge | MP §10; KG §5.2–5.4 und „Präziser Blender-Arbeitsauftrag“ | **P**, mit **B**-Assetstichprobe: zwölf Stufen, Maps, Anker, Quellen und Reject-Kriterien stehen fest. **N:** fertig produzierte neue vollständige PBR-/LOD-Serien. | §6/COV-K02: jede Stufe mit Datei, Bericht und Freigabeverantwortung abschließen; neutrale Bilder ersetzen keine Ingame-Bilder. |
| 15 | Konkrete Godot-/Flutter-Aufgaben | MP NG-01 bis NG-08; LW §8; KG G0 bis G7; WM §2 | **I:** Werkstatt- und Modellpaket; weitere Integration im übergreifenden Stand. **P:** restliche Code-/Inhaltspakete mit konkreten Zuständigkeiten. | §8 präzisiert Inputs, Ausgaben, Abhängigkeiten und Abnahmesignale für die offenen Pakete. |
| 16 | Empfehlungen: ersetzen, verbessern, neu erstellen | MP §8–10; KG §3, §5, §9; LW §5 | **P/B:** wertvolle bestehende Module und Mechanik bewahren; Hüllen/Materialien gezielt verbessern; neue Inhalte und geprüfte Themenfahrzeuge produzieren. | §9 liefert eine explizite Entscheidungsmatrix; Ersatz erst nach nachgewiesenem Mehrwert und reproduzierbarer Rücknahme. |

## 3. Vollständigkeit der Fächer und Themen

Die folgenden 13 Zeilen sind die vom Nutzer verlangten **Produkteinstiege**, keine Behauptung über 13 amtliche Pflichtfächer. Die offiziellen Quellen und Einschränkungen sind in LW §3 dokumentiert. Dieser Abgleich führt keine neue rechtliche oder lehrplanbezogene Vollständigkeitsbehauptung ein.

| Produkteinstieg | Explizit erfasster Pflichtumfang des Auftrags | Fundstelle / tatsächlich vorhandener Ausbau | Noch zu produzierender Abschluss |
|---|---|---|---|
| Mathematik | Zahlenverständnis, Zahlzerlegung, Plus/Minus, Zehnerübergang, Einmaleins, Division, Sachaufgaben, Textaufgaben, Rechenstrategien, Größen, Geld, Zeit, Geometrie, Brüche, Dezimalzahlen, Diagramme, Muster/Strategien | MP §5.1; LW §5.2 und §4.3; WM: Zehnerübergang, Gruppen, Division, Brüche, Uhr. | Jedes Thema über COV-L01 passend zu Klasse/Voraussetzungen zuordnen. Weitere Modelle für Stellenwert, Minus, Größen/Geld, Diagramme und Geometrie; für Sach-/Textaufgaben Angaben, Frage, Modell und Probe verbinden. Dezimalstation bleibt ohne zusätzliche Fachfreigabe als freiwillige Vertiefung gekennzeichnet. |
| Deutsch/Sprache | Buchstaben, Laute, Silben, Reime, Wortbildung, Satzbildung, Wortarten, Fälle, Zeitformen, Satzverständnis; Lesesinn und freies Formulieren in den verknüpften Einstiegen | MP §5.1; LW §5.2; vorhandene Guides zu Silben, Wortfamilien, Wortarten und Satzrollen; WM Silben/Satzstreifen. | Einheiten zu Laut/Buchstabe, Reim, Satzveränderung und Zeitformen mit geprüften Beispielen und alternatives Erklären ergänzen. Fälle am vollständigen Satz und seiner Bedeutung erklären. |
| Lesen | Wörter, Sätze, Sinn erfassen, Reihenfolge, Informationen finden, kleine Lesestrategien | LW §4.3: je Klasse eine konkrete Lesestation; MP §5.1/LW §5.2. | Originaltexte mit gestufter Länge; jede Antwort durch Textbeleg begründbar. Markieren, ordnen und Nacherzählen anbieten; keine Textverständnisbehauptung aus bloßem Tippen auf „fertig“. |
| Rechtschreibung | Groß-/Kleinschreibung, Rechtschreibmuster; Wortende, Vokallänge/Doppelmitlaut, Wortbausteine, Satzzeichen als ausgearbeitete Strategien | LW §4.3 und §5.2; MP §4 verbindet diese Kompetenz mit Deutsch. | Pro Strategie zwei unterschiedliche Transferwörter/-sätze und mindestens ein Gegenbeispiel. Großschreibung und Satzzeichen nur dort normalisieren, wo sie nicht Lernziel sind. |
| Schreiben | Schreiben, Abschreiben, Satzbildung, freies Formulieren, Planen, Überarbeiten, Satzverständnis | LW §4.3 und §5.2; bestehender Schreibtrainer/Journalweg; WM Wortabstände. | Offene Schreibanlässe mit Plan, Entwurf und einem Überarbeitungskriterium. Keine automatische exakte Richtig/falsch-Note für freie Erzählqualität. Handschrift- und Journalbestand erhalten. |
| Sachunterricht | Tiere, Pflanzen, Wetter, Jahreszeiten, Körper, Familie/Gemeinschaft, Berufe, Verkehr, Österreich, Geografie, Geschichte, Umwelt, Wasser, Strom, Kontinente/Ozeane, Natur/Alltag | LW §5.2 nennt die gesamte Liste; §4.3: Pflanzen, Wetter, Wasser, Batteriestromkreis; WM Wasser. | Perspektiven- und Quellenmatrix, reale Beobachtungs-/Experimentaufträge und erreichbare Auswertung. Karten, Tiere, Jahreszeiten und technische Prozesse fachlich korrekt darstellen; reine Bilddekoration genügt nicht. |
| Englisch / lebende Fremdsprache | Wortschatz, Alltagsbegriffe, einfache Sätze, Hören/Sprechen/Wiederholen, Kategorien, Bild-Wort-Verknüpfung | MP §5.1; LW §3, §4.3 und §5.2; vorhandene englische Lab-Welt. | Geprüfte lokale Bild-/Wort-/Audiopaare, Wiederholen und Rollenspiel. Sprache und Aussprachevariante im Manifest führen; Spracherkennung nicht vortäuschen. Die neue Modellwelle liefert hierfür kein zusätzliches Modell. |
| Logik | Muster, Reihen, Zuordnungen, Schlussfolgern, Kombinationsaufgaben, Denkstrategien | MP §5.1; LW §4.3 und §5.2; vorhandene Muster-Lab-Welt. | Mindestens ein vollständiger Rätseltyp pro Gebiet mit nachvollziehbarer Lösung oder ausdrücklich offenem Ziel; Hinweis erklärt eine Strategie, nicht nur das Endergebnis. |
| Musik | Rhythmus, Puls, Hören, Klang, Stimme, Melodie, eigenes Gestalten | MP §5.1; LW §5.2 und bestehende Aktivitätszugänge; Rhythmusspiel KG §8.2. | Aktivitätspaket mit Klatschen/Hören/Erfinden, stiller bzw. visueller Alternative und freiwilliger Reflexion. Kein künstliches Multiple-Choice-Fach und keine unbewiesene Tonhöhenbewertung. |
| Kunst und Gestaltung | Farbe, Form, Linie, Material, Wahrnehmung, Bildidee und eigenes Werk | MP §5.1; LW §5.2 und bestehende Projekte. | Je Einheit Material, Tätigkeit, Beispiel als Anregung und Werkgespräch. Mehrere gültige Ergebnisse zulassen; Portfolio über vorhandenen Journalweg. |
| Technik und Design | Entwerfen, Material, Bauen, Verbindungen, Stabilität, Testen und Verbessern | MP §5.1; LW §5.2; Bauwelt KG §8.2. | Reale kleine Konstruktionsaufträge mit Funktionsziel, Beobachtung und zweitem Versuch. Geeignete Materialien/Begleitung im Auftrag; kein Quiz als Ersatz für Konstruktion. |
| Bewegung und Sport | Koordination, Balance, Rhythmus, Kooperation und Bewegungsfolge | MP §5.1; LW §5.2. | Kurze freiwillige Tätigkeiten mit Platzangabe, zugänglicher Alternative und ruhiger Rückkehr. Fortschritt durch passende Reflexion, nicht durch Klickzahl oder erfundene Kameramessung. |
| Verkehrs- und Mobilitätsbildung | Wahrnehmen, Schulweg, Signale, Sichtbarkeit, Rollen, Orientierung, sichere/nachhaltige Mobilität | MP §5.1; LW §5.2; Sachunterricht nennt Verkehr zusätzlich. | Beobachtungs-/Planungsauftrag plus begleitetes Erproben; sichere Praxis nicht durch App-Antwort zertifizieren. Gemeinsame Kompetenzkennung verhindert Doppelzählung mit Sachunterricht. |

**Fazit des Abgleichs:** Kein ausdrücklich verlangter Fachbereich fehlt im Konzept. Ein vollständiges neues Inhalts- und Hilfeset für jedes Thema und jede Klasse ist nicht nachgewiesen. Die 238 vorhandenen Übungsziele, 60 Projekte und 40 neuen Stationen sind verschiedene Angebotsarten und dürfen nicht als 338 voneinander unabhängige vollständig neue Themen ausgegeben werden. Ebenso sind acht Modellstationen keine acht zusätzlichen neuen Lab-Welten.

## 4. Lernhilfen, UX und Baby Lumo: präzisierter Produktionsvertrag

### 4.1 Zehn Hilfetypen und fünf Hilfestufen

MP §5.3 nennt zehn Hilfetypen; LW §5.4 fünf Unterstützungsstufen. Das sind zwei unterschiedliche Dimensionen. Für den weiteren Ausbau gilt deshalb folgender expliziter Inhaltsvertrag:

- `helpType`: erklären, vormachen, zeigen, visualisieren, vereinfachen, zerlegen, Beispiel, interaktiv üben, Fehler aufgreifen oder alternativer Weg.
- `supportDepth`: Aufmerksamkeit lenken, kurz erläutern, Modell zeigen, anderes gelöstes Beispiel oder Schritte gemeinsam ausführen.
- Dazu stabile Themen-/Kompetenz-ID, Klasse/Voraussetzungen, Lernziel, Sprache, fachlicher Prüfstand, konkrete Route, Modell-/Medienreferenzen und zugängliche Alternative.

Dies ist eine **neue Produktionspräzisierung**, keine Behauptung bereits vorhandener Felder oder einer fertigen Inhaltsdatenbank. Vorhandene Speicher-IDs bleiben erhalten. Eine redaktionelle Einheit darf mehrere Einstiege besitzen, aber keine mehrfach gezählte Leistung erzeugen. Einblendung einer Lösung und ein späterer selbstständiger Transfer bleiben unterscheidbar. Die jetzigen Guide-Selbstversuche schreiben bewusst keinen zusätzlichen Fortschrittsstatus.

### 4.2 Lernwege und Navigation

Der Referenzweg muss Start, Fach, Thema, Lernziel, Voraussetzungen, Erklärung, eigenes Anwenden, Rückblick und Rückkehr vollständig verbinden. Auf dem Telefon bleibt eine Hauptaktion sichtbar; breite Geräte dürfen Hilfe daneben stellen. Zurück erhält Suchfilter und Auswahl. Ein Profilwechsel lädt einen neuen Kontext; eine reine Klassenansicht verändert die Einschreibung nicht. Fortschrittsanzeigen nennen ihren tatsächlichen Beleg, beispielsweise „mit Hilfe geübt“, statt selbstständige Beherrschung aus einem Besuch abzuleiten.

Die Werkstatt besitzt bereits konkrete Navigationsnachweise. Eine vollständige Modernisierung sämtlicher Start-, Fach- und Themenbildschirme ist damit noch nicht belegt. COV-U01 verlangt hierfür einen eigenen sichtbaren Referenzfluss und danach kontrollierte Übertragung.

### 4.3 Mikrotutorials

MP §6 nennt ungefähr 20–60 Sekunden, LW §7 ungefähr 30–75 Sekunden. **Einheitliche Produktionsentscheidung:** ein Lernziel pro kurzer Sequenz; 30–75 Sekunden dienen als Orientierung für ein vollständiges Mikrotutorial, kürzere einzelne Erklärteile sind möglich. Die Zeit ist kein starres Abnahmekriterium. Verständlichkeit, Pause, Schritte, Wiederholen, Text/Untertitel und anschließende Handlung entscheiden.

Erstes Paket: Zehnerübergang, Stellenwert, gleiche Gruppen, Verteilen, Silben/Wortfamilien und Uhr. Die bereits implementierten Modelle liefern dafür teilweise fachliche Zustände; ein bedienbares Modell ist jedoch noch kein vertontes Mikrotutorial. Jeder Auftrag liefert lokale Szenen/Textfassung, optional tatsächlich produzierte Audiodateien, Herkunft/Lizenz/Dateigröße, Versionsbindung und eine neue Transferaufgabe. Im Flugmodus muss das installierte Paket vollständig funktionieren.

### 4.4 Baby Lumo

Der Ausbau verwendet das vorhandene 2D-/Hybridmodell mit violettem Hoodie und gelbem Stern. Er benötigt keine vorgetäuschte 3D-Skelettfunktion. COV-B01 verbindet auf ausdrückliche Hilfeaktion die aktuelle Guide-/Schritt-/Modell-ID mit der vorhandenen Tutorsteuerung. Das Modell erhält den Fokus, die Figur verdeckt keine Antwortfläche. Zuhören, Denken, Sprechen und Pause haben jeweils einen tatsächlichen Steuerzustand. Mundbewegung folgt nur der zugeordneten verfügbaren Audiohüllkurve; ohne sie wird keine präzise Lippensynchronität ausgewiesen. Stop, Hintergrund, unsichtbare Ansicht, Profil- und Aufgabenwechsel beenden veraltete Aktivität. Die direkte Anbindung der neuen Guides ist in LW §6 ausdrücklich offen.

## 5. Alle 19 Wunsch-Karts und eindeutige Priorisierung

Beide Ausgangsdokumente enthalten 19 Themen, aber unterschiedliche Arbeitsnamen und teilweise andere Prioritäten. Folgende Zuordnung verhindert, dass identische Wünsche als doppelte neue Fahrzeuge produziert werden. Die KG-Namen dienen hier als führende **Arbeitsnamen**. Bestehende gespeicherte Design-IDs werden dadurch nicht geändert.

**Reihenfolge:** Stufe A sind die drei vorhandenen PBR-/Materialreferenzen Comet, Glider und Phantom. Stufe B ist das kleine Wunsch-Referenzpaket aus Sport, Dino, Feuerwehr und Magie; Sport verwendet den verbesserten Comet. Erst nach dessen Abnahme folgen die übrigen Themen. Die in KG ebenfalls früh priorisierten Monster-, Raketen- und Baustellenthemen bleiben hoch priorisiert, starten aber nicht gleichzeitig eine unkontrollierte Großserie.

| Nr. | Vollständiges Nutzerthema | MP-Arbeitsname → führender KG-Arbeitsname | Konkreter Auftrag / Bestand bewahren | Priorität nach Abgleich |
|---:|---|---|---|---|
| 1 | Super-Sport-Kart | Sternenblitz → Comet S | Comet-Nase, Lichtsignatur, Heckflügel und Cockpit schärfen; bestehende ID, Mechanik und Freischaltung erhalten. | Hoch: A/B, Qualitätsreferenz |
| 2 | Monster-Kart | Brummkoloss → Koloss XL | Koloss mit großen Reifen, lesbarer Federung und robustem Stoßfänger ausarbeiten; Radfreiraum und Kollisionsmaß prüfen. | Hoch: nach B |
| 3 | Raketen-Kart | Kometenrakete → Sternenstart | Neue kompakte Düsenhülle auf geeigneter bestehender Plattform; Finnen/Hitzeschild, freie Heckkamera und kontrollierter Boost. | Hoch: nach B |
| 4 | Feuerwehr-Kart | Sternenretter → Flammenhelfer | Eigenes Feuerwehrauto-Motiv mit Schlauch, Leiter und Werkzeugfach; ruhige abschaltbare Signallichter; Fahrer sichtbar. | Hoch: B |
| 5 | Polizei-Kart | Blaulichtflitzer → Sternenwache | Fantasiemarke, blau-weiße Form, Funkantenne und Lichtleiste; keine aggressive Blinkfolge oder überdecktes Cockpit. | Mittel: nach Hoch-Paket |
| 6 | Baustellen-/Bagger-Kart | Buddelboss → Werkmeister | Vorhandenen Werkmeister überarbeiten; Schaufel/Gelenke räumlich glaubwürdig, im Rennen definiert fixiert. | Hoch: nach B |
| 7 | Dino-Kart | Dino-Donner → Dino Sprint | Eigenständige Schnauze, weiche Rückenzacken und kurze Heckform; Thema aus Silhouette, nicht nur Aufkleber. | Hoch: B |
| 8 | Einhorn-/Magie-Kart | Mondmagie → Sternenmagie | Mit Stella/Kristallfalter abgrenzen; kurzes Horn, Perlmutt, klar begrenzte Sternlichter und sichtbare mechanische Basis. | Hoch: B |
| 9 | Weltraum-Kart | Orbit-Buggy → Mondsprint | Vorhandenes Rover-/Kapselmotiv ausarbeiten; Räder, Werkzeuge, Antenne; klar von Rakete unterscheiden. | Mittel |
| 10 | Piraten-Kart | Schatzsegler → Hafenfreibeuter | Hafenflitzer als Basis prüfen; Bug, Holz/Metall, Tauwerk und kleines eingeklapptes Segel; Sicht auf Strecke erhalten. | Mittel |
| 11 | Tier-Karts | Pfotenflitzer → Pfotenflitzer | Gecko Velo/Moosläufer zuerst differenzieren; je Hülle ein klar erkennbares Tier, andere Formen statt bloßer Farbumschläge. | Mittel |
| 12 | Ritter-/Burg-Kart | Burgwächter → Sternenritter | Schildnase, kleine Zinnen, freundliche Wappen und robuste Beschläge; keine langen Spitzen in Sicht-/Kollisionsräumen. | Mittel |
| 13 | Süßigkeiten-Kart | Zuckerwirbel → Zuckerschweif | Bonbon-/Waffelmotiv mit zwei Hauptfarben und echten Materialunterschieden; Details bei Renndistanz ruhig halten. | Mittel, nach B |
| 14 | Neon-/Blitz-Kart | Neonfunke → Zuri Volt / Blitz | Vorhandene Designs erhalten und unterscheiden; dünne Emissionslinien, dunkle Flächen, Kontur ohne Überstrahlung. | Hoch: nach B |
| 15 | Hover-Kart | Wolkenschweber → Wolkenstrom | Zunächst Design- und Mechanikentscheidung; Schubpods, Bodenabstand und Schatten. Echte Schwebephysik nur als getrennt geprüftes Gameplay-Paket. | Später |
| 16 | Offroad-Kart | Waldpfad → Terra / Dünenspur | Vorhandene Designs mit Profilreifen, Bügeln, Unterboden und Federweg verbessern; Wald-/Sandvariante unterscheidbar. | Hoch: nach B |
| 17 | Eis-/Schnee-Kart | Schneestern → Schneewacht | Vorhandene Schneewacht mit warmen Leuchten, geschütztem Aufbau und Schneeakzenten; Sichtbarkeit auf heller Strecke prüfen. | Mittel |
| 18 | Kutschen-/Prinzessinnen-Kart | Sternenkutsche → Sternenkutsche | Niedriges offenes Cockpit, klare Kutschenlinie, Radornamente und kleine Krone; Angebot für alle Kinder, Fahrerfreiraum bewahren. | Mittel, nach B |
| 19 | Roboter-/Mecha-Kart | Robo-Pilot → Mecha Mino | Modulare Schulterflächen, kleine Werkzeugarme und freundliche Front; zuerst visuelle Mechanik, Bewegungen erst nach Kollisions-/Sichtprüfung. | Später |

Kein Eintrag ist hier als neu fertig gebautes Fahrzeug oder als nachgewiesener Kinderfavorit ausgewiesen. Vor endgültiger Serienfreigabe werden Formpräferenz, Verständlichkeit und Wiedererkennen mit geeigneten freiwilligen Kindertests geprüft. Das Ergebnis darf auch bedeuten, ein Thema zu überarbeiten oder zurückzustellen. Für Gameplaywerte bleibt die vorhandene faire Fahrzeug-/Freischaltlogik maßgeblich.

## 6. Alle zwölf Produktionsschritte mit prüfbarer Abgabe

KG §5.3 enthält die gesamte verlangte Pipeline; MP §10 bestätigt sie. Die folgende Präzisierung macht jede Stufe separat übergabefähig. Bereits vorhandene GLBs/LODs sind Bestand, kein Nachweis einer neu fertig produzierten Serie.

| Schritt | Verpflichtende Abgabe je neuem oder wesentlich erneuertem Kart | Freigabekriterium | Nachweisstand dieses Abgleichs |
|---:|---|---|---|
| 1. Konzept / Zielbild | Vorder-, Seiten-, Rück-/Dreiviertelansicht, Farbschema, Materialidee, Maße und kleine Rennsilhouette | Thema und Fahrzeug unterscheidbar; mechanische Plattform und bestehende/neue Identität entschieden | **P:** 19 Textkonzepte; vollständige neue Artboards nicht nachgewiesen |
| 2. Blockout | Editierbarer Rohkörper mit importierter Mechanik, Rad-/Sitz-/Kamerafreiräumen und Maßbericht | Volle Lenkung, Fahrer und Tuningpunkte passen; keine unkontrollierte Formstreckung | **B/P:** Fit-/Mechanikvertrag vorhanden; neue freigegebene Blockouts offen |
| 3. High-Poly | `.blend`-Master mit benannten Collections, kontrollierten Kanten/Fugen, Cockpit und Themenbauteilen | Details dienen Form oder Funktion; reproduzierbare Quelle, keine bloße Ansichtsgrafik | **P:** neue bearbeitete Masterdateien offen |
| 4. Game-Ready Low-Poly | Laufzeitmesh, Normal-/Tangentenprüfung, Dreiecks-/Surfacebericht, getrennt prüfbare Funktionsteile | Keine losen Innenflächen, Shadingfehler oder unvertretbaren verdeckten Kosten | **B/P:** echte Basismeshes untersucht; neue Meshabnahme offen |
| 5. UVs | UV-Layout, Texeldichte-/Nahtbericht, Mipmap-Abstände und zugeordnete Decals/Masken | Wichtige Flächen scharf; keine sichtbaren Nähte, fremden Inseln oder verlaufenden Lackmasken | **P:** Serienweite UV-Abnahme offen |
| 6. PBR-Texturen | Base Color, Normal, AO/Roughness/Metallic, Lack-ID und nötige Emission; Quellen, Farbraum, Kanalbelegung und Hashes | Lack, Kunststoff, Gummi, Metall, Glas und Leuchten getrennt plausibel; kein doppelt eingebranntes Licht | **B/P:** Mängel dreier Albedo-Hüllen belegt; vollständige neue PBR-Sets offen |
| 7. LOD0 / LOD1 / LOD2 | Drei zusammengehörige Geometriestufen, Materialkosten und Bildvergleich an tatsächlichen Umschaltgrenzen | Silhouette, Fahrerposition und Lichtantwort bleiben konsistent; vorhandene Loader-Namen/Verträge erhalten | **B/P:** LOD-Pfade und Hysterese vorhanden; neuer kompletter Serienvergleich offen |
| 8. Godot-Material-Setup | Import in verifizierter Engineversion, zugewiesene Texturkanäle, dokumentierte Profil-/Rendererpfade und Rückfallmaterial | Quellen unverändert, Masken korrekt, kein Lack auf Reifen/Lampen; eigentliche Laufzeit sichtbar geprüft | **I-Kandidat/P:** begrenzter Adapter technisch geprüft; Kandidat ist keine fertige PBR-Serie |
| 9. Fahreranker / Kollision | Anker-/Pivotliste, einfache Kollisionsform, maximale Lenk-/Feder-/Fahrerprüfung | Kein abgeschnittener Fahrer, keine Hand-/Lenkraddurchdringung; Tuning und Effekte passen; Physik nicht beiläufig geändert | **B/P:** vorhandene Mechanik bewahrt; vollständige neue Fahrzeug-/Fahrermatrix offen |
| 10. Vorschau-Render | Neutrale Mehransichten, Wireframe, Normaldiagnose, gleiche Kamera/Lichtführung und Assethash | Vergleich ist reproduzierbar und als Offline-/Godot-Bild korrekt bezeichnet | **B/P:** Original-Comet-CPU-Ansicht vorhanden; komplette neue Vorschauabgabe offen |
| 11. Garage-Render | Tatsächlich auswählbares Modell mit Fahrer, Tuning, Serien-/Eigenfarbe auf schmaler und breiter Ansicht | Fahrzeugfokus, keine Panel-/Fahrerkappung, passende Gesten und korrekte gespeicherte Auswahl | **P/N:** vollständiges Produktionspaket nicht durch die vier Hauptberichte nachgewiesen |
| 12. Ingame-Validierung | Referenzrennen mit Start, Drift, Boost, Kollision, Sprung, LOD, Pause/Resume, Ziel und Ergebnis; Profilmessungen | Sichtbare Verbesserung bei erhaltener Steuerung, Speicher-/Belohnungslogik und dokumentierten Gerätekosten | **P/N:** neue Gesamtflotte und physische Gerätefreigabe offen |

Die Abgabe enthält außerdem Lizenz/Herkunft, Exportversion, verwendete Werkzeuge, alle Laufzeitabhängigkeiten und Prüfsummen. Ein Original bleibt bis zur akzeptierten Ersatzabgabe verfügbar. PBR- oder LOD-Bezeichnungen allein erfüllen die jeweilige Stufe nicht.

## 7. Vollständigkeit der Spiele und Erweiterungsaufträge

MP §13 deckt alle 13 ausdrücklich genannten Spiele/Portale ab. KG §8.2 ergänzt fünf eigenständige Bereiche. Jeder folgende Eintrag ist ein **Produktionsauftrag auf belegtem Bestand**, keine Behauptung einer bereits veröffentlichten neuen Erweiterung.

| Bereich | Fundstelle | Konkret abzugebendes Erweiterungspaket | Pflichtabnahme |
|---|---|---|---|
| Lumo World | MP §13; KG §8.2 | Lesbare Regionen-/Aufgabenkarte, Hauptorte als konsistente Art-Kits, eine vollständige kurze Geschichte pro bearbeiteter Region | Jede vorhandene Missions-ID mit Voraussetzung, Start, Erfolg, Abbruch und Wiederaufnahme; Ort-/Kart-/Fußwechsel und Rückkehr erhalten. Die berichteten 4/5/3/12 Missionen sind Bestandszahlen, keine bereits abgenommenen Spielstunden. |
| Cards | MP §13; KG §8.2 | Einheitlicher Tisch, gut lesbare Karten, kurze Regelbeispiele; anschließend zwei thematische Kartensätze | Je eine vollständige Partie Sternenstich, Punktlandung, Sternenleiter und Quartett; gültige Züge, Unterbrechung, kindgebundener Save und einmalige Ergebnisbuchung. |
| Quizshow | MP §13; KG §8.2 | Ruhigere Bühne, lange Fragen/Antworten lesbar, passende Fragepools, Erklärung nach freigegebener Antwort | Host bleibt Eigentümer von Frage/Joker/Fortschritt; alte Revision/Ack, fehlender Host, Abbruch und Ergebnis ohne Doppelbuchung. |
| Memory | MP §13; KG §8.2 | Drei konsistente Motivkollektionen, klare Rückseite und Paar-Rückmeldung; kooperativer Modus als gesonderte Host-Erweiterung | Alle angebotenen Brettgrößen einschließlich 24 Karten bedienbar; verdeckte Motive nicht im Darstellungszustand; Pause, Paarlogik und Speicherung. |
| Puzzle | MP §13; KG §8.2 | Fünf vorhandene Motive zuerst auf Teile-/Kantenlesbarkeit prüfen; neue gestufte Motive und optionale Rand-/Formhilfe | Greifen, Platzieren, Drehen soweit angeboten, identische Fortsetzung nach Neustart; Hilfen klar ein-/ausschaltbar. |
| Jump & Run / Wolkeninseln | MP §13; KG §8.2 | Zwei eigenständige Kursfamilien nach Politur der bestehenden Hauptwege; klare Landeflächen und freiwillige Bonuswege | Jede angebotene Strecke lädt; Stick und Sprung gleichzeitig, Checkpoint/Tod/Ziel, faire Hauptroute und Rückkehr. Alte Nutzerfehler nur nach neuer Reproduktion als aktuelle Bugs führen. |
| Rhythm | MP §13; KG §8.2 | Acht kurze zusätzliche Stücke nach Kalibrierungs-/Zeichenreferenz; Takt-/Hörwerkstatt und erhaltenes Freispiel | Ton-/Eingabezeit, Halten/Wischen, Pause/Resume und angebotene Ausgabegeräte; Latenzfehler nicht als musikalisches Unvermögen bewerten. |
| Schach | MP §13; KG §8.2 | Unverwechselbare Figuren, kleine Lernstellungen und begründete Zug-/Fehlerhilfe; gestufte Gegner | Legale Züge, Schach/Matt/Patt, Rochade, En passant und Umwandlung; angebotene Remisregeln klar, Speichern, Denkabbruch und Belohnung erhalten. |
| Sternenjagd | MP §13; KG §8.2 | Drei neue Sternenmuster und optionaler Entdeckermodus ohne Zeitvergleich | Direkter Portalstart, drei vorhandene Wellen, erreichbare Safe Area, Pause stoppt Zeit/Bewegung, Ergebnis/Neustart; keine neue Lernwährungsbuchung. |
| Sternenpost | MP §13; KG §8.2 | Liefergeschichten, eindeutiges Paket/Ziel, markante Landschaftspunkte und kurze Bewohnerreaktion | Annehmen, Steuern, Zustellen genau einmal, Speichern, Wiederaufnahme und ruhige Rückkehr. |
| 4 Gewinnt | MP §13; KG §8.2 | Deutliches Brett/Chips, optionale Droh-/Blockierhilfe und kurze Drei-Züge-Aufgaben im vorhandenen Host | Gültige Einwürfe, Sieg/Remis, lokaler Zweispieler soweit angeboten, Doppeltippen/alter Ack/Gegnerzug ohne zweite Aktion; kein konkurrierender nativer Bot. |
| Logikspiele | MP §13; KG §8.2; LW §5.2 | Muster-, Reihen-, Zuordnungs-, Schlussfolgerungs- und Kombinationspakete mit Strategiehinweisen | Tatsächliche Flutter-Route zuerst benennen; Lösbarkeit, Schwierigkeits-/Klassenbezug und Rückkehr. Fehlende Godot-Top-Level-Route ist kein Beweis für fehlendes Spiel. |
| Lumo Kart | MP §8–12; KG §2–7 | PBR-Referenzen, kohärente Garage und eine vollständige sicht-/messbare Referenzrunde; danach Flotte/Strecken | Alle sechs angebotenen Modi und 18 berichteten Streckeneinträge in der Inventarmatrix; betroffene Kombinationen tatsächlich fahren, Technik-/Artänderung nicht mit Gameplayänderung vermischen. |
| Lumo Lauf | KG §8.2 | Abschnittsweise Artpolitur, klare Laufrichtung und eigene Hindernisfamilien | Kursfortsetzung, sichere Kameraränder, Frage nur am vorgesehenen Lernstopp; nicht mit Wolkeninseln als dasselbe Spiel zählen. |
| Bauwelt | KG §8.2 | Offene Bauaufträge mit mehreren Lösungen, klare Werkzeuge und Materialfamilie | Freies Gestalten, Touch-Auswahl, Undo und große gespeicherte Bauten erhalten; keine Multiple-Choice-Pflicht. |
| Dorf & Wirtschaft | KG §8.2 | Sichtbare Lieferketten, verständliche Bewohnerbedürfnisse und kleine Projektziele | Ressourcen-/Wachstumsursachen nachvollziehbar, Speichern/Rückkehr korrekt, kein neuer unkontrollierter Timerdruck. |
| Schatzsuche | KG §8.2 | Landmarken, lesbare Karte und eine geschlossene logische Hinweiskette | Jeder Schritt erreichbar; bereits gefundene Objekte, Abbruch und Wiederaufnahme konsistent. |
| Kart-Parcours | KG §8.2 | Eine vollständig polierte Musterroute mit Hauptweg und optionalem Geheimnis | Wechsel Kart/Fuß, Kartstandort, Brücke/Schalter, Abkürzung und Rückkehr erhalten. |

**Namens-/Routenlücke ausdrücklich schließen:** „Spielwelt“, „Spielen“ und „Lumo Go“ können Produktbezeichnungen, Einstiege oder unterschiedliche Ziele sein. Aus ähnlichen Namen wird hier keine Gleichheit abgeleitet. COV-A01 muss für jede sichtbare Bezeichnung den tatsächlichen Widget-/Godot-Routenaufruf, die zurückführende Hostroute und den Speichereigentümer erfassen. Die 13 Flutter-Portale, elf nativen Weltportale und weiteren Godot-Routen sind unterschiedliche Inventare; ihre Zahlen dürfen nicht gegenseitig als fehlende oder doppelte Spiele interpretiert werden.

## 8. Ergänzte, ausführbare Aufgabenpakete

Alle folgenden Ausgaben sind **beauftragte Liefergegenstände**, keine Behauptung bereits vorhandener neuer Dateien. Diese Pakete schließen die Nachweis- und Detailplanungslücken der vier Hauptunterlagen.

| ID / Priorität | Verantwortliche Disziplin und Input | Verbindlicher Output | Abschlusskriterium / Abhängigkeit |
|---|---|---|---|
| **COV-A01 – kritisch** | Integration + QA; reale Flutter-/Godot-Kataloge und exakte gemeinsame Quellpaarung | Eine Inventarmatrix pro sichtbarem Einstieg: Name, stabile ID, tatsächliches Ziel, Host/Save-Eigentümer, Klasse/Profil, Voraussetzungen, Start/Erfolg/Abbruch/Resume/Rückkehr, zugehöriger Beleg und Status | Alle 13 verlangten Portalnamen, zusätzliche Bereiche und Lumo-Go-Aliasfrage eindeutig zugeordnet; keine toten Ziele; offene Reproduktion ausdrücklich markiert. Grundlage für alle Touren. |
| **COV-L01 – hoch** | Fachredaktion + Inhaltsentwicklung; 238 Übungsziele, 40 Guides, 20 Modul-IDs, 60 Projekte und die in LW §3 genannten amtlichen Quellen | Kompetenz-/Inhaltsmatrix mit Quellstelle, geeigneter Klasse/Voraussetzung, Fachprüfung, Pflicht-/Erweiterungsstatus, Hilfetypen, vorhandenen Routen und konkret fehlendem Angebot | Keine Zielzeile ohne Status; jeder als freigegeben bezeichnete Inhalt fachlich gelesen; gemeinsame Deutsch-Kompetenzen ohne Doppelzählung. Erst danach eine belastbare Vollständigkeitsbehauptung. |
| **COV-L02 – hoch** | Flutter + Fachredaktion; WM-Modelle und bestehende Manipulative | Nächstes abgeschlossenes Paket für Stellenwert, Minus, Geld/Größen, Diagramme, Geometrie und Textaufgaben; pro Thema echte Handlung, drei kurze Erklärungsschritte, alternative Erklärung, Fehlerbeispiel und zwei verschiedene Transferfälle | Modellzustand statt Textheuristik; tatsächliche Taps/Werte, große Schrift/48 dp, keine falsche Beherrschung; richtige Klasse/Route. COV-L01 entscheidet konkrete Klassenbindung. |
| **COV-L03 – hoch** | Sprache/Sachunterricht/praktische Redaktion; bisherige 40 Guides und 60 Aktivitäten | Je ein vollständiges Referenzpaket für Textbelege, freies Schreiben, englische Bild-Wort-/Hörhandlung, naturkundliche Beobachtung sowie die fünf praktischen Fächer | Texte und Fachbilder korrekt; Quellen/Lizenzen bekannt; reale Aktivität mit Material, Durchführung, Varianten und Reflexion; vorhandener Schreibtrainer/Journal bleibt. Kein MC-Ersatz für praktische Handlung. |
| **COV-L04 – mittel** | Flutter/Audio/Redaktion; sechs in §4.3 priorisierte Themen | Sechs lokale steuerbare Mikrotutorials mit Text/Untertiteln, expliziten Modellzuständen, Pause/Wiederholen, optional geprüfter Audiospur, Dateimanifest und Folgeaufgabe | Flugmodus, stumm, reduzierte Bewegung, Speicherbudget und Profil-/Aufgabenwechsel tatsächlich geprüft. Ein neuer Cloudanbieter ist keine Voraussetzung. |
| **COV-U01 – hoch** | UX + Flutter; MP §3–4 und bisherige Werkstattkomponenten | Vollständiger Start-/Fach-/Themen-Referenzfluss; danach dokumentierte Übertragung auf alle digitalen Einstiege, konsistente Rückwege, Hilfe und Fortschritt | Telefon/Fold/Tablet, große Schrift, echte Fortsetzung, keine Überdeckung oder Klassenmutation; eindeutige Hauptaktion. Fachlicher Fortschritt folgt tatsächlicher Evidenz. |
| **COV-B01 – hoch** | Tutor/Audio + Flutter; selektiv integriertes 2D-Rig, vorhandener Sprachbus und aktuelle Guide-IDs | Direkte freiwillige Tutorhilfe an den acht Modellstationen als Pilot, danach übrige Guides; klarer Zustand, passende kurze Erklärung und Pop-in ohne blockierte Inhalte | Fremdes Audio bewegt den Mund nicht; Stop/Hintergrund/Profil-/Aufgabenwechsel wirken; kein automatisches Mikrofon, keine automatische Antwortabgabe; enger Lifecycle-/Layout-/Audio-Nachweis. |
| **COV-K01 – kritisch vor Serienersatz** | Tech Art + QA; 24 Designs, 14 Nahhüllen, drei Plattformfamilien, zehn Fahrer | Vergleichstafel pro Design mit Front/Seite/Heck, Rennsilhouette, Cockpit/Radhaus und drei Distanzen; Fahrer-Sitz-/Hand-/Freiraummatrix; Commit/Engine/Profil/Kamera/Assethash | Jeder gemeldete Mangel sichtbar belegt oder als nicht reproduziert geschlossen; Rangfolge nach echten Defekten. Sichtbare GPU-Bilder als solche kennzeichnen; keine CPU-Einzelhülle als komplette Garage. |
| **COV-K02 – hoch** | Blender/Texture/Tech Art; Comet, Glider, Phantom und ihre Originalmechanik | Drei vollständige PBR-Piloten einschließlich aller zwölf Stufen aus §6; danach Wunschpaket B aus §5 | Lack/Plastik/Gummi/Metall/Glas/Licht getrennt; zusammengehörige LODs; Quellen/Maps/Anker/Exporte reproduzierbar; Garage und Rennen besser als Referenz, Gerätebudget eingehalten. |
| **COV-K03 – hoch** | UX + Godot; aktive Spatial-Garage und deren Showroom/Parts/Track-Module | Eine kohärente Bühne mit Kamera-Presets, sicherer Drehung/Zoom, Fahrzeug/Fahrer/Tuning, Modus/Strecke, realen Ladephasen, Ergebnis/Freischaltung | Kein Gestenkonflikt, keine verlorene Auswahl; Fokus/Rückkehr/Fortsetzen klar, echte Trophäen; reduziert/inaktiv pausiert. Android-dp über Host-Dichte nachweisen. |
| **COV-K04 – hoch** | Tech Art + Gameplay; vorhandene Track-/FX-Systeme | Referenzrunde mit abgestimmtem Asphalt-, Erd-/Sand- und Wasser-/Schneepfad; Driftspuren, Boost, Kollision, Items, Start/Ziel, Fahrerreaktionen und ruhige Kamera | Sichtbarkeit und maximal gleichzeitige FX dokumentiert; Materialien/FX nach Profil skalierbar; Framezeit/Spitzenspeicher/thermischer Verlauf gemessen; keine unbeauftragte Physikänderung. |
| **COV-G01 – hoch** | Je Spiel zuständiger Entwickler + Content/QA; §7 | Pro Spiel ein abgeschlossener vertikaler Erweiterungsfall mit Inhalt, Hilfe, Präsentation, Ergebnis, Save und Rückkehr; zuerst vorhandene Kernschleife abnehmen | Jede Teilabgabe besitzt reale Durchspielbelege und geeignete Regel-/Hosttests. Belohnung nur durch zuständigen Dienst und genau einmal. Reihenfolge nach COV-A01-Befunden. |
| **COV-Q01 – kritisch vor Auslieferung** | Integration + QA; freigegebene Flutter-/Godot-Pakete und exakte Buildanfragen | Unveränderliche neue APK, Quell-/Engine-/Artefaktprovenienz, neue Versionskennung, Testsignatur/Hash, Installations-/Update- und Android-Tourbericht, bestätigter direkter Download | Die aktuell vorgesehenen QA-/Signatur-/Android-Tourgates bleiben verbindlich. Nachweise gehören zu denselben APK-Bytes. Hauptzweige geschützt; Rücknahme jedes Pakets möglich. Live-CI-Status wird zentral dokumentiert. |

## 9. Entscheidungsmatrix: bewahren, verbessern, ersetzen, neu erstellen

| Entscheidung | Konkreter Umfang | Bedingung |
|---|---|---|
| **Bewahren und modular erschließen** | Schreibtrainer, Journal, bestehende Lab-Phasen, Profile/Leases, freie Übungswege, 60 praktische Projekte, tatsächliche Spielregeln/Hostzuständigkeiten, mechanische Kartplattformen, Fahreranker und vorhandene Showroom-Struktur | Die neue Oberfläche verwendet diese Domänenwege; keine zweite konkurrierende Instanz, kein stiller Reset und keine pauschale Neuschreibung. |
| **Gezielt verbessern** | Auffindbarkeit und Erklärungen; Start/Fach/Thema; Baby-Tutorpräsenz; Fahrzeugmaterialien, Texeldichte, Cockpit-/Lichtdetails, Fahrerpassform, Kamera/Beleuchtung, Menüführung und Streckenfeedback | Nachvollziehbarer Vorher-/Nachher-Vergleich im tatsächlichen Zielkontext. Ein theoretisch teurerer Shader ist kein Qualitätsbeleg. |
| **Ersetzen nach Abnahme** | Tatsächlich als unzureichend bewertete Hüllen/Maps, zusammengehörige Fern-LODs und ausdrücklich provisorische Hauptorte | Neue Quelle, Bild-/Spiel-/Gerätenachweis, Datenerhalt und Rückfall liegen vor. Der Befund an drei Hüllen berechtigt nicht zum ungeprüften Austausch aller 24 Karts. |
| **Neu produzieren** | Fehlende Hilfepakete/Alternative Wege, geprüfte lokale Mikrotutorials, freie Lese-/Schreib-/Projektinhalte, eindeutig neue Wunschthemen, weitere abgenommene Spielinhalte | Erst vollständiger Referenzfall, danach Serie. Neues 3D-Baby nur nach eigenem Modell-/Rig-/Audio-/Performancepaket und sichtbarem Mehrwert. |
| **Nicht pauschal ersetzen** | Vorhandene gute Aurora-/PBR-Materialien, originale Figurenidentität, Speicher-IDs, Fairnesswerte und Lernbewertung | Generischer Materialadapter, Umbenennung oder neue UI darf diese Qualität nicht zurücksetzen. |

## 10. Definition of Done für Paket und Gesamtprodukt

### 10.1 Ein einzelnes Lern-, Spiel- oder Assetpaket

Ein Paket ist erst abgenommen, wenn alle zutreffenden Punkte erfüllt sind:

1. **Realer Einstieg:** Funktion unter ihrer tatsächlichen App-/Spielroute erreichbar; Rückkehr, Abbruch und Wiederaufnahme nachvollziehbar.
2. **Inhaltlicher Abschluss:** Das Kind kann die angekündigte Handlung vollständig ausführen. Lernmodelle sind fachlich korrekt, Spiele besitzen einen echten Abschluss, praktische Projekte eine reale Tätigkeit und Reflexion.
3. **Wahrheitsgemäßer Fortschritt:** Hilfen und Selbstversuche erzeugen keine unbegründete Beherrschung; Ergebnisse/Belohnungen werden profilrichtig und höchstens einmal gespeichert.
4. **Bedienung:** Mindestens 48-dp-Aktionen, klare Beschriftung/Fokus, keine Farbabhängigkeit allein, große Schrift, schmale und breite Layouts, Safe Area und sinnvolle reduzierte Bewegung.
5. **Technik und Daten:** Passende Erfolgs-/Fehler-/Lifecycleprüfungen; bestehende Profile, Saves, Schreibtrainer, Journal und Hostverträge bleiben erhalten. Quellen, Abhängigkeiten, Export- und Wiederherstellungsschritte sind konkret dokumentiert.
6. **Visueller Nachweis:** Unveränderte Aufnahmen aus dem tatsächlichen Renderer/Widgetbaum mit Quellstand und Kontext; ein Konzeptbild, isolierter CPU-Render oder Testname ersetzt keine Laufzeitabnahme.
7. **Gerätebudget:** Für grafisch relevante Änderungen reale Framezeit-, Speicher- und Lastmessung im vorgesehenen Profil. Ein Proxygerät wird als Proxy bezeichnet; keine ungemessene Fold7-/60-FPS-Zusage.
8. **Lieferbarkeit:** Isolierter nachvollziehbarer Commit/PR, prüfbare Dateien, bekannte offene Grenzen und konkrete Rücknahme. Ein Checkpoint ist eine Sicherung, keine Qualitätsfreigabe.

### 10.2 Gemeinsame APK und Gesamtrefresh

Zusätzlich müssen Flutter-/Godot-Quellen, gepinnte Engine, Version, eingebettete Artefakte, Signatur und APK-SHA zusammenpassen. Die installierte Datei durchläuft die relevante Android-Tour einschließlich Lernen, Werkstatt, Tutor, Spielstart, Pause, Ergebnis und Rückkehr. Installieren/Aktualisieren darf vorhandene Kinderprofile und Spielstände nicht verlieren. Der direkte unveränderliche Download wird erst nach tatsächlicher Existenz- und Dateiprüfung veröffentlicht.

Für das physische Qualitätsziel gelten die in KG §10 beschriebenen kalten und warmen Läufe auf Fold7 offen/geschlossen, schwächerem Android-Gerät und Tablet. Das dort genannte 15-Minuten-/P95-Ziel ist eine Produktionsvorgabe, kein in diesem Abgleich gemessener Wert. Die Profilwahl muss nachvollziehbar bleiben; ein abgesenkter Modus wird nicht als erfülltes 60-Hz-Ziel umetikettiert.

**Der Gesamtrefresh ist erst abgeschlossen, wenn die offenen COV-Pakete und die zugehörigen Abnahmen tatsächlich erledigt sind.** Die vorliegenden Konzepte, 40 lokalen Guides und geprüften acht Modellstationen sind echte Lieferungen innerhalb dieses größeren Auftrags. Sie werden weder zu einer bereits vollständigen Lehrwerksreihe noch zu einer fertig erneuerten Konsolenflotte hochgerechnet.
