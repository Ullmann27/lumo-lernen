# Team A release work register

Initial status, 30 November 2026. This is not a complete product audit yet.

| ID | Priority | Finding / task | Status and next evidence |
| --- | --- | --- | --- |
| A-001 | P1 | Native full reset misses newer run/skypost/chess/cards/settlement/first-run/star/ghost saves | Reproduced on current original Kotlin branch with real temporary files; fix in progress |
| A-002 | P1 | Play builder lacks proven BOT/analytics environment and verified native-candidate reuse | Current source verified; implementation in progress |
| A-003 | P0 release gate | Actual Play compressed device download size absent | Measurement tooling in progress; final AAB measurement not executed |
| A-004 | P1 | Native seated driver celebration moves root out of bound seat | Existing PR248 reviewed; fresh exact-engine execution pending |
| A-005 | P1 | Exact 2110 host/native commits unavailable in connected GitLab projects | Direct get_commit returned 404; Git transport credentials unavailable locally; exact synchronization pending |
| A-006 | P0 release gate | Intended Play upload signing unavailable in this execution environment | Original signing preflight fails on four missing LUMO_PLAY_* inputs; existing global signing status unknown |
| A-007 | P0 release gate | Final APK/AAB-derived Android installation, update, offline, fold and 16K runtime tests | Not executed; local emulator/AVD/KVM unavailable at initial inspection |
| A-008 | P1 | Relevant open PRs remain separate | Current heads inventoried; selective integration and dependencies pending |
| A-009 | P0 release gate | Complete integrated source and final package with Team B work | Pending actual reviewed handoff; no whole-product completion claimed |
| A-010 | P1 | Recover exact existing native candidate and engine | Durable metadata found; original evidence/tool archive recovery in progress |
| A-011 | P1 | Previous temporary Render delivery currently not ready | Live health returned ready=false; restore only verified original bytes, do not rebuild merely for transfer |
| A-012 | P2 | Fold7 and weaker-device performance, thermals and battery | No physical-device measurements from this session |
| A-013 | P0 release gate | Independent GitHub and GitLab full gates | Historical results are not current candidate results; provider quota/transport constraints remain distinct |
| A-014 | P0 release gate | Child safety, data-flow, rights and store documents | Allocated to Team B; not complete by assignment alone |
| A-015 | P0 release gate | Three final independent acceptance rounds | Not started: first complete release readiness has not been reached |

Severity distinguishes an implementation defect from a required release gate.
Missing runtime evidence does not itself prove a runtime defect. Missing local
signing configuration does not prove that the owner lacks a production key.
