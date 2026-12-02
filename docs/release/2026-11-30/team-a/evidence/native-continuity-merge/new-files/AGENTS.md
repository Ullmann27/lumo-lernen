# Repository instructions

## Aktueller Integrationshinweis: Team A

Vor der Fortsetzung den [aktuellen Integrationshinweis](docs/engineering/TEAM_A_CONTINUITY_INTEGRATION_20261130.md) lesen. Er ordnet die historischen Continuity-Statuswerte ein und hält die für diesen Auftrag geltende Produktionsreihenfolge fest. Bestehende Qualitäts- und Veröffentlichungsschranken bleiben erhalten.

## Continuity und Local-First: verbindliche Fortsetzung

Vor Änderungen `docs/CONTINUITY_ZERO_STAND.md`, `config/lumo-continuity.json` und
`docs/quality/lumo-defects-20261130.json` lesen. Ihre Commit- und Testergebnisse
sind datierte Kontrollpunkte; aktuelle Remote-Identitäten vor Integration erneut
lesen. Ein installierbarer Zwischenkandidat schließt den Auftrag nicht ab.

Den vorhandenen lokalen Produktionsweg und laufende gültige Builds erhalten.
GitHub bleibt die veröffentlichte Quellautorität. Regulärer Git-Transport mit
`tools/ci/git_transport.py --local-repository ...` kann lokalen Checkout und
beide Remote-Commits vergleichen. Der Host `Ullmann27/lumo-lernen` gehört zu
GitLab-Projekt 88341389, die native Laufzeit zu 88341388 beziehungsweise 89650561.
Keine dateiweise API-Kopie als identischen Originalcommit ausweisen.

Für private Git-Bundles das projektgebundene `tools/ci/local_first_handoff.py`
verwenden; der unveränderte beigefügte Fallback liegt unter
`tools/ci/local_first_bridge/`. Shallow-Historie bleibt ein Backupblocker.
Git-Bundles schließen LFS-Inhalte, unversionierte Ressourcen, Toolchains und
Signaturmaterial nicht automatisch ein. Keine Löschfreigabe aus einem Bundle
ableiten. Vollständige Blobdaten statt gekürzter Werkzeugausgaben bearbeiten.

KI-Aufträge erhalten ID, Projekt, Ausgangscommit, erlaubte Pfade, Abhängigkeiten,
eigenen Zweig, Pflichtprüfungen und überprüfbaren Rückgabestand. Schwere Engine-,
Blender- und Gradle-Prozesse anhand tatsächlicher Ressourcen koordinieren.
APK-PCK-Hash und Signatur am fertigen Artefakt prüfen. Keine kostenpflichtigen
Dienste, neuen Produktionsschlüssel oder vorzeitigen Nullstand-Freigaben.
Bestehende strengere Produkt- und Veröffentlichungsschranken gelten unverändert.

## Verbindlicher Entwicklungs- und Prüfstandard

GitHub `Ullmann27/lumo-godot` führt die Entwicklung. GitLab ist eine zusätzliche unabhängige Prüf- und Build-Umgebung. Die dort entdeckten bestätigten Produktkorrekturen werden geprüft nach GitHub zurückgeführt; GitLab ersetzt den GitHub-Quellstand nicht.

Vor Arbeiten aktuelle Remote-Zweige, Commit-SHAs, Ressourcen und laufende Arbeiten vergleichen. Existierende Repositories und Zweige bleiben erhalten. Kein Force-Push, keine Neuinitialisierung, keine Löschung und kein Überschreiben fremder Arbeit. Änderungen in einem neuen Integrationszweig beginnen. Produktives `main` darf nur über geprüfte Pull Requests geändert werden. Den tatsächlichen Anbieterschutz vor einer Integration prüfen; diese Anweisung ist kein Beleg für aktivierte Repository-Einstellungen.

## Gleicher überprüfter Inhalt auf beiden Plattformen

1. Quellen, Assets, LFS-Inhalte, Importprofile, Abhängigkeiten und Engine-Version am vollständigen GitHub-Commit prüfen.
2. Die vollständigen nativen Prüfungen auf GitHub tatsächlich ausführen. Ein Billing-/Runner-/Berechtigungsfehler ist ein Infrastrukturblocker, niemals ein bestandenes Produktgate.
3. Exakt denselben Git-Commit samt Tree, Assets und Abhängigkeiten verlustfrei nach GitLab übertragen. Keine Änderung zwischen erster und zweiter Abnahme. Kein Zurücksetzen auf einen älteren Pin.
4. Auf GitLab aus frischem Checkout ohne übernommene `.godot`-Importcaches unabhängig erneut prüfen. Abweichungen durch Engine, Renderer, Betriebssystempakete oder Importbedingungen gesondert dokumentieren.
5. Jede Produktkorrektur erzeugt einen neuen führenden GitHub-Commit und erfordert beide Prüfungen erneut. Isolierte Teilprüfungen ergeben keine Gesamtfreigabe.

Diagnoseläufe sind auch bei einem blockierten ersten Anbieter sinnvoll, ergeben dann aber keine doppelte Abnahme. Keine kostenpflichtigen Dienste, zusätzlichen Abonnements oder Änderungen an Abrechnung/Kontorechten ohne gesonderten Auftrag.

## Umfang und Auslieferung

Der Pflichtumfang steht in `ci/dual-platform-policy.json`. Er umfasst 24 Fahrzeuge mit Material-/LOD-/Kontaktprüfungen, alle 20 Strecken einschließlich Apex und Tiefenrausch, Fahrphysik, Gegner, 24 Motorstimmen, Schaltgeräusche, Musik, Menü/Vorspann, World/Bauwelt/Lernmodule sowie gemeinsame Profile, Spielstände, Belohnungen und Rekorde. Bestehende Freigabekriterien dürfen nicht reduziert werden, um einen grünen Status zu erzeugen. Journal und Schreibtrainer werden modular angebunden und nicht nebenbei ersetzt.

Ein exportierbarer PCK bekommt die vollständige native Quell-SHA und eine aus seinen tatsächlichen Bytes berechnete SHA256. Vor Übergabe zur Android-Auslieferung muss `tools/verify_dual_platform_provenance.py verify` beide vollständigen Anbieterbelege einschließlich Live-Laufstatus, Quellen-/Ressourcen-/Abhängigkeitsidentität und PCK prüfen. Ein Host-APK muss zusätzlich seine tatsächliche Signatur und den vereinbarten Zertifikatsfingerprint nachweisen. Ein Hash oder erfolgreicher Export allein ist keine Laufzeitabnahme.

Der LUMO-Lernen-Host erhält einen maschinenlesbaren Übergabebeleg mit Commit, PCK-Hash, beiden Anbieterläufen und verbleibenden Grenzen. Build und interne Testkandidaten dürfen vor der Gesamtfreigabe entstehen, müssen aber als ungeprüft/unvollständig gekennzeichnet bleiben; keine Auslieferungs- oder Veröffentlichungsfreigabe daraus ableiten.

Details: `docs/DUAL_PLATFORM_STANDARD.md`.

## Gemeinsame Cloud-Entwicklung und portable APK-Produktion

Der Architektur-Einstieg ist `ARCHITEKTUR_INDEX.md`; die ausführbare Plattformstrategie steht in `docs/CLOUD_DEVELOPMENT_AND_APK.md`. Dieser Arbeitsumfang gehört ausschließlich zu `Ullmann27/lumo-godot` und dem zugehörigen Host `Ullmann27/lumo-lernen`. Keine Dateien, Modelle, Zugangsdaten oder Signaturschlüssel anderer Projekte übernehmen.

`integration/lumo-geometry-cloud-20261130` führt den aktuellen Konsolidierungsauftrag fort. Auftragsspezifische Zweige basieren auf einem vorab gelesenen vollständigen GitHub-Commit; parallele Integrationen bleiben erhalten. Der Hostpin darf erst nach tatsächlicher Übernahme des neuen nativen Commits aktualisiert werden. Ein API-Dateiport nach GitLab hat eine eigene Ausführungs-SHA und darf niemals als identischer Produktcommit bezeichnet werden.

`tools/ci/git_transport.py` synchronisiert einen expliziten Integrationszweig über reguläres Git. Vor dem einzigen Fast-Forward-Push sichert und verifiziert es alle sichtbaren GitLab-Heads und Tags als Git-Bundle. Bestehende abweichende Zweige blockieren den Push. Das Git-Bundle deckt keine externen Archive oder LFS-Daten ab und erteilt keine Löschfreigabe. Keine bidirektionalen Spiegel oder automatischen Rückschreibschleifen einrichten.

GitHub ist die erste Qualitätsinstanz, GitLab die unabhängige zweite. Render und eine geeignete lokale oder Cloud-Linux-Umgebung dürfen zusätzlich unverändert gebundene Testkandidaten erzeugen. Dafür denselben Kandidatenadapter unter `tools/cloud/` und anschließend den vorhandenen Hostbauer `scripts/build_unified_apk.sh` verwenden. Bestehende vollständige Qualitäts- und Signaturprüfungen bleiben verbindlich. Ein ausgefallener Runner erlaubt keine Umdeutung eines Produktfehlers zu einem Infrastrukturproblem.

Vor Cloud-Ausführung tatsächliche Ressourcen, Kontingente und Kostenbegrenzung prüfen. Ein kostenloser Dienst ist kein Nachweis kostenloser unbeschränkter Buildzeit. Keine bezahlten Render-Workflows, neuen Server oder kostenpflichtigen KI-Aufrufe starten. Der vorhandene LUMO-AI-Proxy ist kein APK-Bauer und wird nicht dafür umgewidmet. Claude Code oder andere Entwicklungs-KIs können die identischen Git-/CLI-Einstiege in einer bereits verfügbaren Umgebung nutzen; eine Dokumentation allein bedeutet keine hergestellte Verbindung.

Die Hauptzweig-Regeln stehen in `ci/github-repository-rules.json`. `tools/ci/repository_rules.py` prüft sie standardmäßig lesend und kann mit bereits autorisierten Administrationsrechten fehlende Regeln ergänzen. Abweichende vorhandene Regeln werden nicht ersetzt. Der Required Check `acceptance-gate` muss auch bei übersprungenen oder fehlgeschlagenen Vorgängern tatsächlich fehlschlagen; ein Kandidatenjob darf diesen Kontext nicht bedienen.

Die Freigabe umfasst die unveränderte Geometrieprüfung aller 24 Designs × 3 LODs × 9 Posen mit sämtlichen Original-Fahrerdreiecken. Bestandene Kontaktprüfungen ersetzen keine bestandenen Karosserie- und Schweifprüfungen. Ein Kandidaten-GLB erhält Herkunfts-, Generator-, Topologie-, Material- und Geometriebelege, bevor Produktionsressourcen ersetzt werden. Zusätzlich Architektur, kritische Fehleranalyse und Integration getrennt prüfen und danach drei vollständige Kontrolldurchgänge am gemeinsamen Quellstand dokumentieren. Nicht ausführbare Punkte bleiben offen; daraus keinen Nullstand ableiten.

Für jede APK den tatsächlichen Hostcommit, nativen Commit, PCK-Hash, ARM64-Inhalt, Paketkennung, Versions-/Buildnummer, bisherigen Signierer und die Bytes der APK nachweisen. Installierbarkeit, Start, Kernfunktionen und Spielstanderhalt benötigen eigene Belege. Die bisherige autorisierte Signaturidentität bleibt erhalten. Ein fertig erzeugter, entsprechend gekennzeichneter Testkandidat darf auf ausdrücklichen Nutzerauftrag herunterladbar bereitgestellt werden; eine vollständige Produktfreigabe folgt daraus nicht.


## Zusätzlicher Quellen-Vorabcheck

Die technische Ergänzung steht in `docs/engineering/SOURCE_PROVENANCE_CHECKS.md`; die Repository-Zuordnung in `config/dual-platform.json`. `tools/ci/source_parity.py` muss seine begrenzte Prüftiefe ausdrücklich ausweisen. Seine Metadatenquittung und lokalen Negativtests ersetzen weder den bestehenden Vertrag `game.dual-ci-provenance/v1` noch die Pflichtprüfungen und die endgültige Provider-/Artefaktabnahme. Vor einer Änderung aktuelle parallele Integrationszweige erneut lesen und erhalten.

## Positionsgetreue Geometrieaufnahme

Die quantitative Prüfung der tatsächlich sichtbaren Karosserieflächen verwendet `scripts/tests/helpers/kart_visible_mesh_probe.gd`: ursprüngliche Rendervertices und Indices jeder Oberfläche, einschließlich aller ursprünglichen Dreiecke. `Mesh.get_faces()` erzeugt in der gebundenen Godot-Version gerundete TriangleMesh-Hilfsdaten und darf diese Aufnahme nicht ersetzen. Die 16 echten Engine-Regressionsprüfungen laufen im bestehenden Fleet-Gate vor den Fahrzeugprüfungen. Der strenge BVH-/Komponentenprüfer bleibt unverändert. Ein geometrisch bestandener Modellversuch benötigt zusätzlich eine bestandene visuelle Prüfung und einen tatsächlichen Produktionsanschluss. Der bisherige V2-Kupferpfeil ist trotz 27 bestandener Geometriesamples wegen sichtbarer Sitz-/Haubenverluste nicht zur Produktion zugelassen.
