# Team A release work register

Working status, 30 November 2026. This is not a complete product audit yet.

| ID | Priority | Finding / task | Status and next evidence |
| --- | --- | --- | --- |
| A-001 | P1 | Native full reset misses newer run/skypost/chess/cards/settlement/first-run/star/ghost saves | Source fix integrated; identical 11-case regression: original 7 failures, fix 0. Combined reset/backup/API36 compile: 26 passed, no skips. Final APK/runtime still pending |
| A-002 | P1 | Play builder lacks proven BOT/analytics environment and verified native-candidate reuse | Current source verified; implementation in progress |
| A-003 | P0 release gate | Actual Play compressed device download size absent | Measurement tooling in progress; final AAB measurement not executed |
| A-004 | P1 | Native seated driver celebration moves root out of bound seat | PR248 independently reproduced with actual 4.6.3 and original GLB: original 63 checks/6 failures, corrected 63/63; identical-import crosscheck also 63/63. Pin/PCK/vehicles/Android integration pending |
| A-005 | P1 | Exact 2110 host/native commits unavailable in connected GitLab projects | Direct get_commit returned 404; Git transport credentials unavailable locally; exact synchronization pending |
| A-006 | P0 release gate | Intended Play upload signing unavailable in this execution environment | Original signing preflight fails on four missing LUMO_PLAY_* inputs; existing global signing status unknown |
| A-007 | P0 release gate | Final APK/AAB-derived Android installation, update, offline, fold and 16K runtime tests | Not executed; local emulator/AVD/KVM unavailable at initial inspection |
| A-008 | P1 | Relevant open PRs remain separate | Current heads inventoried; selective integration and dependencies pending |
| A-009 | P0 release gate | Complete integrated source and final package with Team B work | Pending actual reviewed handoff; no whole-product completion claimed |
| A-010 | P1 | Recover exact existing native candidate and engine | Exact 4.6.3 engine and original native proof archive recovered and hashed. Large PCK not yet rematerialized; complete source/import validation still required before reuse |
| A-011 | P1 | Previous temporary Render delivery currently not ready | Live health returned ready=false; restore only verified original bytes, do not rebuild merely for transfer |
| A-012 | P2 | Fold7 and weaker-device performance, thermals and battery | No physical-device measurements from this session |
| A-013 | P0 release gate | Independent GitHub and GitLab full gates | Historical results are not current candidate results; provider quota/transport constraints remain distinct |
| A-014 | P0 release gate | Child safety, data-flow, rights and store documents | Allocated to Team B; not complete by assignment alone |
| A-015 | P0 release gate | Three final independent acceptance rounds | Not started: first complete release readiness has not been reached |
| A-016 | P0 build gate | Current shared execution host lacks capacity for the full release build | At 20:29 UTC: roughly 150 MiB free on workspace and 597 MiB on /tmp; no unrelated work removed. Existing doctor passes tool checks with capacity/NDK/renderer warnings, not build readiness |
| A-017 | P1 verification | API36 backup compile test skips despite Gradle being present on PATH | Original skip reproduced; discovery repaired using existing project convention. Actual compile then passes with dedicated compiler variables unset; strict skip rejection unchanged |

Severity distinguishes an implementation defect from a required release gate.
Missing runtime evidence does not itself prove a runtime defect. Missing local
signing configuration does not prove that the owner lacks a production key.
