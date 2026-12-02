# Android-Endabnahme und Leistungsmessung

**Alle folgenden Paket-/Geräteprüfungen sind noch nicht ausgeführt.** Dies ist
am aktuellen Entwicklungsstand eine ausführbare Abnahmespezifikation. Die
Ziele sind technische Arbeitsziele, keine Messergebnisse, Plattformpflichten
oder Leistungsversprechen. Bestehende strengere Projektgates bleiben erhalten.

## Identität vor jedem Lauf

Den tatsächlichen Hostcommit/Tree, nativen Commit/Tree, PCK- und APK-/AAB-Hash,
Version/Code, Zertifikat, Engine, Flutter-/Dart-/Java-/Gradle-/NDK-Version,
Gerätemodell, Androidbuild, RAM, Auflösung, Bildwiederholrate, Akkuzustand und
Testbedingungen festhalten. Kein Testbeleg von2110 gilt für den neuen Stand.
Profilierte Daten dürfen keine echten Kinderprofile oder privaten Inhalte
enthalten. Neutrale reproduzierbare Testprofile verwenden.

## Leistung: ausdrücklich ungemessene Ziele

| Geräteklasse | Arbeitsziel | Prüfkriterium und Umfang |
| --- | --- | --- |
| Galaxy Z Fold7 als High-End-Referenz |60 FPS in Lernansichten und gameplay; Frame-Time-P95≤16,7 ms, P99≤33,3 ms | Getrennt im zu-/aufgeklappten Zustand, feste protokollierte Auflösung und Bildwiederholrate; Start-/Ladephasen gesondert |
| Leistungsfähiges Tablet |60 FPS unter gleichen Frame-Time-Zielen | Landscape/Portrait und größere sichtbare Spielbereiche getrennt; keine Hochrechnung vom Telefon |
| Tatsächliches schwächeres Androidgerät | Stabiler30-FPS-Spielmodus; Frame-Time-P95≤33,3 ms, P99≤66,7 ms | Gerätespezifikation und Qualitätseinstellungen nennen; lokale Lernnavigation weiterhin möglichst60 FPS |
| Kaltstart bis bedienbarer Lernansicht |≤5 s High-End,≤8 s schwächeres Gerät |Mindestens zehn getrennte Starts, Median/P95 berichten; erster Ressourcenimport getrennt |
| Wiederholte native Ein-/Ausstiege | Kein Absturz, keine falsche Sitzung, kein fortschreitender Speicheranstieg |Mindestens 20 vollständige Start-/Rückkehrzyklen nach Warmlauf; Prozess-/Speicherwerte vor/nach Cleanup vergleichen |
| Dauerbetrieb |30 min ununterbrochener repräsentativer Lern-/Spielbetrieb |Wärme, Frame-Time-Verteilung, Speicher, Akkuverbrauch und Unterbrechungen berichten; Ziel kein dauerhafter FPS-Einbruch über 10 % gegenüber stabilisiertem Anfang |

Die angegebenen Quantile werden aus tatsächlichen Frame-Times berechnet und
nicht aus einem einzelnen FPS-Zählerbild abgelesen. Für jedes Szenario
Messdauer, Anzahl Frames, Stotterer, Ladephasen und etwaige Samplingverluste
berichten. Speicherspitzen, PSS/RSS und Trend separat messen; mangels Basisdaten
wird kein angeblich bestandener pauschaler Megabytewert eingesetzt. Akkuwerte
mit Laufzeit, Ausgangsladung, Displayhelligkeit und Netzbetrieb versehen.
Erst danach gezielte Profilingbefunde reparieren und die betroffenen Abläufe
mit identischen Bedingungen vergleichen.

## Vollständige Eintrittsmenge aus tatsächlichen Quellen

Die bisherige Quellenprüfung am nativen9616-Stand findet18 Eintritts-IDs,
574 gelesene Produktionsskripte und vorhandene direkte Szenenreferenzen.
Diese18 IDs sind keine Behauptung über18 eigenständige Spiele: Hub und
Lernwelt sind enthalten. Die neue Kandidatenquelle muss den gleichen
vollständigen Abgleich und den PCK-Inhalt erneut nachweisen.

| Native ID | Szenenquelle | Status |
| --- | --- | --- |
| `kart` | `scenes/games/kart_island.tscn` | Quellzuordnung vorhanden; Paket-/Laufzeitprüfung offen |
| `jump` | `scenes/games/jump_islands.tscn` | Quellzuordnung vorhanden; Paket-/Laufzeitprüfung offen |
| `run` | `scenes/games/lumo_run.tscn` | Quellzuordnung vorhanden; Paket-/Laufzeitprüfung offen |
| `skypost` | `scenes/games/sky_post.tscn` | Quellzuordnung vorhanden; Paket-/Laufzeitprüfung offen |
| `puzzle` | `scenes/creative/puzzle_world.tscn` | Quellzuordnung vorhanden; Paket-/Laufzeitprüfung offen |
| `build` | `scenes/creative/build_world.tscn` | Quellzuordnung vorhanden; Paket-/Laufzeitprüfung offen |
| `settlement` | `scenes/creative/build_settlement_world.tscn` | Quellzuordnung vorhanden; Paket-/Laufzeitprüfung offen |
| `rhythm` | `scenes/creative/rhythm_world.tscn` | Quellzuordnung vorhanden; Paket-/Laufzeitprüfung offen |
| `treasure` | `scenes/creative/treasure_world.tscn` | Quellzuordnung vorhanden; Paket-/Laufzeitprüfung offen |
| `world` | `scenes/creative/lumo_world.tscn` | Quellzuordnung vorhanden; Paket-/Laufzeitprüfung offen |
| `learning` | `scenes/learning/learning_world.tscn` | Quellzuordnung vorhanden; Paket-/Laufzeitprüfung offen |
| `cards` | `scenes/games/cards_table.tscn` | Quellzuordnung vorhanden; Paket-/Laufzeitprüfung offen |
| `connect_four` | `scenes/games/connect_four_table.tscn` | Quellzuordnung vorhanden; Paket-/Laufzeitprüfung offen |
| `games` | `scenes/games/game_hub.tscn` | Quellzuordnung vorhanden; Paket-/Laufzeitprüfung offen |
| `memory` | `scenes/games/memory_table.tscn` | Quellzuordnung vorhanden; Paket-/Laufzeitprüfung offen |
| `quiz` | `scenes/games/quiz_studio.tscn` | Quellzuordnung vorhanden; Paket-/Laufzeitprüfung offen |
| `chess` | `scenes/games/chess_table.tscn` | Quellzuordnung vorhanden; Paket-/Laufzeitprüfung offen |
| `stars` | `scenes/games/star_collect.tscn` | Quellzuordnung vorhanden; Paket-/Laufzeitprüfung offen |

Zusätzlich die 13 tatsächlich inventarisierten Flutterportale prüfen; darunter
existieren separate Flutteransichten für Logik, Memory, Vier Gewinnt und
Quizshow. Ein erfolgreicher nativer Start ersetzt deren Bedienungsprüfung
nicht. Die exakten Zuordnungen stehen in
[evidence/hub-world/game-route-source-audit.json](evidence/hub-world/game-route-source-audit.json).

## Verbindlicher Ablauf je realem Spiel

1. Aus der endgültigen installierten App öffnen, echte Szene-/Activity-
   Identität belegen, Touchziele und sichtbare Anleitung prüfen.
2. Einen regulären Spielabschnitt bis zu einem belegten Ergebnis spielen;
   Steuerung, Regeln, Gegner, Kollisionen, Audio und sichtbare Rückmeldung
   prüfen. Erfolg/Fehler/Abbruch getrennt abdecken.
3. Spielstand und Belohnung demselben lokalen Profil zuordnen. Wiederholte
   Zustellung darf keine zweite Belohnung erzeugen. Fremdes oder gewechseltes
   Profil darf keine alte Rückkehr übernehmen.
4. Zur Lernapp zurückkehren, altes natives Leben/Audio beenden, erneut starten
   und gespeicherten Zustand prüfen. Den Ablauf mit Android-Back und sichtbarer
   Beendenfunktion ausführen.
5. Appwechsel, Rotation/Fold, Prozessende/Wiederherstellung, verweigerte
   Berechtigung und Offlinebetrieb auslösen; beobachtetes Verhalten dokumentieren.

World erhält zusätzlich den kompletten Hub→Flutter→World→Schule→Lernmission→
World-Ablauf mit ursprünglicher Profilbindung und tatsächlich bestätigter
Rückkehr. Kart erhält alle vorhandenen Fahrzeuge/Strecken, Garage/Tuning,
Motoraudio, Drift/Boost, KI, Start/Ziel/Wiederholung und Speicherübergänge.
Die bestehende Sitzregression ist nur ein Teil dieses Umfangs.

## Plattform-, Datenschutz- und Auslieferungsgates

| Bereich | Tatsächlich auszuführender Nachweis |
| --- | --- |
| Update/Migration | Vom passenden installierten Familienstand mit kompatibler Signatur aktualisieren; Profile, Lernfortschritt, Journal, Schreibtrainer und Spielstände vorher/nachher vergleichen. Bei anderer Storeidentität sichere Export-/Importmigration getrennt prüfen |
| Offline/Downloads | Start ohne Netz, langsames Netz, Downloadabbruch, Wiederaufnahme und Platzmangel. Vorhandene grundlegende Lernfunktionen bleiben erreichbar; kein falscher Erfolg bei unvollständigen Ressourcen |
| Externe KI-Grenzen | Alte aktivierte Einstellungen, eigene URL/Token und gültigen alten Aufgabenentwurf verwenden; gesperrte KI-Wege bleiben gesperrt, alte Cachebytes erhalten, keine Aufgabe daraus ausgewählt. UI und Netzwerk getrennt beobachten |
| Mikrofon/Scanner | Berechtigungen ablehnen, lokale Sprachmodelle fehlen lassen, Fehler und Abbruch prüfen; Android-Systemdienst und MLKit getrennt im finalen Paket zuordnen |
|16K/Native | Alle eingebetteten ARM64-Bibliotheken und ZIP-Ausrichtung prüfen; zusätzlich tatsächlicher16K-Lauf, keine Gerätefreigabe aus ELF-Ausrichtung allein |
| AAB/Downloadgröße | Tatsächlich signiertes AAB validieren; vorgesehene APKS mit geeigneter Signierung erzeugen; tatsächliche Größenmessung pro Geräteprofil und Base/initialem Download. Storekonsole bleibt eigener Nachweis |
| Samsung | Tatsächliche Paket-/Signatur-/Updateidentität und verfügbare Auslieferung getrennt prüfen; Play-spezifische Assetverfahren nicht stillschweigend übertragen |
| Grafik/Store | Screenshots aus genau dem geprüften Androidpaket aufnehmen, Smartphone/Tablet/Foldable prüfen; kein Flutter-Widgetraster als Androidaufnahme beschriften |
| Auslieferung | Vollständigen direkten Download in unabhängigem Rücklesen erneut hashen, Dateigröße/Zertifikat/Version zuordnen und fünf neueste geprüfte APKs erhalten |

Eine nicht ausgeführte Zeile bleibt offen. Ein neues Produktdelta erneuert alle
betroffenen Prüfungen; frühere Teilbelege ersetzen sie nicht.
