# Prüfbericht und aktueller Integrationsstand

Stand: 29. November 2026. Das Paket enthält einen umfassenden Quellaudit, die vollständigen Konzepte und Produktionsaufträge sowie mehrere tatsächlich implementierte Verbesserungen. **Die Gesamtvision ist noch keine vollständig abgenommene Serienproduktion.** Besonders vollständige Fahrzeug-PBRs, alle Lernhilfen/Videos und physische Geräteperformance bleiben ausdrücklich beauftragte nächste Produktionsschritte.

## 1. Konkretes Ergebnis

Die Lernwerkstatt besitzt jetzt einen gemeinsamen suchbaren Zugang zu vorhandenen Lern-/Übungs-/Praxiswegen. 40 vollständig verfasste lokale Erklärstationen liefern 120 konkrete Schritte. Acht Stationen wurden zusätzlich mit sechs echten interaktiven Modelltypen ausgestattet. Das originale Baby Lumo wurde selektiv integriert, seine Mundbewegung an den tatsächlich eigenen Sprachauftrag gebunden und der Gesprächsmodus gegen unvollständige oder fremde Audioabschlüsse abgesichert. Der Kinderheader ist kürzer und die ausführlichen Elternhinweise bleiben erreichbar.

Kart erhält einen konservativen Materialadapter und eine sichtbar korrigierte Schrift-/Balkenskalierung. Der neue Sternenretter ist als bearbeitbarer Blender-Pilot, drei reale GLBs und unabhängige Godot-Studioszene vorhanden. Ein unabhängiger Review fand und korrigierte zwei konkrete Defekte: nicht koplanare Lenkradspeichen und eine fehlende Skalierungsweitergabe an Fahrzeugkarten. Die 24 bestehenden Renndesigns bleiben erhalten; der Pilot wird nicht als fertig eingebautes 25. Kart ausgegeben.

Die Abdeckungsmatrix ordnet **alle 16 geforderten Ergebnisarten**, sämtliche verlangten Themen und Spiele, 19 Fahrzeugideen und zwölf Produktionsstufen konkreten Dateien und Abnahmekriterien zu. Das ist eine Vollständigkeit der Bearbeitung und Produktionsplanung, keine Behauptung, alle vorgeschlagenen Inhalte seien bereits in der APK implementiert.

## 2. Exakte Quellen

| Ebene | Identität / Bedeutung |
|---|---|
| Unveränderte Flutter-Basis | 15dd5623ff1ed1152a87f2575af5b612df6fe53f, 0.15.18+2101 |
| Unveränderte Godot-Basis | 76e9da9c572ddfdb050a7e5f7da3479cf8086515 |
| Neuer gemeinsamer Kandidat | 0.15.21+2104 |
| Flutter-Kandidatquelle | d8411342fe5b3d6127ad7aa606ee94cd04e42210 |
| Godot-Pin des Kandidaten | a67345d72a5c055d56fa4447c964a02deddc564e |
| Engine | 4.6.3.stable.official.7d41c59c4 |
| Entwicklungszweige | refresh/lumo-nextgen-20261129 in beiden Repositories |
| Review | Flutter Draft-PR #558; Godot Draft-PR #233 |
| Integration | Kein Merge in main. Geprüfte Git-Trees sichern die Gleichheit von lokalen und Remote-Dateien. |

Spätere reine Dokumentations-/Quellasset-Commits können einen anderen PR-Kopf besitzen. Sie werden in DELIVERY_MANIFEST.json getrennt von der tatsächlich gebauten APK-Quelle aufgeführt. Die APK-Provenienz ist für die installierten Produktbytes maßgeblich.

[Flutter-PR](https://github.com/Ullmann27/lumo-lernen/pull/558) · [Godot-PR](https://github.com/Ullmann27/lumo-godot/pull/233)

## 3. Echte Prüfungen und ihre Grenzen

| Bereich | Tatsächlicher Nachweis | Was daraus nicht folgt |
|---|---|---|
| Werkstattmodelle | 41 Tests: 21 Modelle, 2 neue Captures, 6 Katalog, 8 Navigation, 4 Lab-Progress. Lab-/Test-Analyzer ohne Befund. | Keine vollständige redaktionelle Lehrplanabnahme. |
| Breitere erste Werkstattwelle | 33 Werkstatt-/Lab-/Capture- plus 35 Generator-/Cross-Grade-Prüfungen. | Überlappende Prüfungen nicht zu einer künstlichen Gesamtsumme addieren. |
| Audio | 96 relevante Tests aus zwölf Dateien; darunter elf gezielte Ownership-/Completion-Fälle und fünf separate Gesprächsszenarien in einem Widgettest. | Simulierte native Kanäle belegen keine physische Mikrofon-/Lautsprecherqualität. |
| Baby-Header | 20 finale Layout-/Capture-/Lifecycle-Tests. 280 × 700 mit Textskalierung 1,6, 360 × 800 und 967 × 805; Elternzugang mindestens 48 × 48 logische Pixel. | Überlappung mit Audio; keine weiteren 20 unabhängigen Sprachtests. |
| Buildverträge | 7 Tests für exakte Engineversion; 14 Tests für Version/Kandidatenherkunft. | Kein Ersatz für tatsächliche APK-/Androidprüfung. |
| Material | 90 Checks mit drei echten GLBs und neun tatsächlichen Godot-Rendererbildern. | Farbheuristik ist keine Material-ID-Maske; nicht alle 24 Designs visuell abgenommen. |
| Vollständiger Flottenaudit | Lauf 46283384984: 24 Designs, 120 Fahrzeugbilder, drei Leerbilder, 60 verifizierte Quellenblobs. Alle fünf Übersichten und ausgewählte Originale visuell geprüft. | Belegt auch einen noch zu behebenden Karosseriewechsel in den 14 Meshy-Fernmodellen; erfolgreiche Aufnahme ist keine künstlerische Freigabe. |
| Vollständiges Materialinventar | Alle 14 Original-GLBs, 55.479.512 Bytes, 264.988 Quelldreiecke, Hashes und dekodierte 2048er-BaseColor-PNGs geprüft. | 111 referenzierte Nullnormalen in zehn Quellen bleiben offener Ausgangsbefund; keine sichtbare Auswirkung oder Importkorrektur behauptet. |
| Produktions-Meshy | Erneuter Workflow 46279416733 auf a67345d7 erfolgreich: 120 Projektchecks, 518 Produktionsfahrzeug-Assertions, 14 Nahhüllen, erhaltene Mechanik/LODs/Tuning und 333 zusätzliche Fahrerchecks. | Unterschiedliche Prüfpunkte nicht als unabhängige Spieltests summieren. |
| Korrigierter Pilot | 202 Checks; drei reale importierte LODs; drei Rendererbilder auf c8c1ed2. Unabhängige GLB-/Geometrieprüfung bestätigt die neuen Speichenpositionen. | Noch keine Fahrer-/Chassis-/Kollisions-/Rennfreigabe. |
| Finale Garage | Zwölf Vorher-/Nachher-Bilder aus vollständiger Garage/Werkstatt bei drei Größen auf c8c1ed2; Workflow erfolgreich. | Kein pixelgleicher Kamerawinkel wegen Autodrehung, kein physischer Android-FPS-Nachweis. |
| Statischer neuer Quellumfang | Elf neue .gd/.tscn/.py-Dateien, Typisierung, keine leeren pass-/TODO-Abkürzungen, echte Git-Ressourcenpfade und drei Manifest-/Dateihashes geprüft. | Ein Text-/AST-Prüfer ersetzt die gesondert ausgeführten Engine- und Flutterläufe nicht. |

Audioanalyse: keine Fehler/Warnungen, vier vorhandene Stilhinweise. Finale UI-Analyse: keine Fehler/Warnungen, drei vorhandene Stilhinweise. Der frühere vollständige Flutter-Analyzer meldete keine Fehler, fünf Warnungen und 306 Hinweise; deshalb keine pauschale Behauptung eines hinweisfreien Gesamtprojekts.

Alle Flutterbilder wurden aus dem tatsächlichen Widgetbaum gerendert und visuell geöffnet. Godotbilder stammen von der tatsächlich laufenden Engine unter Mesa llvmpipe/OpenGL Compatibility. Die Bilder sind weder nachträglich verschönert noch als Fotos eines Fold7 bezeichnet.

## 4. Visuelle Entscheidung

Die vollständige Garage bestätigt eine echte vorhandene räumliche Bühne. Ihre Überarbeitung beginnt deshalb bei sichtbarer Hierarchie, Fahrzeuggröße, Materialantwort und Lesbarkeit. Die korrigierte Telefonaufnahme zeigt Werte und Beschriftungen jetzt in normal lesbarer Größe. Bestehende Auswahl, Käufe, Teile, Fahrer und Rückkehrwege bleiben zuständig.

Die drei untersuchten Meshy-Nahhüllen haben jeweils eine 2K-Farbtextur, aber keine expliziten Normal-/AO-/Metallic-Roughness-Texturen. Der neue Adapter ist ein begrenzter sichtbarer Zwischenschritt. Die angeordneten UV-/Masken-/Normal-/AO-/Atlasproduktionen bleiben notwendig.

Beim Sternenretter liegen die finalen Dreieckszahlen bei 22.790 / 10.918 / 3.990. Die fünf Meshobjekte pro LOD enthalten eine Karosserie und vier unabhängig exportierte Räder. 26/26/22 Materialslots sind tatsächliche Messwerte und noch keine mobile Oberflächenoptimierung. Die spätere Radanimation muss die vorhandene Ruheorientierung erhalten; der QA-Bericht beschreibt die Achsen konkret.

## 5. Android-Abnahme

### Kandidat 2102 – erste Implementierungswelle

Quelle 0354776482013480e889b52c9f1b00a641ac9b45, Godot 76e9da9c572ddfdb050a7e5f7da3479cf8086515, Version 0.15.19+2102.

Fokus, native Verträge, vollständige Flutter-Suite und alle Godot-Gruppen bestanden. Die vollständige Flutter-Suite protokolliert **4.237 bestandene und 193 übersprungene Tests**. Der signierte APK-Bau war erfolgreich. **Die tatsächliche Android-Emulatortour ist fehlgeschlagen; die Veröffentlichung wurde folgerichtig übersprungen.** Dieser Zwischenstand wird nicht als öffentlich freigegebene APK ausgeliefert. Die konkrete Fehleranalyse wird im nächsten Abschnitt ergänzt.

Der gebaute Zwischenstand hatte Paket dev.ullmann.lumo.lumo_lernen.coachpreview, 711.933.730 Byte und SHA-256 f2fb617247709a7a7ca385dca108c80dbd4bc3c98fdc81a326b70171d42ced55. Testzertifikat-SHA-256: a6b1ef61bf59db4e0794c742aeb3b5506d130f4d21175c9975140e6acdb80702. Diese Daten stammen aus dem Build-Identitätsprotokoll und gehören ausschließlich zu 2102.

[2102-Gesamtworkflow](https://github.com/Ullmann27/lumo-lernen/actions/runs/46272889121)

### Kandidat 2103 – zweite Welle, Build korrekt blockiert

Quelle `02e1ccfe32777fc8128068d5a9a1422c55858d95`, Version `0.15.20+2103`, Godot `c8c1ed222f73496290fbb4e0a3a24e13689586a4`. Die vollständige Flutter-Suite bestand mit **4.272 erfolgreichen und 193 übersprungenen Tests**. Fokus, native Verträge, World, Controls und Core-Memory bestanden. Der signierte Export und die Racing-Gruppe scheiterten; die Android-Tour wurde übersprungen. Eine fertig gebaute oder freigegebene 2103-APK wird nicht behauptet.

Der Export scheiterte an drei unverändert importbedingten Quellenartefakten: dem UID-Verweis im vorhandenen Lernfiguren-Import sowie den aus den World-GLBs erzeugten Haus-/Markt-PNGs. Der bereits strenge Cleaner akzeptierte ausschließlich den früheren Quellpin 76e9. Das ist ein Integrationsvertrag, der vor dem neuen Export nachvollziehbar erweitert werden muss; die abschließende Prüfung auf schmutzige Quelldateien bleibt aktiv.

Der Racing-Test castete den aktiven Werkslack weiter auf `StandardMaterial3D`, obwohl das geprüfte Finish nun `ShaderMaterial` verwendet. Der korrigierte Test prüft ausdrücklich die Identität der echten importierten Originaltextur, ihren Farbfaktor, deaktiviertes Factory-Repaint und voneinander isolierte Werkstattmaterialien. Die bestehenden Mechanik-, Fahrer-, LOD-, Garagen- und Kaufprüfungen bleiben erhalten; der Test wurde zusätzlich in die Meshy-Runtime-CI aufgenommen. Dieser Lauf 46279416733 ist auf a67345d7 tatsächlich erfolgreich: **518 Produktionsfahrzeug-Assertions**, einschließlich des korrigierten Factory-Materialvertrags.

[2103-Gesamtworkflow](https://github.com/Ullmann27/lumo-lernen/actions/runs/46277055764)

### Android-Probe-Korrekturen aus echten 2102-Belegen

Drei Ursachen wurden aus dem unveränderten Original-Artefakt reproduziert: Der Hub heißt nun „Lumos Lernwerkstatt“, die drei ursprünglichen Kampagnen besitzen direkt antippbare ListTile-Beschriftungen, und der cyanumrandete Sternenpost-Rückkehrknopf wurde von den bisherigen Graustufen-OCR-Varianten übersehen. Die Korrektur verwendet echte XML-Bounds und eine zusätzliche neutrale Weißmaske; exakte Beschriftung, Mindestkonfidenz und Bereichsgrenze bleiben. Kein direkter Startintent oder geratener Koordinatenersatz wird verwendet.

**70 Regressionstests bestanden ohne Skip:** 21 Tourtests einschließlich echter OCR des Original-PNG, 40 NativeStart-Tests, neun unveränderte Freigabetests. Diese lokalen Tests machen die alte fehlgeschlagene Android-Tour nicht nachträglich erfolgreich. Einzelheiten, originale Fixtures, Hashes und negative Fälle stehen im gesonderten Android-Diagnosebericht.

### Kandidat 2104 – erneute vollständige Abnahme

`0.15.21+2104` verbindet dieselben NextGen-Produktverbesserungen mit den nachgewiesenen Prüf-/Exportkorrekturen und Godot `a67345d72a5c055d56fa4447c964a02deddc564e`. Der enge Import-Cleanup besteht 71 Regressionen ohne ResourceWarning; die tatsächlichen Original-GLBs und Importmetadaten sind für beide zusätzlich freigegebenen Pins bytegleich nachgewiesen. Alle bestehenden Build-, nativen, Signatur-, Backup-, Update-, Tour- und Publikationsbedingungen bleiben verbindlich. Die vollständige Kette wurde auf dieser exakten Quelle als Lauf 46280581741 tatsächlich gestartet. Fokus, native Verträge, vollständige Flutter-Suite (4.272 bestanden/193 übersprungen), alle vier Godot-Gruppen und signierter Bau sind erfolgreich. Die tatsächliche Android-Tour läuft; eine endgültige Freigabe oder einen öffentlichen Download bestätigen diese Teilresultate noch nicht.

[2104-Gesamtworkflow](https://github.com/Ullmann27/lumo-lernen/actions/runs/46280581741)

## 6. Originale Rendererartefakte

| Unverändertes heruntergeladenes ZIP | SHA-256 |
|---|---|
| Material, Lauf 46271419913 | ec99ea682d97304227c24a1ab62d089c557ab9ec6a95ae7520135b713a0b3f6d |
| Erste Garage, Lauf 46274023479 | 3f201074f0b7d2ff468e33d00742d4be88bb4624d63015d63f7be3fbd9187cac |
| Korrigierter Pilot, Lauf 46276789351 | 76dec6049943f27cb072cc5b173873659a0c4111e9bdbb16bd60fbe104c155b3 |
| Finale Garage, Lauf 46276789328 | 51897e74d76cb8f2cc82be1fa16abc75e8a700afaed839388555cb80dc971d77 |
| Vollständige Flotte vor LOD-Korrektur, Lauf 46283384984 | d5699abf18d49190e0814e88468e4354f3d385b2f12d7a984f0c24185a48779d |

[Materialbilder](https://github.com/Ullmann27/lumo-godot/actions/runs/46271419913) · [Finale Pilotbilder](https://github.com/Ullmann27/lumo-godot/actions/runs/46276789351) · [Finale Garagenbilder](https://github.com/Ullmann27/lumo-godot/actions/runs/46276789328)

Die tatsächlichen 120 Flottenbilder führten zu einem weiteren direkten Umsetzungsmodul: Die 14 Meshy-Karosserien benötigen passende Fernstufen mit erhaltenem Aussehen. Zwei Ableitungen je Original und deren atomare Laufzeitanbindung werden umgesetzt. Beim Schreiben dieses Zwischenstands ist ihre Nachher-/Android-Abnahme noch offen; 2104 enthält diese spätere Änderung nicht. Vollständige Befunde stehen in `FLEET_LOD_REVIEW.md` und `FLEET_MATERIAL_INVENTORY.md`.

Die lokale X11-Ausführung war anfangs durch eine Socket-Regel blockiert; ein Eskalationsantrag wurde automatisch abgewiesen. Es wurde keine Freigabe umgangen. Die gültigen späteren Bilder stammen aus getrennten autorisierten Repository-Workflows.

## 7. Verbindliche verbleibende Produktion

Die Abdeckungsmatrix enthält präzise Aufträge für vollständige Kompetenzzuordnung und Fachredaktion, zusätzliche Hilfen und Tutorials, direkte Tutor-Anbindung der neuen Stationen, Serien-PBRs/LODs aller Karts, Fahrer-/Chassis-Abnahme des Piloten, gemeinsame Menühierarchie, Rennoberflächen/-effekte und vollständige Spiel-/Missionstouren. Jede Aufgabe nennt zu bewahrende Zuständigkeiten, erwartete Abgabe und ein beobachtbares Abnahmekriterium.

Physisch zu prüfen bleiben Fold7 offen/geschlossen, ein mittleres Android-Gerät und ein Tablet: tatsächliche Framezeitverteilung, längere thermische Belastung, Falten/SafeArea, Hintergrund/Rückkehr, Audio und vollständig installierte Spielstarts. **60 FPS werden ohne diese Messung nicht behauptet.**

## 8. Maschinenlesbare Produktionsaufträge

`lumo-godot/art/nextgen_refresh_20261129/production_orders.json` enthält 19 eindeutige Fahrzeugthemen mit jeweils zwölf Produktionsstufen. 61 vorhandene Referenzdateien sind gegen den exakten Produktbaum verifiziert. Comet wird nicht doppelt beauftragt; für Glider und Phantom bestehen zwei ergänzende Referenzpläne. Alle Abgaben sind ausdrücklich `planned_not_produced` beziehungsweise `planned_not_created`; Leistungsbudgets sind Vorschläge. Das Paket beschreibt konkrete Modell-/Textur-/LOD-/Anker-/Renderlieferungen und ihre Abnahmekriterien. Es behauptet keine 19 neu produzierten Fahrzeuge.

## 9. Auslieferung und Wiederaufnahme

Das PDF enthält die vollständigen Konzepte und Aufträge, die entsprechenden Markdown-Dateien bleiben editierbar. Das ZIP enthält die exakten Repo-Deltas, vollständige Git-Binärpatches, bearbeitbare Blender-Quelle, GLBs, Originalbilder/Logs, Quellenmanifest und SHA-256-Liste. Die Paketierung wendet beide Patches auf jeweils einen getrennten Index der vorgegebenen Basis an und vergleicht den resultierenden vollständigen Git-Tree. Jede kopierte Datei wird zusätzlich gegen ihren Git-Blob-Hash geprüft. In diesem partiellen Checkout werden unveränderte große Basisblobs bei der Tree-Berechnung nicht erneut heruntergeladen; deren unveränderte Objekt-IDs bleiben Teil des vollständigen Tree-Hashs. Der erste Probelauf machte diesen unnötigen Download und den Speicherengpass sichtbar; es wurde dabei kein erfolgreiches Paket ausgegeben.

Der gemeinsame SESSION_HANDOFF nennt erledigte Module, echte Verträge und den nächsten Arbeitsschritt. Neue Imperathen-Sockets oder dortige Komponenten wurden weder erfunden noch in LUMO eingebaut. Das Dateipaket enthält keine Schlüssel, Zugangsdaten oder fremden Arbeitsverzeichnisse.
