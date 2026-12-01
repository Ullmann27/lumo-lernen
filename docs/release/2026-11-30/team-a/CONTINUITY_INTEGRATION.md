# Aktuelle Continuity-Integration

Stand: 30. November 2026. **Quellen- und Helferintegration; keine APK-, AAB-,
Geräte-, Provider- oder Storefreigabe.**

## Übernommene Quelle

Host-PR573 am exakten Commit `cd0f473ef172707299dfc5d5035892950e0bfe3f`
(Tree `caac23319df162a81aaacee700d7ee736adc799d`) wurde als normale
Dreiwegzusammenführung auf den integrierten Produktstand
`f4e5fa752a4d7b5a203338e17d4aed5c56003ce7` übernommen. Seine 19 Pfade
betreffen Dokumentation, Git-Übergabehelfer, deren Tests und additive
Workflowprüfungen. Es gab keinen Mergekonflikt. Der gemeinsame frühere
Quellpunkt bleibt erhalten; die beiden Quellen werden mit zwei Eltern in der
kanonischen Git-Historie verbunden.

Die unabhängige Vorprüfung bindet auch Native-PR247
`6025663aac908667c3d4c58d0caf6af54eb5130e`. Diese native Zusammenführung
erfolgt separat in PR251 auf dem erhaltenen Sitz-/Hub-Stand. Sie wird nicht
durch eine Änderung des Hostpins oder die Wiederverwendung des historischen
PCK als erledigt ausgegeben. Der Hostpin bleibt bis zum vollständigen neuen
nativen Produktionsnachweis unverändert.

## Historische Belege richtig einordnen

`config/lumo-continuity.json`, `docs/CONTINUITY_ZERO_STAND.md` und die
datierten Fehlerregister bleiben unveränderte historische Zwischenstände.
Der frühere Hostwert `apk_2110_proven=false` und der spätere native
Paketnachweis beschreiben unterschiedliche Beobachtungszeitpunkte. Die
ursprüngliche 2110-APK wurde später nach einem fehlgeschlagenen Gesamtbau aus
Originalbytes wiedergewonnen und geprüft; die ursprünglichen Berichte lassen
Geräte- und Releasefreigabe offen. Diese alte APK enthält keine der neuen
integrierten Lern-, Sicherheits- oder World-Änderungen.

Der aktuelle Arbeitsstand steht in [HANDOFF.md](HANDOFF.md),
[TASKS.md](TASKS.md) und [EVIDENCE.md](EVIDENCE.md). Historische Texte dürfen
weder einen neueren Quellstand zurücksetzen noch einen offenen Test als
bestanden erscheinen lassen.

## Produktion und Git-Transport

Heinz' aktueller Masterauftrag bestimmt **Render als bevorzugten Produktions-
und Auslieferungsweg**. Bei konkret nachgewiesenem technischem Blocker gilt
der vorhandene erfolgreiche Alternativweg. Die bestehenden Produzenten und
Prüfer werden weiterverwendet; kein konkurrierender Bauweg, kein neuer
Produktionsschlüssel und keine kostenpflichtige Infrastrukturänderung werden
durch diese Integration eingeführt. Die beobachtete Render-Kontingentgrenze
und die aktuelle lokale Compiler-/Speichergrenze sind getrennte Hindernisse.

`git_transport.py` erlaubt ausschließlich `integration/lumo-*`-Refs.
Der Bundle-Export erlaubt weitere geschützte Präfixe; sein Sync bleibt auf
Integrationsrefs begrenzt. `release/team-a-*` wird von diesen Wegen nicht
akzeptiert. Ihre Branchschutzgrenzen bleiben unverändert. Eine spätere konkrete Übertragung
braucht einen zulässigen ausdrücklich autorisierten Integrationsref am
identischen kanonischen Commit oder den vorhandenen regulären Git-/Reviewweg.
Ein lokaler Helfertest stellt keine echte GitLab-Synchronisierung dar.

## Prüfbelege

[evidence/continuity/](evidence/continuity/) enthält die unabhängigen
Originalvergleiche, 31 vollständige Text-Blobprüfungen und 39 tatsächlich
ausgeführte lokale Git-Helfertests. Der zusätzliche Lauf auf der integrierten
Hostquelle wird dort separat gebunden. Die acht gemeinsamen Helferdateien
stimmen zwischen den beiden geprüften PRs überein. Produktdateien, Quellpins,
Signatur-/Paketprüfer und die bestehenden Freigabeverträge werden durch diese
Übernahme nicht abgeschwächt.

Offen bleiben insbesondere die erfolgreiche integrierte Flutter-Abnahme,
vollständige native Quelle samt neuem PCK, neue versionsgebundene APK/AAB,
Produktionssignierung, echte Android-/16K-/Upgrade-/Offline-/Foldable-Prüfungen,
GitLab-Identität und Providerprüfung sowie vollständige Rechte- und
Storeunterlagen. Drei abschließende Gesamtprüfungen haben noch nicht begonnen.
