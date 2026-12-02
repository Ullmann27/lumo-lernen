# Zusätzliche Quellenprüfung für GitHub und GitLab

Stand: 30.11.2026. Technischer Zusatz zum bestehenden [verbindlichen Entwicklungsstandard](../../docs/DUAL_PLATFORM_RELEASE_STANDARD.md). Der gemeinsame Vertrag `game.dual-ci-provenance/v1` und die Prüfvorgabe `game.dual-ci-policy/v1` bleiben maßgeblich. Diese Quellenquittung ist ein Vorabnachweis mit anderem, ausdrücklich begrenztem Umfang. Sie ist kein vollständiger Provider-, Produkt-, PCK- oder APK-Freigabebeleg.

## Ausführbare Quellenprüfung

`tools/ci/source_parity.py` arbeitet lesend. Es prüft den Checkout gegen einen
vollständigen erwarteten GitHub-Commit und dessen Root-Tree. Mit `--verify-github`
wird die Commit-/Tree-Zuordnung unabhängig von der öffentlichen GitHub-API gelesen.
Unverifizierte lokale Aufzeichnungen können keine plattformübergreifende
Gleichheitsprüfung bestehen.

Die GitHub-Datei `.github/workflows/dual-platform-provenance.yml` führt die
Negativtests und eine bewusst begrenzte Prüfung mit `--metadata-only` aus.
Das Artefakt trägt `scope: git_source_metadata`, `game_tests_accepted: false`
und `apk_accepted: false`. Es belegt keine heruntergeladenen LFS- oder
externen Modellbytes und ersetzt keinen bestehenden Buildjob.

Die Datei `.gitlab/ci/dual-platform-provenance.yml` ist ein ergänzender
`.pre`-Job für die vorhandene GitLab-Pipeline. Den Include in der bestehenden
GitLab-Konfiguration ergänzen und deren Workflow-Regeln, Jobs und Abhängigkeiten
erhalten. Falls die führende GitHub-Revision noch keine GitLab-Konfiguration
besitzt, zuerst die vorhandene GitLab-CI über den Rückführungs-PR bewahren;
keine allein grün werdende Ersatzpipeline einsetzen. Der Include allein
ändert keine DAG-Abhängigkeiten bereits bestehender Jobs mit `needs`.
Die verantwortliche Integrationsänderung bindet die Prüfung ausdrücklich an die
vorhandenen nachgelagerten Build-/Freigabejobs.

Die endgültige Freigabe erwartet, dass `CI_COMMIT_SHA` als derselbe kanonische
Commit auf GitHub existiert. Ein noch nicht zurückgeführter GitLab-Migrations-
oder Reparaturcommit erfüllt diese gemeinsame Commit-Provenienz nicht.
Für einen ausdrücklich gekennzeichneten Diagnosebau kann der vorhandene
`checkout_canonical.py` zuerst die originalen GitHub-Gitobjekte des exakt
gebundenen Produktcommits auschecken. Der Quellenprüfer verifiziert danach
diesen tatsächlich vorhandenen HEAD gegen GitHub. Das zusätzliche
`SOURCE-CHECKOUT.json` dokumentiert den anderen Konfigurationscommit,
Pipeline, Job und Tree. Es handelt sich um eine echte Checkout-Prüfung,
nicht um eine Umbenennung des GitLab-Commits. Der strenge abschließende
Providerprüfer bleibt für solche A/B-Läufe gesperrt, bis die originale
Revision im GitLab-Remote synchronisiert und dort erneut geprüft wurde.

## Vollständig materialisierte Build-Eingänge

Vor der gemeinsamen Build-Abnahme den Prüfer **ohne** `--metadata-only`
ausführen. Zusätzlich `--resources` mit einer vom bestehenden Materialisierer
erzeugten JSON-Quittung übergeben. Die Quittung muss enthalten:

- `schema_version: 1`, `source_commit` und `source_tree` der tatsächlich geprüften Revision.
- `coverage: all_build_required_external_inputs`.
- `files`: alle benötigten externen Eingänge mit kanonischem relativem `path`,
  vollständigem `sha256` und exakter `bytes`-Zahl.
- Nur wenn tatsächlich keine externen Eingänge existieren:
  eine leere Dateiliste und ausdrücklich `no_external_inputs: true`.

Die Vollständigkeit dieser Liste bleibt an den vorhandenen Ressourceninventaren,
Lockdateien und Paket-/Laufzeittests zu prüfen. Der Quellenprüfer kann nicht
unbekannte Laufzeitabhängigkeiten aus einer unvollständigen Liste erschließen.
Er liest jede deklarierte Datei vollständig zurück, lehnt fehlende, abweichende,
doppelte und aus dem Checkout herausführende Pfade ab und prüft zusätzlich
sämtliche materialisierten Gitblobs, LFS-Nutzdaten und rekursiven Submodule.

Die GitHub-Quittung wird in der GitLab-Ausführung mit `--compare` eingelesen.
Nur gleiche Commit-/Tree-Identität, Dateibauminventur, Abhängigkeitseingänge und
tatsächliche Ressourcen-, LFS- und Submodulwerte ergeben einen erfolgreichen
Vergleich. Reine Metadatenquittungen werden für diese vollständige Prüfung
abgewiesen. Die eigentlichen Spiel-, Signatur- und Gerätegates bleiben darüber
hinaus erforderlich.

## Einbindung im vorhandenen Projekt

Der vorhandene `.gitlab-ci.yml`-Einstieg erhält den zusätzlichen Include und eine ausdrückliche Abhängigkeit des vorhandenen `lumo-host`-Triggers von `dual-platform-source-provenance`. Bestehende Workflow-Regeln, Branchbegrenzung, Sperre über die vollständige nachgelagerte Pipeline, Jobs, Prüfschwellen, Versionsidentität und nativer Pin bleiben erhalten. Die bestehende Pipeline wird weiterhin nur unter ihren bisherigen Regeln gestartet; ein GitHub-PR allein belegt keinen GitLab-Lauf.

Die GitLab-Rückführung aus PR #562 und der verbindliche Entwicklungsstandard aus PR #561 bleiben nachvollziehbar enthalten. Die gemeinsame Android-/Native-Abnahme erfolgt weiterhin im laufenden Produktintegrationsprozess.

Die gespeicherten 24 lokalen Negativtests betreffen ausschließlich den zusätzlichen Quellenprüfer. Sie bescheinigen keine neue Spielprüfung oder APK. Ein fehlender Runner oder Providerzugriff bleibt als tatsächlicher Infrastrukturblocker offen.
