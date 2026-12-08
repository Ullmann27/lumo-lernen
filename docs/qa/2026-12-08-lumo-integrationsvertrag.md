# LUMO: Quellpaar für den gemeinsamen Systemtest

**Kein APK-Bau. Kein Lauf gestartet. Keine Produktivkonfiguration geändert.**

## Stichtag und Grundlage

- Flutter-Arbeitsstand: `e938d46d305ff108b73c9bf5f7bdb44f292ef306`,
  Git-Root-Tree `85f839094487a54b5dc0b2f98e14e51e288c2759`.
- Godot-Arbeitsstand: `472036d4d4a74c3f9d0f5a4f8a6ac3a164668eca`,
  Git-Root-Tree `6095cd4989e428071b3aec220b2d243ab9063b8f`.
- Vollständige direkte GitLab-Vergleiche mit der Produktquelle der APK 2134
  lieferten ohne Timeout 46 geänderte Flutter- und 47 Godot-Pfade. Die
  Root-Tree-IDs wurden aus den GitLab-Wurzeleinträgen gemäß Git-Objektformat
  berechnet; die identische Rechnung trifft die zwei bereits gesicherten
  Tree-IDs des 2134-Quellvertrags. Hashes alleine prüfen keine Dateiinhalte
  der integrierten Android-Version.

## Warum noch nicht exportieren

Der bestehende GitLab-Quellvertrag bindet Flutter an `aed0bc456052` und
Godot an `b004b1e10034` und erwartet weiterhin `0.15.23+2134`.
Die Pipeline ist außerdem auf den alten Integrationszweig beschränkt.
Der lesende Vorabtest liefert aus diesen echten GitLab-Dateien sechs
Abweichungen: beide Commits, beide Trees, ungesteigerte Buildnummer
und fehlende Freigabe des neuen Integrationszweigs.

Der Vorabtest startet nichts und ersetzt weder den bestehenden
GitLab-Quellvertrag noch die APK-Abnahme. 12 isolierte Prüffälle sind
grün, darunter alte Pins, falscher Signierer, unveränderte Buildnummer,
Herabstufung auf eine alte Konfiguration und ein auskommentierter Zweig.
`lumo-master-20261208-inputs.json` dokumentiert das geprüfte Paar; es ist
kein Release-Pin für spätere Änderungen an diesen Arbeitszweigen.

## Drei Runden: Status

| Runde | Belegt | Noch offen |
| --- | --- | --- |
| 1: Fehlererkennung | Quellvergleich, Asset- und Lern-Stichproben; Fehler in Sprache, Kart und Weltraum isoliert | Alle erreichbaren Bereiche und konkrete Fehlervarianten des kombinierten Stands |
| 2: Regression und Belastung | Teilbelege für Lernlogik, 30 wiederholte Kart-Rückkehrzyklen im Engine-Test und 6-Achsen-Freiflug | Kombinierter Flutter–Godot-Rundgang, Android-Grafik, hörbare deutsche Originalaufnahmen, Lastmessung, tatsächliche Eltern-/Anrufkette |
| 3: unabhängige Abschlussprüfung | Noch nicht freigegeben | Frischer Android-Lauf, Geräte-/Bildprüfung und vollständige Auslieferkontrolle |

Für die nächste gemeinsame Prüfung ein neues **festes** Paar festlegen,
nicht bewegliche Arbeitszweig-Köpfe. Einen neuen Integrationsvertrag nur
aus dem finalen Produkt-Commit sowie dessen Git-Tree und exakt passendem
Godot-Commit ableiten. Vor dem kostenpflichtigen Export mit gewählter
höherer Android-Buildnummer denselben Vertragscheck plus bestehende
Workflow-Prüfungen laufen lassen. Signatur, Paket, Elternsperren,
Bestandsschutz und unveränderte öffentliche Veröffentlichungssperre bleiben
Pflicht. Erst nach erfolgter Abnahme wird der APK-Export freigegeben.
