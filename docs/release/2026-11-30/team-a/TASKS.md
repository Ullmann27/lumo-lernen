# Team A release work register

Working status, 30 November 2026. This is not a complete product audit yet.

| ID | Priority | Finding / task | Status and next evidence |
| --- | --- | --- | --- |
| A-001 | P1 | Native full reset misses newer run/skypost/chess/cards/settlement/first-run/star/ghost saves | Source fix integrated; identical 11-case regression: original 7 failures, fix 0. Combined reset/backup/API36 compile: 26 passed, no skips. Final APK/runtime still pending |
| A-002 | P1 | Play builder lacks proven BOT/analytics environment and verified native-candidate reuse | Source implemented and independently reviewed; integrated 24 builder + 10 measurement + 29 unchanged importer tests pass. Both input/output path defects reproduced and repaired. Actual AAB build remains open |
| A-003 | P0 release gate | Actual Play compressed device download size absent | Strict existing-APKS measurement helper implemented/tested; no actual release APKS or executable bundletool CLI available in this runtime. No size estimate claimed |
| A-004 | P1 | Native seated driver celebration moves root out of bound seat | PR248 independently reproduced with actual 4.6.3 and original GLB: original 63 checks/6 failures, corrected 63/63; identical-import crosscheck also 63/63. Pin/PCK/vehicles/Android integration pending |
| A-005 | P1 | Exact 2110 host/native commits unavailable in connected GitLab projects | Direct get_commit returned 404; Git transport credentials unavailable locally; exact synchronization pending |
| A-006 | P0 release gate | Intended Play upload signing unavailable in this execution environment | Original signing preflight fails on four missing LUMO_PLAY_* inputs; existing global signing status unknown |
| A-007 | P0 release gate | Final APK/AAB-derived Android installation, update, offline, fold and 16K runtime tests | Not executed; local emulator/AVD/KVM unavailable at initial inspection |
| A-008 | P1 | Relevant open PRs remain separate | PR575 prerequisite merged without conflicts and source-bound; new Flutter rerun blocked before launch by shared RAM. Other deltas remain scoped separately |
| A-009 | P0 release gate | Complete integrated source and final package with Team B work | PR578 observed at 8046097 on PR575; handoff still in progress. Re-read frozen handoff before integration; no whole-product completion claimed |
| A-010 | P1 | Recover exact existing native candidate and engine | Exact 4.6.3 engine and original native proof archive recovered and hashed. Large PCK not yet rematerialized; complete source/import validation still required before reuse |
| A-011 | P1 | Previous temporary Render delivery currently not ready | Live health returned ready=false; restore only verified original bytes, do not rebuild merely for transfer |
| A-012 | P2 | Fold7 and weaker-device performance, thermals and battery | No physical-device measurements from this session |
| A-013 | P0 release gate | Independent GitHub and GitLab full gates | Historical results are not current candidate results; provider quota/transport constraints remain distinct |
| A-014 | P0 release gate | Child safety, data-flow, rights and store documents | Allocated to Team B; not complete by assignment alone |
| A-015 | P0 release gate | Three final independent acceptance rounds | Not started: first complete release readiness has not been reached |
| A-016 | P0 build gate | Current shared execution host lacks capacity for the full release build | At 20:29 UTC: roughly 150 MiB free on workspace and 597 MiB on /tmp; no unrelated work removed. Existing doctor passes tool checks with capacity/NDK/renderer warnings, not build readiness |
| A-017 | P1 verification | API36 backup compile test skips despite Gradle being present on PATH | Original skip reproduced; discovery repaired using existing project convention. Actual compile then passes with dedicated compiler variables unset; strict skip rejection unchanged |
| A-018 | P1 integration | Optional new Kart opening depends on absent action film | Native a007bbf3 requires missing lumo_kart_action_v1.ogv. Host571 not activated; existing launch preserved. Complete media and native/Android tests required |
| A-019 | P1 provenance | Historical version register still calls 2110 an unbuilt reservation | Corrected from immutable original package/provenance reports at4231478; no new version or fresh binary/device verification claimed |
| A-020 | P0 release gate | Team B leaves external AI/task/speech transport suitability or candidate blocking open | Entrypoint audit in progress against exact source; no provider approval or effective release lock inferred from default-off preferences |
| A-021 | P1 | Native games hub can enter World without the host's World learning-mission return flow | Actual unchanged JVM/plugin path reproduces rejection; bounded Hub-to-host regular World-entry fix in progress. Existing mission checks must remain strict |
| A-022 | P1 verification | Confirm microphone input does not silently choose an online recognizer | Existing on-device-only code confirmed; 4 existing tests pass with actual API36/Flutter-JAR compile and 50+81 JVM boundary checks. Real device/OS service remains untested |

Severity distinguishes an implementation defect from a required release gate.
Missing runtime evidence does not itself prove a runtime defect. Missing local
signing configuration does not prove that the owner lacks a production key.
