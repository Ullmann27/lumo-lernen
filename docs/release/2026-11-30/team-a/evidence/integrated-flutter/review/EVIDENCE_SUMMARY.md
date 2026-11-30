# EVIDENCE_SUMMARY — integrierter LUMO-Kandidat

**Produktstand:** `f4e5fa752a4d7b5a203338e17d4aed5c56003ce7`  
**Tree:** `062d96219625317f54464036ee1ac578948e3b73`

**Ergebnis: Kein bestandener integrierter Flutter-Gesamtlauf und keine Testdateifreigabe.** Es gibt belegte erfolgreiche Einzelfälle sowie fünf bestandene eigenständige Dart-Modusproben. Diese Zusammenfassung wurde ausschließlich aus vorhandenen Dateien erstellt; kein neuer Test, Compiler, Build oder Produktpatch wurde gestartet.

## Sieben Integrationsversuche

Die Nummern beziehen sich auf die Verzeichnisse `root-evidence/integrated-flutter-run-*`. Prozess-Exitcode, Testprotokoll und eigener Abbruchgrund sind getrennte Befunde.

| Lauf | Geplanter Umfang | Flutter ausgeführt | Erfolgreiche sichtbare Fälle | Prozess-Exit / `done.success` | Tatsächlicher Abschluss |
| --- | --- | --- | ---: | --- | --- |
| 1 | 44 Testdateien | Ja | 8 | `0` / kein `done` | Compilerfehler protokolliert, anschließend explizit gestoppt; Gesamtstatus `not_passed`. Kein eigener Signalnachweis. |
| 2 | 44 Testdateien | Ja | 16 | `0` / kein `done` | Compilerchild mit `-9`, Wrapper `137`; anschließend explizit gestoppt; `not_passed`. |
| 3 UI | Eine Kandidaten-Widgetdatei | **Nein** | 0 | – / – | `blocked_before_flutter`: Startreserve innerhalb der 45-Sekunden-Wartegrenze nicht erreicht. |
| 4 UI | Eine Kandidaten-Widgetdatei | Ja | 0 | `0` / `false` | Compilerchild `-9`; Prüfadapter beendet den Lauf nach erkanntem Signal; `not_passed`. |
| 5 UI bounded | Eine Kandidaten-Widgetdatei | Ja | 0 | `0` / `false` | Compilerchild `-9`; Prüfadapter beendet den Lauf nach erkanntem Signal; `not_passed`. |
| 6 Launchers | Drei Launcher-Testdateien | Ja | 0 | `0` / kein `done` | Compilerchild `-9`; sechs nicht erfolgreiche `testDone`-Einträge, keine gesonderte Assertion-Diagnose; `not_passed`. |
| 7 Hub only | `test/lumo_hub_world_launcher_contract_test.dart` | Ja | **6** | **`1` / `false`** | Sechs einzelne Fälle erfolgreich, zusätzlich Compilerfehler und Child `-9`; **keine Freigabe der Testdatei**. |

Die Rohdaten enthalten **30 erfolgreiche Fall-Ereignisse aus 22 unterschiedlichen Testfällen**. Die acht Fälle aus Lauf 1 sind vollständig in den 16 Fällen aus Lauf 2 enthalten. Die sechs Hub-Fälle aus Lauf 7 kommen hinzu. Diese Mengen werden nicht als 30 unterschiedliche Tests oder als bestandene Suite ausgegeben. Die Zahl einzelner `expect`-/Assertion-Aufrufe wird vom vorliegenden Protokoll nicht ausgewiesen.

Die 16 Fälle aus Lauf 2 betreffen acht Kandidatengrenzen — unter anderem alte Freigaben, null HTTP-Clients, den vorgezogenen Voice-Autorisierungsstopp, erhaltene ungenutzte KI-Drafts und lokale Hilfe — sowie acht Loopback-Transportgrenzen einschließlich Redirect-/Proxybegrenzung. Die tatsächlichen Kandidaten-Widgetprüfungen und der vollständige 44-Dateien-Regressionsumfang bleiben ohne bestandenen Gesamtabschluss.

## SIGKILL und Ressourcen: Befund von Ursache trennen

In **Lauf 2, 4, 5, 6 und 7** dokumentiert jeweils `frontend/.../events.jsonl`, Zeile 3, den Compilerchild-Exit **`-9` / Signal `9` (SIGKILL)** und den Wrapper-Exit `137`. Die dortige Liste empfangener Wrapper-SIGTERM-/SIGINT-Signale ist leer. Der auslösende Prozess beziehungsweise Mechanismus ist **nicht ermittelt**. Insbesondere belegt das Signal allein keinen OOM-Killer und keinen Fehler im Produktcode.

Alle sechs gestarteten Läufe erreichten vor dem Start drei aufeinanderfolgende ausreichend hohe Ressourcenstichproben. Lauf 3 erreichte bei keiner der 45 Wartestichproben die erforderlichen 2 GiB verfügbaren RAM; sein höchster Wert war 2.135.851.008 Byte gegenüber 2.147.483.648 Byte. Es existiert dort kein Flutter-Maschinenprotokoll und keine Laufzeitstichprobe.

In den protokollierten Laufzeitstichproben der gestarteten Läufe blieben RAM und freier temporärer Speicher oberhalb der jeweiligen Abbruchreserve. Das misst keine unsichtbaren Spitzen und schließt andere Grenzen nicht aus. Lauf 4 und 5 enthalten zusätzlich SIGTERM-Fehler des Testgeräts und fehlende temporäre Pfade beim Aufräumen. Diese Meldungen sind vom ursprünglichen Compiler-SIGKILL zu unterscheiden.

## Fünf eigenständige Policy-Modusproben

`integrated-policy-modes/execution.json` belegt fünf ausgeführte Proben mit jeweils Exit `0` und ausdrücklicher PASS-Ausgabe: Assertions an, Assertions aus, Product-Flag, Profile-Flag und eine wirkungslose zusätzliche External-AI-Define-Variable. Die normalen Kandidatenwege bleiben geschlossen; nur die eng begrenzte Testzone ist im geeigneten Assertions-Modus zulässig.

Policy und Probe sind über SHA-256 an denselben Produktstand gebunden. **Diese fünf PASS sind echte reine Dart-Modusprüfungen, keine APK, keine Android-Releasekompilierung und kein Flutter-Suite-PASS.**

## Quellenbindung und mögliche Geheimnisse

Alle sieben `source-before.json` enthalten dieselben **1.928 Dateihashes**; jeder Manifest-Dateihash stimmt mit seiner `execution.json` überein. Sämtliche 1.928 aktuellen Dateien wurden erneut gegen diese SHA-256-Werte und gegen die Git-Blobidentitäten des exakten Produktcommits verglichen: keine Abweichung. Alle sieben Berichte binden dieselbe Paketkonfiguration an den Root-Checkout. Die sechs ausgeführten Läufe melden unveränderte Quellen; für den Vorabblock wird keine nicht ausgeführte Nachprüfung erfunden.

**Geheimnisprüfung:** 39 Roh-/Belegdateien, insgesamt 1.914.308 Byte, geprüft. Kein Treffer für private Schlüssel, typische Providertokens, Bearer-Werte, Credential-Zuweisungen, Benutzername/Passwort in URLs, signierte/geheime URL-Parameter oder JWT-Muster. Auch dekodierte JSON-Zeichenketten wurden einbezogen; Fehler- und Diagnosefelder enthalten keine festgestellten Zugangsdaten. Es gibt deshalb keine Geheimnisfundstelle und keinen geheimen Wert auszugeben. Die heuristische Prüfung ist kein mathematischer Ausschluss beliebiger unbekannter Geheimnisformate.

`EVIDENCE_SUMMARY.json` enthält die genauen Fall-/Signalstellen, alle sieben Einzelbefunde, Ressourcenminima und SHA-256/Größe sämtlicher 39 geprüfter Dateien. Diese Dateien blieben während des Reviews unverändert. APK-/AAB-, Geräte-, Android-Gesamt- und Storeabnahme sind durch diese Belege nicht nachgewiesen.
