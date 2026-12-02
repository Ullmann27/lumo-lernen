# LUMO: Architektur und Produktion

## Quellen und gemeinsame Laufzeit

| Verantwortung | Verbindlicher Einstieg |
| --- | --- |
| Native Spiele, Godot-Laufzeit, Modelle, Audio | `Ullmann27/lumo-godot`; `project.godot`, `scripts/`, `scenes/`, `assets/` |
| Flutter-/Android-Host, gemeinsame Profile, Signierung und APK | `Ullmann27/lumo-lernen`; vorhandener `scripts/build_unified_apk.sh` |
| Unabhängige native Prüfung | GitLab-Projekte `88341388` und `89650561`; `.gitlab-ci.yml` |
| Vollständiger Pflichtumfang | `ci/dual-platform-policy.json`, `ci/dual_native/plan.json` |
| Plattformübergreifender Ablauf | [CLOUD_DEVELOPMENT_AND_APK.md](docs/CLOUD_DEVELOPMENT_AND_APK.md) |
| Quellen- und Freigabevertrag | [DUAL_PLATFORM_STANDARD.md](docs/DUAL_PLATFORM_STANDARD.md) |
| Fortsetzung, lokale Produktion und KI-Übergabe | [CONTINUITY_ZERO_STAND.md](docs/CONTINUITY_ZERO_STAND.md) |
| Quell- und Artefaktkontrollpunkte | [lumo-continuity.json](config/lumo-continuity.json) |
| Offene Produktfehler und Nachweisblockaden | [Mängelregister](docs/quality/lumo-defects-20261130.json) |
| Historische Konsolidierung und belegte Grenzen | [REPOSITORY_CONSOLIDATION_20261130.md](docs/REPOSITORY_CONSOLIDATION_20261130.md) |

## Ein Produktionssystem mit mehreren Ausführungsorten

GitHub führt den Quellstand. Regulärer Git-Transport erhält seine Commitidentität auf GitLab. `ci/dual_native/` führt die ursprünglichen vollständigen nativen Prüfungen aus; die abschließende Anbieter-/Artefaktabnahme bleibt bei `tools/verify_dual_platform_provenance.py`. `tools/cloud/lumo_candidate.py` ruft für einen Testkandidaten denselben vorhandenen Export-/Bootpfad auf und meldet fehlende Pflichtnachweise ausdrücklich. Der Host verwendet weiterhin seinen bestehenden APK-Bauer und Signaturprüfer.

`render.yaml` beschreibt ausschließlich einen separaten nativen Kandidatendienst. Eine eingecheckte Blueprint-Datei aktiviert keinen Dienst und belegt keine verfügbaren kostenlosen Minuten. Der bereits vorhandene AI-Proxy und der eigenständige Kart-Onlinedienst behalten ihre bisherigen Aufgaben.

## Schutz und Nachweise

`tools/ci/git_transport.py` erhält Original-Git-Objekte, sichert Zielreferenzen und verweigert divergierende Updates. `tools/ci/repository_rules.py` ergänzt ausschließlich die dokumentierten GitHub-Regeln, sofern ein bereits autorisierter Zugang die nötigen Administrationsrechte besitzt. Beide Werkzeuge haben echte Negativtests und melden eine fehlende Verbindung als offene Blockade.

Der Stand der aktuellen Untersuchung liegt unter `docs/evidence/cloud-development-20261130/`. Der vollständige geometrische Ausgangsbefund bleibt unter `docs/evidence/kart-driver-clearance-20261130/` erhalten. Historische Prüfergebnisse gehören zu ihren ursprünglichen Quellständen; sie zertifizieren keine späteren Änderungen.
