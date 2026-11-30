# LUMO-20261130-LOCAL-OUTPUT-BUDGET

## Auftrag und Status

Dieser isolierte Folgepatch untersucht den tatsächlichen lokalen 2110-Lauf und ergänzt dessen bereits benutzten Beobachter und Flutter-Pausenadapter um überprüfbare Ausgabebudgets. Der kanonische Flutter-Host bleibt `2f8c667041303768eedf3cf308c98bc511a7101e`, Tree `c2825b70a8151a597210f31257bacedbb9753edb`. Der native Pin bleibt `9616e292c468cea6022351d0eae527248b30d3bf`.

Grundlagen sind der tatsächlich ausgeführte Beobachter mit SHA-256 `7a8a1d77e2a7050b2394cf46af91cb29c66eae281ccde81386ff0fcc34b6cae4` und der ursprüngliche Pausenadapter mit SHA-256 `ab30554f12f589caf19833ce4cd5791ab7a1d996cb5fd459430329d329402a7a`. Ihre produktiven lokalen Kopien wurden nicht verändert. Die übernommenen Quellen stehen jetzt als isolierter Kandidat unter `tools/local_apk/`.

**Kein weiterer APK-Bau wurde für diesen Patch gestartet.** Die Beispielbeobachtung liest nur bestehende erzeugte Verzeichnisse. Die kleinen Tests prüfen den Ressourcen- und Handoffvertrag mit künstlichen Dateien beziehungsweise Prozessidentitäten. Sie ersetzen keinen erfolgreichen Gesamtbau, keine Android-Ausführung und keine vollständige Produktabnahme.

## Tatsächlicher Fehler und erhaltenes Ergebnis

Der Originalbau meldete nach 363,1 Sekunden `assembleRelease` den unerwarteten Verlust des Gradle-Daemons und endete mit Exit 1. Der äußere Monitor löste keine eigene Abbruchschranke aus. Das ist weiterhin ein ungeklärter Prozessabbruch.

Die rohe APK-Paketstufe war bereits vollständig: 738346182 Bytes, SHA-256 `1ac422aeccdff015761c9476574474da0754523b2dc188d9df31da446e99e608`. Der unveränderte vollständige APK-Prüfer und danach der unveränderte ARM64-Herkunftsprüfer bestanden auf genau diesen Bytes. Der ursprüngliche Familien-/Testsignierer, die tatsächliche Paketkennung `dev.ullmann.lumo.lumo_lernen.coachpreview`, Version `0.15.23+2110`, ARM64 und das eingebettete PCK wurden bestätigt. Die Gesamtbauausführung bleibt fehlgeschlagen.

Das spätere Flutter-Ausgabeziel enthielt nur 499965952 Bytes. Jedes Byte entsprach dem Anfang der vollständigen APK; ein gültiges ZIP-Endverzeichnis fehlte. Nur diese eigene unbrauchbare Teilkopie wurde nach vollständigem Nachweis entfernt. Die vollständige APK und ihr regulärer Auslieferungshardlink blieben unverändert.

Die unveränderlichen Belege sind in [Recovery-Checkpoint 4231478f](https://github.com/Ullmann27/lumo-lernen/commit/4231478f1659b253d1cda8d0fe2ef79798cf8bd7) gesichert. Die dortige Herkunftsdatei bewahrt ausdrücklich `original_builder_exit_code: 1` und `release_accepted: false`.

## Die tatsächliche Reihenfolge der Kopien

Der verwendete originale Flutter-SDK-Code `packages/flutter_tools/gradle/src/main/kotlin/FlutterPlugin.kt` hängt die Kopie von der rohen Gradle-APK nach `outputs/flutter-apk` an `assembleTask.doLast`. Sie läuft damit noch im Gradle-Prozess. Der spätere `dist`-Kopiervorgang ist im originalen `scripts/build_unified_apk.sh` erst nach dem erfolgreichen Flutter-Aufruf und dem vollständigen APK-Prüfer angeordnet.

| Phase | Bereits vorhandene oder neu entstehende Ausgaben | Prozessreserve |
|---|---|---|
| Vorbereitung | Scaffold, Icons, Originalimport, Notices, echtes pub-get, Kontrollbelege | Eigene Vorbereitungsreserve; danach verpflichtende erneute Schranke |
| Kompilierung | Alle Zwischenprodukte, vollständige rohe APK und vollständige Flutter-APK-Kopie | Vollständiger Compiler/JVM-Bedarf einschließlich der doLast-Kopie |
| Prüfung | Beide APK-Dateien und alle behaltenen Zwischenprodukte | Originalprüfer; Gradle wird zusätzlich berücksichtigt, bis sein Ende wirklich beobachtet wurde |
| Auslieferungsdatei | Zusätzlich vollständige dist-APK, Hash- und Herkunftsdateien | Kopier-/Prüfprozess; ein noch lebender Gradle-Prozess bleibt berücksichtigt |

Ein konfiguriertes `daemon=false`, ein vorhandenes APK oder ein erfolgreicher Flutter-Rückgabewert ist allein kein Nachweis, dass alle zugehörigen JVMs bereits beendet wurden. Der Kandidat verwendet hierfür ausschließlich PID/Startzeit-Paare, die der eigene Monitor vorher tatsächlich als Gradle-/Kotlin-Prozesse dieses Baues beobachtet hat. Eine leere, veraltete oder anders gebundene Beobachtung gibt keine Reserve frei.

## Abgleich des alten Modells mit dem tatsächlichen Lauf

Die vollständige Flutter-Kopie war bereits im bisherigen Kompilierungsmodell enthalten. Es wäre sachlich falsch, das Gegenteil als nachgewiesene Ursache darzustellen.

| Messbereich | Bisheriges Budget | Nach dem Lauf tatsächlich erfasste Belegung |
|---|---:|---:|
| Eigene Workspace-Bauausgaben | 2131667904 Bytes | 2115518464 Bytes |
| Eigene Ausgaben auf der Produktionsvolume | 393000000 Bytes insgesamt | 366899200 Bytes |
| Bisher beobachteter maximaler eigener Prozess-RSS | 2682867712 Bytes | Neuer Lauf: 2735095808 Bytes |
| RAM-Ausgaben ohne die unvollständige APK-Kopie | Phasenweise Modellposten | 833880064 Bytes |
| Tatsächliches rohes APK | Historischer Größenansatz | 738346182 Bytes |

Der neue beobachtete Prozesspeak liegt 52228096 Bytes über dem historischen Wert. Der beobachtete Workspace- und Produktionsvolume-Verbrauch überschritt seine jeweiligen Budgets nicht. Der letzte beobachtete freie Workspace betrug 271601664 Bytes; auf der Produktionsvolume waren mindestens 127234048 Bytes frei. Die kleinste erfasste `MemAvailable` betrug 1180286976 Bytes.

Diese Werte stammen aus zweisekündigen Stichproben. Sie schließen eine kürzere Spitze, einen nicht exponierten Containergrenzwert oder einen externen Prozessabbruch weder aus noch weisen sie einen davon nach. Die Umgebung stellt die geprüften cgroup-`memory.events`-, `memory.max`- und `memory.peak`-Dateien nicht bereit. Es wurde keine passende JVM-Crashdatei gefunden. **Die Ursache wird daher nicht als OOM, Compilerfehler oder Ressourcenfehler behauptet.**

## Konkrete Änderung am vorhandenen Beobachter

`output_budget.py` berechnet für jede noch kommende Phase die zusätzliche physische Ausgabebelegung und den zusätzlichen Prozessbedarf. Bereits vorhandene Teilkopien verringern nur den noch fehlenden Dateianteil; sie zählen nicht als fertige oder geprüfte APK. Alle zukünftigen vollständigen Kopien bleiben eingeplant.

Dateisysteme mit derselben Geräte-ID teilen sich eine gemeinsame freie Kapazität. Für getrennte RAM-Dateisysteme werden die jeweiligen Dateiplatzanforderungen einzeln geprüft, ihr Wachstum wird aber gemeinsam gegen dieselbe globale `MemAvailable` gerechnet. Zwei tmpfs-Mounts erzeugen keinen zusätzlichen Arbeitsspeicher. Hardlinks der drei originalen APK-Ausgabestufen werden abgelehnt, damit die ursprünglichen Kopiervorgänge nicht durch eine unbelegte Speicherersparnis ersetzt werden.

Erzeugte Ausgabewurzeln und erwartete reale Ziele sind im Plan festgelegt. Verschachtelte Wurzeln brauchen ausdrückliche Ausschlüsse; unbekannte nach außen zeigende Links werden nicht verfolgt. Die Bestandsaufnahme liest ausschließlich die angegebenen eigenen erzeugten Ausgaben. Sie löscht nichts und verändert keine Quelle.

`run_monitored_apk.py` bleibt ein äußerer Aufrufer des einzigen ursprünglichen APK-Bauers `scripts/build_unified_apk.sh`. Er erhält eine explizite Phasenkonfiguration, Umgebungsdatei, Budgetdatei und deren SHA-256. Er bindet den vorhandenen Flutter-Pausenadapter selbst als vordersten lokalen Aufrufadapter ein. Der echte Flutter-Einstieg bleibt per Originalhash geprüft; sämtliche tatsächlichen Flutter-Argumente und Fehlercodes werden weitergereicht.

Der erste Budgetcheck erfolgt vor dem Start des originalen Bauers. Nach den unveränderten Import-/Notices-/pub-get- und NDK-Prüfungen erfolgt eine neue vollständige Zulassungsprüfung vor Gradle. Unmittelbar vor dem originalen Flutter-APK-Aufruf wird sie erneut gelesen. Während des Baues wird das noch fehlende Ausgabewachstum fortlaufend gegen echte freie Ressourcen verglichen. Fehlt die Reserve oder ändert sich eine gebundene Eingabe, beendet der Beobachter ausschließlich seine eigenen anhand PID/Startzeit erkannten Prozesse. Ein solcher Abbruch ist Infrastrukturblockade und keine erfolgreiche Prüfung.

Die bereits vorhandenen PCK-/Sidecar-/Manifest-/Notice-/Quell- und Logpräfixbindungen des Pausenadapters bleiben bestehen. Die vorhandene endgültige APK-/Signatur-/PCK-Prüfung des Builders wird nicht ersetzt oder übersprungen. Schlüssel, Paketkennung, Version, nativer Pin und JVM-Konfiguration werden nicht verändert.

## Beispiel und Grenzen

`config/local-output-budget-2110-reference.json` enthält die tatsächlich vorhandenen lokalen Pfade, Geräte-IDs, Quell- und Skripthashes sowie einen ausdrücklich bezeichneten historischen Referenzplan. Er verwendet den neu gemessenen Compilerpeak zuzüglich 128 MiB offengelegter Vorhersagereserve. Die Prüferreserve von 1 GiB und die Kopier-/Herkunftsreserve von 256 MiB sind ausgewiesene Schätzbudgets, keine gemessenen Prüfer-RSS-Werte.

Der Plan behält mindestens 1 Milliarde Bytes freien RAM, 250 Millionen Bytes Workspace-Reserve und 100 Millionen Bytes Reserve auf der Produktionsvolume. Er berücksichtigt die verbleibende Zunahme eigener Produktionsausgaben nach Abzug ihrer tatsächlichen aktuellen Belegung. Er garantiert keine vollständige Ressourcenisolation in einer gemeinsam genutzten Laufzeit.

Die gespeicherte reine Leseauswertung in `LOCAL_OUTPUT_BUDGET_READONLY_OBSERVATION.json` blockiert unter den tatsächlich vorgefundenen Restkapazitäten. Das startet keinen Bau. Die Beurteilung darf nach Änderungen an Pfaden, Geräte-IDs, Quellstand oder Vorhersagen nicht ungeprüft wiederverwendet werden. Für einen späteren autorisierten neuen Lauf sind eine neue eindeutige Versionsreservierung, frische Identitäten und ein neuer Kontrollbereich nötig; der historische 2110-Kandidat wird damit nicht ersetzt.

Die Referenzkonfiguration ist wegen ihrer absichtlich gebundenen absoluten lokalen Pfade kein allgemeiner Cloudstandard. Die vorhandene portable Produktionsroute bleibt unverändert. Eine echte Ausführung dieses neuen äußeren Ressourcenschutzes und eine neue vollständige Android-/Providerabnahme sind offen.

## Kleine Regressionen und Übergabe

Der Kandidat besitzt 44 tatsächlich ausgeführte kleine Tests: 33 neue Ressourcen-/Vorstart-/Kopien-/JVM-/Pfadfälle und 11 übernommene ursprüngliche Handoff-Prüfungen. Dazu gehören fehlender Platz vor dem ersten Prozessstart, fehlende vollständige doLast-Kopie, späte zusätzliche dist-Kopie, teilweise geschriebene APKs, gemeinsame tmpfs-Speichernutzung, Dateisystemaliasse, noch lebende oder wiederverwendete PIDs, veraltete Beobachtungen, veränderte Originalbindungen und erhaltene Import-/PCK-/Notice-/Logpräfixprüfungen.

Der ursprüngliche nicht-APK-Flutter-Durchleitungstest prüft weiterhin die unveränderten Argumente und den echten Fehlercode. Die jetzt zusätzlich überwachte APK-Durchleitung hat eigene gezielte Tests für die gleichen Argumente, unveränderte Fehlercodes und die Prüfung vor dem tatsächlichen Start. Der neue Code wurde nicht als Bestandteil der bereits gebauten 2110-APK ausgegeben.

Ziel der Übergabe ist ein unabhängiger Review dieses isolierten Kandidaten auf `fix/lumo-local-output-budget-20261130`. Ein Merge in den kanonischen Host, eine weitere Kompilierung oder eine Produktfreigabe erfolgen durch diesen Patch nicht automatisch.


Der unabhängige Review fand zusätzlich eine mögliche Neuzuordnung wiederverwendeter Prozess-IDs und den Verlust eines erst im letzten Sample beobachteten Budgetverstoßes. Der Kandidat bindet die Root-PID jetzt einmalig an ihre ursprüngliche Startzeit und legitimiert recycelte Root-/Kind-PIDs oder Sessionnummern nicht neu. Ein originaler Builderexit 0 bleibt als tatsächlicher Rückgabewert erhalten; bei gleichzeitig beobachtetem Budgetverstoß liefert der äußere Beobachter jedoch Exit 2 und einen Infrastrukturblock. Fünf gezielte Tests sichern diese beiden Fälle ab. Es gibt keinen Nachweis, dass einer dieser Fälle den historischen 2110-Abbruch verursachte.

Ein weiterer unabhängiger Reviewpunkt betraf gemeinsam genutzte Speicherseiten: Die Summe der Prozess-RSS darf nicht vollständig als bereits physisch belegter RAM angerechnet werden. Der Kandidat zieht deshalb standardmäßig null ab. Nur tatsächlich aus smaps_rollup gelesene private USS-Seiten (Private_Clean plus Private_Dirty), zusätzlich durch PSS und den gleichen RSS-Sample begrenzt, geben eine Gutschrift. PID/Startzeit wird vor und nach dem Lesen geprüft. Fehlende, gesperrte oder einer gewechselten Prozessidentität zugeordnete Beobachtungen erhalten null. Der gemessene RSS-Peak bleibt die konservative Forecastgrundlage. Sechs zusätzliche Tests prüfen gemeinsame Seiten, fehlende PSS/USS-Daten, gewechselte Identitäten und den Cleanup über den tatsächlichen Popen-Handle, falls /proc unmittelbar nach dem Start nicht lesbar ist.
