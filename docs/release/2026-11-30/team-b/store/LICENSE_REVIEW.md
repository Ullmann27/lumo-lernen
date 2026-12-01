# Bibliotheken, Medien und Nutzungsrechte

## Umfang und Ergebnis

Prüfstand 30. November 2026: Host `6ca8a0182dd932994e0e6cdadb49e6eb3df894e3`, Tree `3f469371400bec094eb2baeb0a876b33aab0ff48`; natives Projekt `9616e292c468cea6022351d0eae527248b30d3bf`, Tree `52cad126b397c48ee0cba916d00aaa2f2acaf3e0`.

Die beiden vollständigen Quellbäume wurden über die GitHub-API mit `truncated=false` erfasst. Das Medienregister enthält **677 Hostdateien und 3.424 native Dateien unter assets/** einschließlich Sidecars, Lizenzen und Metadaten. Zusätzlich enthält `outside_assets_media_inventory.json` **1.609 Mediendateien außerhalb assets/**: 909 im Host und 700 im nativen Projekt, darunter Artquellen, Dokumentationsbilder und Testaufnahmen. Diese Zahlen sind keine Anzahl einzeln lizenzierter, im Paket verwendeter oder für Werbung freigegebener Werke.

Für jede Datei stehen Revision, Pfad, Git-Blob-ID, Quellgröße und gegebenenfalls benachbarte Nachweiskandidaten im Register. Eine benachbarte `CREDITS`-Datei erteilt nicht automatisch Rechte für jede Datei. Die tatsächliche Paketaufnahme ist durch das finale APK/AAB/PCK zu bestimmen. Das Register vermeidet ein pauschales Rechte-Häkchen.

## Dart und Flutter: genaue Versionen statt Paketnamen

`dependency_inventory.json` enthält alle **103 Einträge** aus dem ursprünglichen `pubspec.lock`, einschließlich Entwicklungs- und nicht für Android vorgesehener Pakete. Für **alle 99 Hosted-Pakete** wurde die Lizenzdatei aus dem Verzeichnis der exakt gelockten Version gelesen. Die im Pub-Cache gespeicherten Archiv-Hashes stimmen **99 von 99** mit den Lock-Hashes überein. Das ist ein Versions-/Archivbeleg, keine Prüfung jeder Codezeile.

| Lizenztext im Paket | Anzahl | Erforderliche Behandlung |
|---|---:|---|
| BSD-3-Clause | 79 | Urheber-, Bedingungs- und Haftungshinweise erhalten; keine unberechtigte Werbezuschreibung. |
| MIT | 14 | Vollständigen Copyright- und Erlaubnistext erhalten. |
| Apache-2.0 | 3 | Lizenz, einschlägige NOTICE-Angaben und gegebenenfalls Änderungsvermerke erhalten. |
| Apache-2.0 und BSD-3-Clause für enthaltene Bestandteile | 3 | Beide Texte erhalten; betrifft image_picker, image_picker_android und image_picker_ios. |

Die vollständigen Texte sind nach SHA-256 dedupliziert in `dependency_license_texts.json` erhalten und pro Paket verknüpft. Kommerzielle Verwendung ist in diesen Lizenztexten grundsätzlich gestattet, wenn deren Bedingungen eingehalten werden. Das überträgt sich nicht automatisch auf separat eingebundene native SDKs, Modelle oder Referenzbilder.

Die vier SDK-Lockeinträge mit Version `0.0.0` sind keine eigenständigen Pub-Releases. Der tatsächlich benutzte Prüfruntime-Stand ist Flutter 3.44.9, Framework `6b182d2c7585eba26d4edce0f97630effd256c33`, Dart 3.12.2. Flutter, flutter_test und flutter_web_plugins sind der SDK-BSD-Lizenz zugeordnet. Die umfangreiche `sky_engine/LICENSE` ist unverändert in `flutter_engine_LICENSE.txt` erhalten und gehasht; ihre einzelnen Engine-Komponenten sind damit nicht separat kommerziell freigegeben. Der endgültige Team-A-SDK-Stand ist erneut abzugleichen.

Die MIT-Lizenz der Flutter-ML-Kit-Wrapper ersetzt keine Nutzungsbedingungen der nativen Google-SDKs. Aus den exakten Wrappern gelesen: Text Recognition 16.0.1 und Vision Common 17.3.0 als Gradle-Anforderungen. Endgültige transitive Gradle-Artefakte, AAR/PCK-Bibliotheken und Engine-Notices müssen aus dem Produktionsbuild stammen.

## Wesentliche Medien- und Modellgruppen

| Gruppe | Vorhandener konkreter Nachweis | Einordnung und notwendige Hinweise |
|---|---|---|
| Nunito-Schriften | Host `assets/fonts/OFL.txt`, natives `assets/fonts/Nunito-LICENSE.txt`; identischer konfigurierter SHA-256 | SIL Open Font License mitliefern; keine künstliche Umdeutung zu eigener Schrift. Hostschriftdateien sind im Inventar einzeln erfasst. |
| Hostmusik und acht Effekte | `assets/audio/music/CREDITS.txt`, `assets/audio/sfx/CREDITS.txt` beschreiben prozedurale Erzeugung | Herkunftsnotiz vorhanden. Projekt-/Erzeugungsnachweis und Inputrechte bleiben von der bloßen Bezeichnung „eigene Erzeugung“ zu unterscheiden. |
| Lumo-Figur, animiert und mit Mimik | Zwei genaue ATTRIBUTION-Dateien mit autorisierter Eingangsreferenz, Erzeugungsweg und Bearbeitungsvermerken | Repository führt CC BY 4.0. Hinweise erhalten und sichtbar zugänglich machen; ursprüngliche Referenzberechtigung und zutreffender Generierungstarif zusätzlich sichern. LI02–LI04. |
| Lumo-Next-/Lernfiguren | Eigene ATTRIBUTION-/Produktions-/Provenienzmanifeste | Ableitungen müssen ursprüngliche Hinweise mitführen. Nicht allein aus geändertem Dateinamen neue Rechte ableiten. |
| Kart-Produktionsmodelle, Meshy | `assets/kart/production/meshy/manifest.json`, `assets/CREDITS.md` sowie Artmanifeste mit Auftrags-IDs/Hashes | Herkunft/Identität teilweise sehr gut belegt. Pro Auftrag fehlen teilweise damaliger Tarif, geltende Bedingungen und bestätigte Inputrechte. Wesentliche offene Rechtefrage vor Veröffentlichung. |
| Kartmotoren | `assets/audio/kart/motors/CREDITS.md` mit Quellseiten, Urhebern, Segmenten und Verarbeitung; 24 Profile aus einem kleineren Quellbestand | CC0-Angaben im Manifest. Keine Behauptung, alle Motoren seien eigene Originalaufnahmen. Quellenverweise und Bearbeitungen erhalten; nicht jede Seite in dieser Sitzung neu verifiziert. |
| Fünf Kartmusikstücke | MintoDog: Sunny City, Cool Highway Remake, Joyful Jungle, Hot Roadway Remake, Pure Raceway; genauer Refresh-Manifest | Repository führt CC0 mit Quell-/Ausgabe-Hashes. Die letzten zwei Originalseiten erneut erfolgreich gelesen (AU01/AU02); die ersten drei Direktabrufe waren blockiert. Vorbeleg und neue Bestätigung getrennt. |
| Lern-/Brettspielgrafiken aus Originalvorlagen | `ORIGINAL-ASSET-PROVENANCE.json` mit exakten Ausschnitten/Hashes; `ART_PROVENANCE.md`; `BASELINE-SOURCE-MANIFEST.json` | Nutzerautorisierte Quelle bzw. Erzeugungsweg belegt, soweit dort einzeln genannt. Keine frei erfundene CC0-Lizenz. Für übrige Dateien bleiben Zuordnung und Nutzungsbefugnis offen. |
| Offline-Sprachmodell Supertonic 3, int8 | `config/lumo-offline-voice.json`, vollständige `LICENSE-MODEL.txt`, `LICENSE-CODE.txt`, Anbieter LI01 | Modell: BigScience Open RAIL-M mit Nutzungsbeschränkungen; Beispielcode MIT. Kein uneingeschränktes „Open Source ohne Bedingungen“. Weitergabebedingungen und Modelllizenz beibehalten; konkrete Umsetzung/Endnutzerhinweise prüfen. |
| ONNX Runtime 1.23.1 / Godot 4.6.3 | Versionskonfiguration sowie native THIRD_PARTY_NOTICES | Exakte im Build verwendete Bibliotheks- und Unterkomponentenlizenzen durch Team A belegen. Ein Versionsfeld allein ersetzt deren Notice-Bundle nicht. |

### Zeitliche Lizenzgrenze bei Meshy

Die live angezeigte Terms-Seite war auf **4. Dezember 2026** datiert und liegt damit nach diesem Audit. Sie wird nicht als am 30. November geltender Vertrag behandelt. Die aktuellen Hilfeartikel zur kommerziellen Nutzung und zum Free-Plan beschreiben CC BY 4.0 beziehungsweise Rechte aus bezahlten Generierungen; ein weiterer Marktplatzartikel war dazu widersprüchlich. Ein heutiger Tarif beweist den Tarif eines älteren Auftrags nicht. Je wesentlichem Modell fehlen deshalb gegebenenfalls: Auftrags-/Exportbeleg, Kontoinhaber, Tarif zum Erzeugungszeitpunkt, damalige Vertragsfassung, Eingangsreferenzrecht und Umsetzung der Attribution. Quellen und Abrufgrenzen: LI02–LI04, `SOURCES.md`.

OpenAI-Ausgabezuordnung und eigene Erzeugungsnotizen lösen nicht automatisch Rechte an fremden Inputs, Marken oder erkennbaren Vorlagen. LI05 ist keine pauschale Lizenz für jede im Repository abgelegte Bilddatei.

## Vorhandene Notice-Prüfung weiterverwenden

`config/lumo-notices.json` benennt fünf feste Notice-Dateien mit Größe, SHA-256 und Git-Blob-ID: beide Nunito-Texte, die zwei Lumo-Attributionen und native THIRD_PARTY_NOTICES. Die bestehende Paketprüfung verifiziert deren bytespezifische Aufnahme. Das ist ein wertvoller Produktionsnachweis, aber keine Vollständigkeitserklärung für sämtliche Spiele, PCK-Ressourcen, Flutterpakete und Modellbedingungen.

Team A soll die final verwendeten Ressourcen gegen das Inventar auflösen, zusätzliche relevante Hinweise aufnehmen und das vollständige Notice-Bundle im tatsächlichen Store-Paket prüfen. Keine Dateien oder Lizenzangaben wurden durch B3 aus dem Produkt entfernt.

## Abnahmekriterien für offene Rechte

Ein Asset wird erst als geklärt markiert, wenn konkretes Werk und tatsächlich verwendete Bytes zu einer belastbaren Nutzungsbefugnis passen, kommerzielle Appverteilung und Bearbeitung erfasst sind und notwendige Hinweise am richtigen Ort vorhanden sind. Falls die Befugnis nicht nachweisbar ist, entscheidet Team A über einen autorisierten Ersatz oder den Ausschluss aus dem Kandidaten. Der Dokumentationsordner allein bewirkt keine Freigabe.
