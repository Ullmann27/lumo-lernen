# Unabhängiger Integrationsreview: Continuity-PR573 und PR247

## Ergebnis und Umfang

Die exakt beauftragten Quellen sind als additive Verfahrens-/Git-Helferänderungen integrierbar. Im gelesenen Diff wurde keine Abschwächung eines bestehenden Source-, Build-, Policy-, Pin-, Signatur-, Paket- oder Release-Gates gefunden. Die vier Workflowänderungen ergänzen Tests und Triggerpfade. Es gibt keinen gefundenen P0/P1-Produktfehler innerhalb dieses Reviewumfangs.

Zwei Dokumentationskorrekturen gehören zur Integration: historische Angaben ausdrücklich als historische Checkpoints kennzeichnen; den aktuellen Masterauftrag mit Render als bevorzugtem Produktionsweg und dem vorhandenen alternativen Weg bei technischem Blocker als geltende Reihenfolge dokumentieren. Keinen alten Quellstand oder alten PCK durch die Übernahme der Dokumente erneut zum aktuellen Kandidaten erklären.

Dies ist eine unabhängige Quellen-/Helferprüfung. Keine neue Gesamtfreigabe, kein Produktionslauf, keine Synchronisierung zu GitLab und kein APK-/AAB-/PCK-/Gerätebeleg.

## Exakte geprüfte Identitäten

| Repository | PR | Commit | Tree | Vergleichsbasis |
| --- | --- | --- | --- | --- |
| Ullmann27/lumo-lernen | 573 | cd0f473ef172707299dfc5d5035892950e0bfe3f | caac23319df162a81aaacee700d7ee736adc799d | 2f8c667041303768eedf3cf308c98bc511a7101e |
| Ullmann27/lumo-godot | 247 | 6025663aac908667c3d4c58d0caf6af54eb5130e | eefa9da61f05600140c449936a819763eaa3f9dc | 9616e292c468cea6022351d0eae527248b30d3bf |

Die über die GitHub-API zurückgelesenen Commit-Compare-Antworten ergeben exakt 19 Hostpfade und 40 native Pfade. Beide Merge-Basen entsprechen den obigen Vergleichsbasen. Die Commit- und Tree-IDs wurden zusätzlich aus den Git-Commit-Objekten zurückgelesen. 31 vollständig materialisierte Textdateien wurden unabhängig gegen ihre zurückgelesenen Git-Blob-IDs geprüft. Die drei nativen komprimierten Evidenzdateien wurden nicht heruntergeladen oder als aktuell validiert.

Die acht gemeinsamen Helper-/README-/Testdateien sind zwischen Host und Native byte- und blobgleich. Die zuvor aktive native CLAUDE.md ist unverändert nach docs/history/CLAUDE_pre_continuity_20261130.md verschoben: beide Git-Blob-IDs sind 948e93a2b668350cd5e7700c79b4b53a4d929fa3, und beide unabhängig gelesenen Inhalte sind gleich.

## Gates und Werkzeuggrenzen

- Die vier CI-Diffs löschen keine Zeile. Bestehende Produkttests, Aufrufe der originalen nativen Jobausführung, Annahme-Collector und Aussagen über die begrenzte Aussagekraft der Helpertests bleiben erhalten.
- Keine Änderung an Host-/Godot-Produktcode, native Pin-/Buildrequest-Dateien, ci/dual-platform-policy.json, ci/dual_native, den bestehenden Produktionsskripten, Importern, Paket- oder Signaturprüfern.
- Der native Git-Transport behält den stärkeren Weg bei: sichtbare Ziel-Heads/Tags sichern, Bundle in einem leeren Bare-Repository wirklich rekonstruieren, Divergenz sperren, nur einen ausdrücklich erlaubten Integrationsref per regulärem Fast-Forward schreiben, anschließend zurücklesen. Neue lokale Paritätsprüfungen prüfen Identität vor und nach dem Vorgang.
- Der projektgebundene Handoff-Wrapper prüft Projekt, Quellcommit, Tree, Manifesthash und vollständige bzw. inkrementelle Voraussetzungen. Ein Import legt nur einen neuen Transferref an; vorhandene HEAD-, Index- und Worktree-Inhalte bleiben erhalten.
- Die neue README schließt den generischen Vendor-Sync ausdrücklich als LUMO-Synchronisierungsweg aus, weil ihm die vollständige Zielref-Sicherung fehlt. Stattdessen bleibt git_transport.py vorgeschrieben.
- Die Tools lesen ihren Projektvertrag aus config/dual-platform.json. Die neuen historischen lumo-continuity.json-Dateien werden von den gelesenen Helpern nicht als Build- oder Freigabevertrag ausgewertet.
- Der Git-Transport akzeptiert ausschließlich integration/lumo-*; der mitgelieferte Bundle-Helfer erlaubt ebenfalls keinen release/*-Zweig. Deshalb die neuen release/team-a-*-Zweige nicht blind an diese Werkzeuge übergeben. Schutzregeln nicht lockern. Für späteren Transport einen ausdrücklich autorisierten passenden Integrationsref am gleichen kanonischen Commit oder den vorhandenen regulären Git-/Reviewweg verwenden.

## Konkrete Dokumentationsstellen

1. Host docs/CONTINUITY_ZERO_STAND.md, Zeilen16–34, nennt 2f8/9616 eine gemeinsame Produktionsquelle und verlangt noch einen neuen Bau für2110. Host config/lumo-continuity.json, Zeile17, enthält apk_2110_proven=false. Native config/lumo-continuity.json, Zeilen30–34, nennt bereits apk_proven=true bei overall_builder_passed=false; sein Artefaktblock beschreibt eine spätere vollständige Paketstufe. Das sind zeitlich unterschiedliche historische Zwischenstände, keine widersprüchlichen aktuellen Testergebnisse dieses Reviews. Beide neuen Quellkandidaten und die inzwischen integrierten Änderungen sind davon unabhängig.
2. Native docs/CONTINUITY_ZERO_STAND.md, Zeilen189–203, beschreibt Render als zusätzlichen Kandidatenweg. Host CLAUDE.md und beide Continuity-Dokumente betonen die vorhandene lokale Produktion. Für diesen aktiven Auftrag hat Heinz ausdrücklich Render als bevorzugten Produktions-/Auslieferungsweg bestimmt; der vorhandene nachgewiesene Alternativweg gilt bei technischem Blocker. Dies in einem vorrangigen aktuellen Integrationshinweis klarstellen. Bestehende getrennte Produktprüfungen und Kosten-/Signaturgrenzen bleiben dabei erhalten.
3. Die datierten Fehlerregister und Aufgabenstände sind ebenfalls Beobachtungen ihrer Quellcommits. Sie ersetzen das fortlaufende aktuelle Release-Register nicht; neue Sitz-, Hub→World-, Policy-, Lern- und weitere Reparaturen nicht auf den dortigen älteren Zustand zurücksetzen.

## Sicherer Integrationsablauf

1. Im eigenen aktuellen Integrationszweig den vollständigen Ausgangscommit sichern und die beiden PR-Head-Identitäten vor Übernahme erneut lesen. Nur die geprüften exakten Heads integrieren; keine ganze alte Baumkopie auf den aktuellen Stand legen.
2. Native PR247 als normale Dreiwegzusammenführung auf den bereits erhaltenen Sitz-/Hub-Quellstand übernehmen. Seine Verfahrenspfade sind von den vier nativen Hub-Dateien und dem Sitzadapter getrennt. Bestehende native Source-/PCK-Gates bleiben unverändert; dies ist keine Freigabe zur Wiederverwendung des historischen9616-PCK für einen anderen vollständigen Quellstand.
3. Host PR573 normal auf den aktuellen gemeinsamen Hostzweig übernehmen. Den Zwei-Eltern-Requestfix-Merge und alle späteren Produktänderungen erhalten. AGENTS-/CLAUDE-/CI-Konflikte zeilenweise prüfen; neue Helpertests ergänzen, aktuelle Produktgates vollständig erhalten.
4. Alle acht Helperdateien samt ihren Tests gemeinsam übernehmen. Keine einzelne neue CI-Testreferenz ohne ihre benötigten Helper ausliefern.
5. Die beiden oben beschriebenen Dokumentationsklarstellungen hinzufügen; historische Rohbelege unverändert halten. Aktuelle Source-/Tree-Identitäten, Status und noch offene Gates im aktiven Release-Register führen.
6. Den resultierenden Diff und die tatsächlich relevanten Source-/Policy-/Workflowprüfungen des gemeinsamen Stands ausführen. Die hier bestandenen39 Helpertests können als unabhängige Vorprüfung dienen; sie sind keine Ausführung der vollständigen CI-Jobs. Ein späterer neuer nativer Kandidat und sein Hostpin erhalten ihre eigenen Source-, Export-, Paket-, Signatur- und Laufzeitbelege.

## Tatsächlich ausgeführt

Alle Aufrufe liefen in /tmp/lumo-release-a-20261130/games-agent/continuity-review/native. Die Testfixtures erzeugen ausschließlich temporäre lokale Git-Repositories; die gleiche Helperversion ist im Host-PR enthalten.

| Suite | Tatsächlicher Aufruf | Ergebnis |
| --- | --- | --- |
| Transport | python3 -m unittest discover -s tools/ci -p test_git_transport.py -v | 15 bestanden;1,132s;Exit0 |
| LUMO-Handoff | python3 -m unittest discover -s tools/ci -p test_local_first_handoff.py -v | 15 bestanden;1,241s;Exit0 |
| Vendor-Bridge | python3 -m unittest discover -s tools/ci/local_first_bridge -p test_git_bridge.py -v | 9 bestanden;0,731s;Exit0 |

Die Tests prüfen unter anderem echten Git-Fast-Forward, Divergenz, unveränderte Main-Refs, vollständige Bundle-Rekonstruktion, falsche Projekt-/Quellidentität, manipulierte Manifeste, Shallow-/Replace-/Graft-/Indexflags, unveränderte schmutzige Ziel-Worktrees und teilweise fehlschlagende lokale Zwei-Remote-Übertragung.

Keine Root-Datei geändert. Keine Remote-Mutation. Keine Git-Promisor-Downloads oder kompletten Checkouts. Kein Flutter-, Godot-, JVM-, Android- oder Produktionscompiler gestartet.

## Evidenz

- exact-source-review-inputs.json: vollständige59-Pfade-Inventare, exakte Commit-/Tree-/Blob-IDs und31 unabhängige Text-Blobprüfungen.
- independent-test-results.json: tatsächliche Befehle, Exitcodes, Dauer und Logpfade.
- transport-independent-tests.log, handoff-independent-tests.log, vendor-independent-tests.log: unveränderte Rohlogs.
- independent-review.json und independent-review.sha256: maschinenlesbarer Reviewumfang und SHA-256-Bindung.

Ein SHA-256-Manifest ist eine Inhaltsbindung, keine kryptografische persönliche Signatur.
