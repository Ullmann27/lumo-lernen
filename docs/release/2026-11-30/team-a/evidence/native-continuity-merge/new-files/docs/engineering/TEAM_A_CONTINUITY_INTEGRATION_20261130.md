# Team A: nativer Integrationscheckpoint vom 30. November 2026

Dieser Quellcheckpoint führt den gesicherten Sitz-/Hub-Stand
54b775611e300e3b07b62a0815da434aa6c0aff0 mit dem geprüften Verfahrensstand aus
PR247, 6025663aac908667c3d4c58d0caf6af54eb5130e, zusammen. Die bestehenden
Sitz- und Hub-Produktänderungen bleiben unverändert erhalten. Der passende
Flutter-/Android-Host ist weiterhin erforderlich.

## Historische Angaben und aktueller Status

Die Dateien [CONTINUITY_ZERO_STAND.md](../CONTINUITY_ZERO_STAND.md),
[config/lumo-continuity.json](../../config/lumo-continuity.json) und das datierte
[Mängelregister](../quality/lumo-defects-20261130.json) beschreiben ihre dort
gebundenen früheren Commit- und Artefaktstände. Ihre Statuswerte sind keine
jetzige Produktfreigabe. Frühere 2110-, PCK-, Geräte- oder Testangaben dürfen
nicht auf diesen gemeinsamen Quellstand übertragen werden. Die Originalbelege
bleiben unverändert; aktuelle Arbeit und offene Gates gehören in das aktuelle
Release-Register. Neue Kandidaten benötigen ihre eigene vollständige
Source-/Tree-, Ressourcen-, PCK-/Paket- und Testbindung.

## Geltende Produktionsreihenfolge

Für den aktiven Masterauftrag ist Render der bevorzugte externe Produktions-
und Auslieferungsweg. Bei einem technischen Blocker wird der bereits
nachgewiesene vorhandene Alternativweg verwendet. Bestehende Produzenten,
verifizierte Werkzeuge und gültige laufende Builds weiterverwenden. Vorhandene
Qualitäts-, Anbieter-, Kosten-, Ressourcen- und Signaturgrenzen bleiben erhalten;
dieser Hinweis aktiviert keinen Dienst und erteilt keine öffentliche Freigabe.

## Git-Helfer und Zweiggrenzen

Alle acht gemeinsamen Helper-/README-/Testdateien aus PR247 werden gemeinsam
übernommen. git_transport.py akzeptiert weiterhin ausschließlich
integration/lumo-*; auch der beigefügte Bundle-Helfer unterstützt keinen
release/*-Quellzweig. Diese Schutzregeln bleiben unverändert. Für einen späteren
Transport einen ausdrücklich autorisierten passenden Integrationsref am selben
kanonischen Commit oder den vorhandenen regulären Git-/Reviewweg verwenden.
Kein Force-Push, Main-Update, Mirror oder Überschreiben paralleler Arbeit.

## Nachweise und noch offene Abnahme

Die unveränderten Helperdateien aus 6025663 wurden unabhängig in temporären
lokalen Git-Repositories geprüft: 15 Transport-, 15 Handoff- und 9 Vendor-Tests
bestanden, insgesamt 39 ohne Skip. [Testbindung und Rohlogs](../evidence/team-a-continuity-integration-20261130/independent-git-helper-tests.json)
dokumentieren den tatsächlichen engen Umfang. Die vorhandenen
[Hub-Nachweise](HUB_WORLD_HANDOFF_20261130.md) und
[Sitz-Nachweise](KART_SEATED_ROOT_BINDING.md) bleiben separat erhalten.

Damit sind weder die vollständigen nativen Prüfungen, die Anbieterabnahme,
ein neuer PCK-/Android-Bau noch Geräte-, Grafik- oder Storefreigaben bestanden.
Dieser Merge ändert keinen Hostpin und erzeugt kein neues Veröffentlichungspaket.
