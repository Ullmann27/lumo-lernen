# Lokale LUMO-Produktion: ARM64-Unterstützung

Stand: 30. November 2026. Ausgangspunkt: Host-Commit `7861021b824f32a08d7e2fecbfb9fea4adf65432`, Tree `b1d15113d38e40c6fdea6572bae59ee6ae48846a`.

## Übernahme und Aufruf

Dieser Zusatz ergänzt den vorhandenen portablen Buildweg um einen ausdrücklich gewählten ARM64-Kandidaten. Er unterstützt den laufenden Aufbau in der ChatGPT-Ausführungsumgebung. Die Änderungen auf einem eigenen Integrationszweig übernehmen und dort den vollständigen gemeinsamen Stand prüfen. Eine parallel veränderte Arbeitskopie nicht ersetzen.

Aus einer sauberen Arbeitskopie mit den erforderlichen Werkzeugen:

```bash
LUMO_LOCAL_ARM64=1 bash scripts/portable-android.sh preview-apk
```

`LUMO_LOCAL_ARM64` akzeptiert ausschließlich `0` oder `1`. `1` aktiviert einen Split-Build mit genau `android-arm64`. Ein gleichzeitig ausdrücklich auf `0` gesetztes `LUMO_SPLIT_PER_ABI` wird als Widerspruch abgewiesen. Ohne die neue Option bleiben die bisherigen Varianten erhalten:

```bash
bash scripts/portable-android.sh preview-apk
LUMO_SPLIT_PER_ABI=1 bash scripts/portable-android.sh preview-apk
```

Der erste Befehl baut eine gemeinsame APK für ARM64 und x86_64, der zweite zwei getrennte APKs. Der ARM64-Modus spart die zusätzliche Emulatorausgabe. Ein vollständig offline ausgeführter Neubau ist damit noch nicht belegt: SDK-, Pub-, Maven- und Git-Downloads können nötig bleiben, solange die exakten Eingänge nicht vollständig vorhanden sind.

## Identität und Ausgaben

Die bestehenden Hosttests, die Validierung des gepinnten nativen Quellstands, die NDK-Prüfung und der vollständige APK-Verifier bleiben im Ablauf. Die Gradle-Vorprüfung verlangt die tatsächliche exakte ABI-Menge und den unveränderten Versionscode: im lokalen ARM64-Modus genau eine ARM64-Ausgabe, im regulären Split-Modus beide Ausgaben.

Nach dem tatsächlichen APK-Verifier bindet der neue Einzelpaketnachweis den sauberen Host-Commit, den Testauftrag, die Version, den nativen Pin und den Hash der wirklich eingebetteten PCK an dieselbe ARM64-Datei. Der Bericht übernimmt ausschließlich die ausdrücklich vorgesehenen Ausgaben dieses Laufs; eine alte Datei in `dist/x86_64` gehört nicht zum ARM64-Ergebnis. Der bestehende `packages`-Modus verlangt weiterhin beide passenden Pakete.

Für eine nachfolgende Laufzeitprobe kann die tatsächliche APK-PCK ausdrücklich extrahiert werden:

```bash
python3 scripts/verify_test_apk_candidate.py arm64-package \
  --expected-commit "$(git rev-parse HEAD)" \
  --arm64-directory dist \
  --extract-pck build/local-apk-probe/game.pck \
  --out build/local-apk-probe/candidate-identity.json
```

Die Extraktion ist optional und wird im normalen ARM64-Lauf nicht zusätzlich angelegt. Ein erfolgreicher Identitätsnachweis belegt noch keine ausgeführte PCK-Laufzeitprobe.

## Exakte Godot-Datei

Ein wiederverwendetes `godot` muss wie ein neu heruntergeladenes Programm der festgelegten offiziellen Linux-x86_64-Datei entsprechen. Eine passende Versionszeichenfolge allein genügt nicht. Auch nach einer Änderung des Suchpfads muss das tatsächlich gewählte Programm erneut geprüft werden.

| Eigenschaft | Festgelegter Wert |
|---|---|
| Version | `4.6.3.stable.official.7d41c59c4` |
| Programm-SHA-256 | `f64d4ed19fc9df9440321653fcc80df8c6e365ba7b6de0a29e2cfa9fa71bfeb3` |
| Download-ZIP-SHA-256 | `d0bc2113065e481c9c2c2b2c37daa4e8be3fe9e27f0ab9ab0b6096e9a37907f3` |

Version und Programmhash entsprechen der vorhandenen `ci/dual-platform-policy.json`.

## Integration der neuen Geometrie

Dieser Zusatz vergibt keine neue APK-Version und verändert den nativen Pin nicht. Die Basis verweist auf `fcf371340b027d232197c82fdc7765d93cc39575`. Die parallel erarbeitete neue Fahrzeuggeometrie muss zuerst sauber committed werden. Anschließend sind `config/godot-source.json`, die Versionsreservierung und die zugehörigen Nachweise bewusst auf den gemeinsamen neuen Kandidaten zu beziehen.

Die damalige parallele Geometrie-Arbeitskopie lag auf `96a1a23f8668c93e38c54cfd34d831c9b3dc17f3` mit uncommittierten Änderungen. Sie wurde von diesem Supportlauf nicht verändert. Dieser Hinweis ist eine zeitgebundene Beobachtung, keine Behauptung über ihren späteren Stand.

## Werkzeuge und Speicher

Die vorhandenen Skripte verlangen Flutter 3.44.9, Android-Plattform 36, passende Build-Tools, NDK 28.2.13676358 und die zum erzeugten Android-Projekt gehörenden Gradle-/Plugin-Versionen. Der untersuchte aktuelle Host verwendet Build-Tools 36.0.0; das Flutter-Template sieht Gradle 9.1.0, AGP 9.0.1 und Kotlin 2.3.20 vor.

Vor dem Ausfall wurden Flutter 3.44.9 und das offizielle Godot-Programm tatsächlich gefunden. In der parallel aufgebauten eigenen Android-Toolchain waren JDK 17, Gradle 9.1.0, Build-Tools 36.0.0 und das NDK-Paket 28.2.13676358 sichtbar. Die vollständige Materialisierung aller Pub-/Maven-Abhängigkeiten und ein erfolgreicher neuer APK-Build wurden damit noch nicht bestätigt.

Getrennte Builds benötigen koordinierte temporäre Ausgaben, `GRADLE_USER_HOME` und `PUB_CACHE`. Ein eigener Pub-Cache isoliert nicht die Flutter-Lockdatei. Parallele Installations- oder Buildprozesse an derselben Toolchain vermeiden. Freier Platz auf einem nicht beschreibbaren Mount ist kein nutzbares Buildbudget.

## Erreichter Teststand und Wiederaufnahme

Der gemeinsame gezielte Prüflauf wurde nach der Wiederherstellung am 30. November 2026 um 09:47 Uhr (MEZ) abgeschlossen: **55 Tests bestanden, keine Fehler und keine übersprungenen Tests.**

| Umfang | Ergebnis |
|---|---|
| Einzelpaket-/Paarprüfung, falsche Quelle/ABI/PCK, CLI und Extraktion | 18 Tests bestanden |
| Godot-Version, echte vorhandene Originaldatei, falscher Hash/Download/Extraktion | 12 Tests bestanden |
| ARM64-Auswahl, bestehende Varianten, Bericht, Gradle-Vorbereitung, ABI-Grenzen und PATH-Auswahl | 25 Tests bestanden |

Zusätzlich bestanden die Bash-Syntaxprüfungen der drei betroffenen Shellskripte. Der unabhängige Review fand eine mögliche Auswahl eines falschen temporären Godot-Programms nach einer bereits erfolgreichen Prüfung. Diese Lücke wurde behoben; ihre beiden Regressionen sind im abschließenden 55er-Lauf enthalten.

Für die gezielte Wiederholung wurden 33 benötigte Textdateien aus Commit `01177314ddb2feca1402a6e1b2f6a8d849f804d8` separat materialisiert und ihre tatsächlichen Git-Blob-IDs vollständig nachgerechnet. Die Auswahl ist eine kleine Prüfumgebung und kein vollständiger Produktcheckout. Die originale große Arbeitskopie wurde nach zwei Unterbrechungen der Ausführungsumgebung für diesen Testschritt nicht erneut benötigt. Quellen, Testauswahl und Ergebnisse sind in `docs/evidence/local-production-20261130/support-validation.json` und dem zugehörigen `focused-tests.log` dokumentiert.

Die Shell-Ablauftests verwenden Befehlsattrappen und kleine Bytefixtures; sie belegen keinen echten Flutter-/Gradle-APK-Build. Der positive Engine-Test verwendete dagegen die tatsächliche offizielle Godot-Datei mit korrekt geprüftem Archiv- und Programmhash. Die unveränderten zusätzlichen JVM-/Android-Tests gehören zur nachfolgenden Produktabnahme.

Für den eigentlichen Produktbau als Nächstes den neuen sauberen Geometriestand integrieren, Werkzeuge und tatsächliches Speicherbudget prüfen und den lokalen ARM64-Build aus einer vollständigen sauberen Arbeitskopie starten.

## Offene Produktabnahme

Ein lokaler ARM64-Kandidat liefert allein keine Emulator-Tour, keinen auf einem Telefon geprüften Datenerhalt nach einem Update, keine vollständige APK-PCK-Laufzeitabnahme und keine GitHub-/GitLab-Abnahme. Übersprungene Prüfungen und nicht ausgeführte Geräteproben bleiben im Bericht sichtbar. Die finalen Freigabeprüfer werden durch diesen Zusatz nicht gelockert.

Eine neue Auslieferung benötigt die tatsächlich neu gebaute Datei, Quellen-/Versionsnachweis, Paket und Signatur, Ressourcen, SHA-256 sowie den verlangten Gerätetest. Eine ältere signierte APK bleibt eine Referenz für die Updateprüfung. Dieser Supportlauf hat keine neue APK erzeugt.
