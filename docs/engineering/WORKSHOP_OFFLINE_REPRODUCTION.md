# Die 93-Guide-Dart-Prüfung offline reproduzieren

`scripts/reproduce_workshop_catalog.py` rekonstruiert die vollständige kleine Dart-Abhängigkeitsmenge aus einem bereits vorhandenen lokalen Git-Checkout. Der feste Originalstand ist `2f8c667041303768eedf3cf308c98bc511a7101e`, der feste Kandidat `4011bacb65b48ce9d34ce59b58645c81cd89cd04` mit Tree `f1ef25947b229ee3965ae02ba5e4e7d153cfab14`. Der Kandidat enthält die korrigierte Uhrzeitfrage und die inzwischen korrigierten Flutter-Testhilfen; ausgeführt wird hier ausschließlich der vorhandene reine Dart-Prüfer.

## Voraussetzungen

- Ein vorhandener vollständiger `lumo-lernen`-Git-Checkout mit beiden genannten Commitobjekten und ihren benötigten Dateien. Fehlende lokale Historie wird ausdrücklich gemeldet. Das Werkzeug lädt nichts nach und ändert keine Git-Referenz, keinen Index und keine Arbeitsdatei. Konfigurierte Partial-/Promisor-Repositories werden abgewiesen; Ersatzobjekte sind bei den gezielten Originalobjekt-Lesezugriffen ausgeschaltet.
- Python 3.10 oder neuer, Git und das bereits vorhandene ursprüngliche Linux-Dart-SDK. Dessen tatsächliche ausführbare Datei muss wie im ursprünglichen Beleg 5.009.992 Bytes und SHA-256 `c03ad868b5c53e31461b0fef22dc6eb6aeb56b7567efff6ca488ce9c4a6f8a6a` besitzen. Das ist das verwendete Dart 3.12.2. Es gibt keine automatische SDK-Installation.
- Ein noch nicht vorhandener absoluter Ausgabepfad außerhalb des Checkouts, unter einem bestehenden Elternordner ohne Symlink-Eltern. Die Quellen benötigen ungefähr 2 MB; die tatsächlichen Prüfberichte kommen hinzu. Diese Dateigröße ist keine Aussage über einen Flutter-/APK-Speicherbedarf.

## Aufruf

Im Wurzelverzeichnis des vorhandenen Git-Checkouts:

```bash
python3 scripts/reproduce_workshop_catalog.py \
  --repo . \
  --dart "$(command -v dart)" \
  --output /tmp/lumo-workshop-4011-reproduction-1
```

Die Auflösung von `dart` muss auf die oben gehashte Originaldatei zeigen. Bei einem anderen SDK wird vor der Ausführung abgebrochen. Für einen weiteren Lauf ist ein neuer Ausgabename erforderlich; vorherige Ergebnisse werden nicht überschrieben.

Wenn nur die Offline-Rekonstruktion der Eingaben benötigt wird:

```bash
python3 scripts/reproduce_workshop_catalog.py \
  --repo . \
  --output /tmp/lumo-workshop-4011-preparation-1 \
  --prepare-only
```

Dieser zweite Modus meldet ausschließlich `status: prepared` und `checks_executed: false`. Er führt weder Dart noch Flutter aus und behauptet keine bestandene Produktprüfung.

## Tatsächlich verwendete Eingaben

Der Wrapper prüft zuerst die sechs fest gebundenen ursprünglichen Belegdateien aus dem Kandidatencommit. Er verwendet `clock-context-fix/SOURCE_BINDINGS.json`, das zugehörige komprimierte Autorenorakel und dessen vollständige Byte-/SHA-Prüfung. Der Checker und sein Python-Runner bleiben exakt die bereits gesicherten Dateien unter `integrated-93/`; sie werden nicht umgeschrieben.

Danach werden die ursprünglichen 25 Dateien aus `2f8…` und die 26 Kandidatdateien aus `4011…` mit gezielten `git show`-Lesezugriffen in `sources/base/` und `sources/candidate/` aufgebaut. Jeder Inhalt muss Dateigröße, SHA-256 und Git-Blob-ID des ursprünglichen Bindungsmanifests erfüllen. Git-Symlinks und andere Dateimodi, doppelte oder ausbrechende Pfade sowie unvollständige Listen werden abgelehnt. Unversionierte oder lokal geänderte Arbeitsdateien werden nicht als Prüfquelle verwendet.

Das Autorenorakel wird aus der tatsächlich gesicherten Base64-/gzip-Datei dekodiert, auf die ursprüngliche Bytezahl begrenzt und vollständig gegen seine ursprünglichen Hashes geprüft. Der neue Prüfbaum enthält außerdem den unveränderten Checker, Runner und das unveränderte Bindungsmanifest. Die ursprünglichen Belegdateien im Repository bleiben unberührt.

Der normale Modus ruft genau diesen vorhandenen Runner auf. Dessen Dart-Aufruf bleibt auf 60 s begrenzt; der äußere Aufruf hat einen 85-s-Deckel und beendet bei Abbruch nur seine eigens gestartete Prozessgruppe. Es gibt kein `pub get`, keinen Flutter-Build, keinen Engine-Aufruf und keinen Netzwerk-/Downloadschritt. Git-Transport ist ausdrücklich gesperrt. Für den unveränderten Dart-Aufruf wird die im tatsächlichen SDK 3.12.2 implementierte Bot-Telemetrieunterdrückung verwendet, ohne SDK-Einstellungen zu verändern. Das setzt keinen GitHub-/GitLab-Providerbeleg und behauptet keine Cloud-Ausführung. Die entsprechende Originalimplementierung steht in [dartdev.dart](https://github.com/dart-lang/sdk/blob/3.12.2/pkg/dartdev/lib/dartdev.dart) und [unified_analytics.dart](https://github.com/dart-lang/sdk/blob/3.12.2/pkg/dartdev/lib/src/unified_analytics.dart).

## Ergebnisse und Aussagegrenzen

`reproduction.json` bindet die neue Ausführung an die beiden festen Commit-/Tree-Identitäten und an alle rekonstruierten Dateien. Die ursprüngliche Manifestangabe `candidate_commit: null` bleibt ehrlich erhalten: Der historische Lauf wurde vor seinem Sicherungscommit durchgeführt. Der neue äußere Beleg nennt zusätzlich den tatsächlich verwendeten jetzigen Commit. Kein ursprünglicher Rohbeleg wird rückwirkend verändert.

Der vorhandene Runner schreibt neue Dateien unter `run/`: `execution.json`, `result.json` und `dart.log`. Nur Exit 0 des Runners zusammen mit seinem tatsächlich erfolgreichen, nicht leeren Ergebnis, sämtlichen bestandenen Prüfbedingungen und den unveränderten Eingabehashes führt zum neuen äußeren Status `passed`. Ein fehlerhafter Exit, manipulierte Eingaben oder ein nur als erfolgreich beschrifteter Ergebnisdatensatz reichen nicht aus.

Der historische korrigierte reine Dart-Lauf umfasste 3.492 Prüfbedingungen. Der Wrapper führt denselben unveränderten Prüfer aus und wertet die tatsächlich entstandene Liste aus; er erzeugt keinen vorberechneten PASS-Bericht. Die getrennten tatsächlichen Flutter-Läufe und eine Android-Geräteprüfung sind nicht Bestandteil dieses Aufrufs. Insbesondere ersetzt er keine native oder plattformübergreifende Gesamtfreigabe.

## Geprüfter Wrapperstand

17 gezielte Python-/lokale Git-Fixtures bestanden am 30.11.2026 tatsächlich in 1,204 s mit Exit 0. Sie verwenden ausdrücklich synthetische kleine Git-Repositories und prüfen Quellrekonstruktion, Integrität, fehlende Historie, Pfad-/Symlinkschutz, defekte Orakel, Vorbereitung ohne Testbehauptung, Ergebnisablehnung und Prozessgruppen-Abbruch. Dabei wurde kein Dart-/Flutter-/Godot-Prozess gestartet. Der ursprüngliche 3.492er-Lauf wird dadurch nicht als erneut ausgeführt ausgegeben. Der tatsächliche Fixturelog liegt unter `docs/evidence/learning-workshop-20261130/offline-reproduction/`.
