# PR #248 — unabhängige Prüfung der sitzenden Root-Position

Tatsächlich ausgeführt am 30. November 2026, 20:23–20:28 UTC. Dies ist eine neue, begrenzte Laufzeitprüfung der unveränderten Originalregression. Historische Prüfergebnisse wurden nicht als aktuelle Ergebnisse übernommen.

## Ergebnis

Die Korrektur ist für den geprüften Sitzpositionsfehler bestätigt. Der Originaladapter reproduziert sechs Fehler; der PR-Adapter besteht alle 63 unveränderten Prüfungen. Ein zusätzlicher Vergleich gegen exakt dieselben importierten Modellbytes wie im fehlgeschlagenen Basistest besteht ebenfalls.

| Lauf | Tatsächlicher Prozessstatus | Originalprüfungen | Fehler | Maximale Root-Verschiebung |
|---|---:|---:|---:|---:|
| `red-base` — Originaladapter aus `9616e292` | 1 | 63 | 6 | 42,4058437347412 mm |
| `green-pr248` — Adapter aus `0281237f`, eigener frischer Import | 0 | 63 | 0 | 0 mm |
| `same-red-import-pr248-adapter` — PR-Adapter gegen dieselben Importbytes wie RED | 0 | 63 | 0 | 0 mm |

Der ursprüngliche, außerhalb des Karts verwendete Jubelclip behält seine Root-Anhebung von 26,9038081169128 mm bei 0,6 Sekunden. Die gemessene obere Gestik bleibt in sämtlichen Fällen ohne reduzierte Bewegung bei 0,039649710059166 rad. Die maximale Abweichung der Stützhand beträgt im GREEN-Lauf 1,14359008148313 mm und bleibt unter der unveränderten 6-mm-Grenze.

Die sechs RED-Fehler betreffen die Sitzposition während der fahrenden Zielanimation mit 30-, 60- und 120-Hz-Zeitschritten, des geparkten Jubels, des Menüjubels und des direkten visuellen Fortschritts. Die Originalprüfungen für Gestenende, Pause und reduzierte Bewegung bleiben erhalten. Die Root-Grenze von 0,000001 m und sämtliche anderen Testschwellen wurden nicht geändert. Die Hz-Angaben bezeichnen simulierte Animationsschritte; sie messen keine gerenderten Gerätebildraten.

## Quellen und unveränderte Eingänge

- Repository: `https://github.com/Ullmann27/lumo-godot`
- Basiscommit: `9616e292c468cea6022351d0eae527248b30d3bf`
- Basistree: `52cad126b397c48ee0cba916d00aaa2f2acaf3e0`
- PR-Commit: `0281237fa0a025ab855e4ccf6c465c582f9727ee`
- PR-Tree: `3ea072c38c44327f58da0ddd8de7d8040266a3e1`
- Der Vergleich der Gitbäume zeigt genau eine geänderte Produktionsdatei: `scripts/characters/lumo/lumo_kart_animation_adapter.gd`. Hinzu kommen die Regression, die Fixture und ihre Dokumentation.
- Der identische Originaltest und seine identische Fixture stammen für beide Varianten aus dem PR-Commit.
- Je Harness wurden 14 originale Skript-, UID-, Modell-, Importprofil- und Fixturedateien materialisiert. Ihre Gitblob-IDs und SHA-256-Werte stehen vollständig in `inputs.json`.
- Sämtliche tatsächlichen `preload`-Abhängigkeiten des Actors sind original vorhanden, einschließlich `lumo_body_space_pose.gd` und `lumo_studio_clips.gd`. Es gibt keine Ersatzimplementierungen oder stillen Stubs.
- Sämtliche überwachten Originaleingänge bleiben vor und nach Import und Test unverändert.

| Eingang | SHA-256 |
|---|---|
| Godot `4.6.3.stable.official.7d41c59c4` | `f64d4ed19fc9df9440321653fcc80df8c6e365ba7b6de0a29e2cfa9fa71bfeb3` |
| Originales GLB, 8.408.740 Byte | `e14aea79eb9918f5184c8ded64e8c1343bf71f553772a4f59298ada6862d9524` |
| Originales `.glb.import` | `ea8637187b5af2f1315958c27117d05d594873c61727f6bdf0e2d910581dfb5a` |
| Originaladapter | `e7ee9141f00e7db3e90c2af79b8c3841ac63127e927046fdc4de00a21f9d0e1a` |
| PR-Adapter | `a89b7709689d9589554880863c6750c867a0d64e3261a0ae1908b716b5aacff5` |
| Identische Regression | `fdc1b78cfcf77b457df225276c543431ea74a34e81fbefe46f2590884278acad` |
| Identische Fixture | `41bd9d32488ae05a4f2cda9047508f765aaa45c31d174ac261c46abf3044a3b8` |

## Import- und Laufzeitbedingungen

Beide Hauptläufe beginnen mit getrennten leeren `.godot`-Verzeichnissen und getrennten Benutzerprofilen. Beide frischen Importe enden mit Exit 0. Die Rohprotokolle zeigen anschließend den tatsächlichen `ResourceLoader`-Ladevorgang des importierten `Lumo-Facial-Mobile.glb` und seiner `.scn`-Datei. Der Originalactor fällt nicht auf ein Ersatzmodell zurück.

`isolated-project.godot` ist eine ausdrücklich minimale Harness-Konfiguration. Sie übernimmt die relevante Enginegeneration, die Rendererwahl und den seriellen Import. Sie enthält keine App-Autoloads, Hauptszene oder anderen Spielressourcen. Keine dieser entfernten Anwendungsfunktionen wird durch einen Stub ersetzt; sie gehört nicht zum Ablauf dieser isolierten Originalregression. Dies ist kein vollständiger Projektimport.

Die unabhängig erzeugten `.scn`-Dateien haben unterschiedliche Hashes und eine Größe von 8.419.370 beziehungsweise 8.419.372 Byte. Ihre Originalquellen und Importprofile sind bytegleich. Die vollständigen Derivatmanifeste bleiben separat erhalten; es wird kein deterministischer Binärexport behauptet. Als gezielte Gegenkontrolle wurde die bereits im RED geladene `.scn` mit SHA-256 `18bb1243fcca3bb1d2eda82889ae1a26b81822b2080000039aa73ef394ca3cbf` unverändert mit dem PR-Adapter geprüft. Dafür wurde ausschließlich die bereits vorhandene Testoption `--adapter` verwendet. Der Vergleich besteht alle 63 Prüfungen; der `.scn`-Hash ist davor und danach identisch.

Es gibt keine Parserfehler oder ObjectDB-, Ressourcen- oder RID-Leckmeldungen in den erfolgreichen Laufzeitprotokollen. Im RED-Log stehen die sechs erwarteten, tatsächlich ausgelösten Originalassertionen. Die Engine meldet beim Start in beiden Varianten vier unbekannte `misc2`-Einträge ihrer SDL-Controllerzuordnungen; diese Meldungen wurden unverändert aufbewahrt.

Die Tests benötigen jeweils rund 0,4 Sekunden Prozesszeit und höchstens rund 140 MiB RSS. Die frischen Importe benötigen rund 4,2–4,4 Sekunden und erreichen kurzzeitig etwa 755 MiB RSS. Der gesamte isolierte Prüfbereich bleibt bei ungefähr 60 MB Dateiumfang. Die Ressourcenquittungen enthalten die tatsächlichen Messwerte. Es wurden keine vorhandenen Builds beendet und keine fremden Arbeitsverzeichnisse verändert.

## Belege und Reproduktion

`SUMMARY.json` bindet die Quellstände, Werkzeug- und Eingangshashes, Messwerte, Grenzen sowie die zusätzliche Kontrolle gegen identische Importbytes. Die Unterverzeichnisse enthalten unveränderte JSON-Testergebnisse, vollständige Engineprotokolle, Prozessquittungen und Eingangsmanifeste. `SHA256SUMS` erfasst sämtliche Dateien dieses Belegpakets außer sich selbst.

Die vollständigen tatsächlich ausgeführten Befehle und Benutzerprofilpfade stehen in den jeweiligen Prozessquittungen. `run_case.py` wurde für die ersten vier Prozesse verwendet und verweigert das Überschreiben bereits vorhandener Laufbelege. Der dritte Regressionstest nutzt direkt denselben Originaltest mit seiner dokumentierten `--adapter`-Option; sein vollständiger Befehl steht im zugehörigen Beleg. Zum erneuten Ausführen neue Belegverzeichnisse verwenden und dieselben originalen Dateihashes prüfen.

## Verbindliche Grenze

Dieser Nachweis bestätigt ausschließlich die Root-Verankerung im Kart-Animationsadapter, die Erhaltung des Originalclips und der geprüften oberen Gestik sowie den Kontakt der Stützhand zur Originalfixture.

Tatsächlicher Polsterkontakt, Produktionsfahrzeuge, alle 24 Designs, vollständige Posen-/BVH-Prüfungen, Strecken, Grafik, Geräte-FPS, die vollständigen GitHub-/GitLab-Gates, PCK- und Android-Integration bleiben eigenständige offene Abnahmen. Es wurde kein PCK oder Android-Paket gebaut, kein Hostpin verändert und keine Remoteänderung vorgenommen. **`release_accepted` bleibt `false`.**
