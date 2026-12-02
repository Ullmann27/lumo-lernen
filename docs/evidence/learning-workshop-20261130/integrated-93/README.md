# Lernwerkstatt: integrierte 93 Guides, noch keine APK-Freigabe

Basis: LUMO Lernen `2f8c667041303768eedf3cf308c98bc511a7101e`.
Der neue Commit setzt auf dem Review-Checkpoint `e46d3beec94a2fd3b1335cac8adb4767afd58047` auf und erhält dessen komplette Nachweise und Tests.

## Implementierung

Die ursprünglichen 40 Guides sind einschließlich ursprünglicher Fragen, Antworten und Hauptschritte erhalten. Der bestehende Stellenwert-Guide bindet die ursprüngliche interaktive Zehnerwerkstatt ein; ihre Rückmeldungen bleiben lokal, ohne Belohnungen oder Profilfortschritt zu schreiben. Neue alternative Erklärwege und ausdrücklich formulierte Fehlerhinweise sind an die vorhandene Guide-Oberfläche angeschlossen. Die 53 zusätzlichen Mathematik-Guides sind über eine eigene Partdatei tatsächlich mit dem Katalog verbunden. Verteilung der nun 93 Guides: 27 / 23 / 20 / 23 für Klasse 1–4.

Alle 65 aktuellen Mathematikthemen des ausführbaren Anwendungskatalogs besitzen damit eine Erklärung. Das ist keine vollständige fachliche Lehrplanabnahme: 145 der insgesamt 238 jahrgangs- und fachspezifischen Themenkombinationen haben weiterhin keinen eigenen Guide. Die neuen Texte sind keine 53 neuen interaktiven 3D-Modelle. Die bestehenden 60 Projekte und 20 direkten Lernmodule bleiben erhalten.

## Tatsächlich ausgeführt

Der unveränderte ursprüngliche Antwortvergleich wurde gegen alle 40 Original-Guides geprüft; die neue Dart-Partdatei wurde wirklich kompiliert und auf erreichbare Katalogeinträge geprüft. Der Lauf endete mit 3.492 bestandenen Prüfbedingungen und null Fehlern (Exit 0, 1,912 Sekunden, 256.952 KiB höchster Kindprozess-RSS). Alle 51 gebundenen Quelldateien wurden vor und nach dem Lauf hashgleich geprüft. Der strukturierte verfasste Inhalt wurde vollständig gegen die kompilierten neuen Guides verglichen. Die mathematische Inhaltsprüfung und ihre Aussagegrenzen sind separat im v2-Bericht enthalten.

`candidate_commit: null` im Rohbeleg ist beabsichtigt: Der Lauf erfolgte vor diesem Sicherungscommit gegen die exakt gehashten lokalen Quellen. Er wird nicht nachträglich als Lauf eines damals noch nicht vorhandenen Commits ausgegeben.

## Noch offen

Die beigefügten Flutter-Widgettests sind vorbereitet, hier aber noch nicht ausgeführt. Profilwechsel, Interaktion, kleine Displays und große Schrift werden damit erst im nächsten Lauf geprüft. APK 2110 enthält diese Änderungen nicht. Es gibt keine Behauptung einer Android-Geräteprüfung, einer vollständigen Lehrplanabdeckung, einer plattformübergreifenden Gesamtfreigabe oder eines Nullstands.
