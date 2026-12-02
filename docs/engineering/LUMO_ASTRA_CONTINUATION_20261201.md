# LUMO 2113 — Astra/Hoplite continuation, six focused reviews

Date: 2026-12-01. Source checkpoint before this review: Flutter 8710de0e510246f8f915769ce41fd91079c216a0; Godot b909e402bd202de0e8440fe2f40a3ca454209675. This is a source review and integration record, not runtime acceptance, a release, or an APK. GitHub remains canonical.

## 1. Branch and commit discovery

Enumerated 946 host and 413 native branch references. Examined current 2112/2113 PR heads, both named 2113 Hoplite checkpoints, the named historical Astra branches, and the separate Team A native checkpoint. This is a focused Astra review; the prior general release audit of 3,166 refs still requires reconciliation and is NOT closed by this report. Unsaved Hoplite workspace files are inaccessible.

## 2. Current Hoplite work

- Clock checkpoint aa4640b634660f14dd3537a9abc266d9a0633ed2 is an ancestor via 8710de0. Both original half-hour and precision 15:20 guides retained; 238 guides, 21 model-bound entries in the current assertions.
- Stellar checkpoint 6918cd9ab345c42e2d2ac21bd03148a5e9239e58: four original product files were blob-identical to the integrated 4c16c8c0 version before safety changes; the integrated resume test had a stronger nonnull persistence assertion. The checkpoint's history is retained as a merge parent, without rolling back subsequent work.
- Baby-LUMO reaction work at 21c5804a6d722003413fc331b525aa1be2b5b1ff retained.
- Current native 2113 source contains the track repair and reduced-motion intro regression. The intro regression is not a new film; no cinematic asset production is claimed.
- 2111 host 1407cb669dbd7f3d115bd8ed2457649fdc6d93a0 and repaired 2112 host 473d0153515eab6fa8a69be4d6cd8709c4274a9c are ancestors.

## 3. Historical Astra work

The four named historic branches astra/lumo-animation-quality-2026-10-11, integration/astra-kart-landing-on-verified-gameplay-20261021, chatgpt/lumo-astra-app-script-recovery-2026-10-18 and repair/lumo-astra-rescue-home-qa-20261021 already have their exact tips as ancestors. The older learning quality branch 4b7a063d4a1484deb62c5cd8c4422788c5f50578 had three divergent commits. Its 49-file delta consists of ten product/test paths and 39 evidence paths. The evidence directory's README, EVIDENCE.json, images subtree and logs subtree have identical Git object IDs at the current checkpoint and historical tip. The actual historical feature changes (short landscape, 48dp controls, 90% lesson glass, task-specific guidance, clock 12-to-1 and level-matched choices, successor 9-to-10, layout and clock tests) remain represented in the newer code; no old file replaces a later module. Historic tip retained as a merge parent. The Team A native checkpoint 39cbaf5d04da5b694be8674992267b6bbe42d5f4 contains only 24 evidence/helper files under docs/evidence and refers to its own earlier input, so it remains separately preserved; do not relabel old PCK evidence as current.

## 4. Actual repairs from this review

- 4e6fea97ddfe5bb8e7e1c4f39f7fda53b73f8da1 finishes the historical Astra open subtraction-boundary task: each of three ten-task rounds has one nonzero take-all task, one take-nothing task and eight positive-remainder tasks. No duplicate within a generated session. The old unbounded +/-2 distractor selection would have no three alternatives at 0 or 10; finite candidates within three now cover all eleven result values. The existing reward, help and round resume mechanisms are unchanged. Existing injected operand probes remain.
- 60e2072544e7f2898d80ed23fb63e374210f0ddf tracks story reads/writes through the active profile lease and app drain; guards against cross-profile actions and backup/reset, clears both mission checkpoints on learning profile reset, validates reachable saved states on backup import and offers retry on storage read error. Old save key format preserved. This review adds the actual route profile-switch assertion.

## 5. Verification scope

Independent arithmetic inspection: the three operand pools contain all 66 distinct nonnegative subtraction pairs in 0..10, with disjoint sizes 45/10/11; every result 0..10 has at least three bounded alternative values. Added Dart tests for 128 seeded decks and all 11 result domains, original and precision clock, profile-isolated mission clearance, backup invalid states, stale route. The new Flutter tests have NOT been executed in this session: no Flutter/Dart SDK is present in the local container, and GitHub network resolution is unavailable there. Existing historical test evidence stays historical. Full Flutter/Godot/device tests remain mandatory. A broader account-level child deletion and all backup/restore paths still require integrated runtime verification.

## 6. Production and remaining work

2112 is being built independently in GitLab pipeline 3139195585, job 18539601879, with pinned Flutter 473d0153515eab6fa8a69be4d6cd8709c4274a9c and Godot eaf73bcee7e65f8c2de7121e483e73f9871f0a93. PCK candidate available and compact selection 861 checks/6 cases passed in the live trace; final outcome pending at review. Do not cancel or alter this job. 2113 keeps version 0.15.23+2113, requests 36/92, existing package and signer; rebind CI product baseline to the actual new pre-contract commit and verify tree before launch. No automatic 2113 launch or public release until the 2112 and integration gates are satisfied.

Unfinished: final visual and device validation; new cinematic Kart intro; systematic nature/knowledge expansion; full relevant-ref review (including private mirror-only differences); remaining historical learning quality opportunities (shapes, predecessor/decomposition, adaptive time training, self-paced feedback), as well as the current broader master assignment. No zero-state claim.

## Additional review after the six focused passes

Direct ancestry rechecked: both Hoplite checkpoints, the historical Astra learning and native animation branches, the historical Kart landing branch and the independent mathematics/workshop checkpoints are ancestors. The offline cinematic checkpoint remains divergent and unaccepted: its required action film is absent; the existing intro remains active. GitLab job 18539601879 passed the independent track repair and failed the outdated rendered menu journey expectation. The native correction 5e3e136ce99c2c44db27152b911281de4909200c tests the actual shared stage, direct Back navigation, all original four sizes, physical controls and the course overview. Only the two native test files have changed from the 2112 track repair, and assets are unchanged. Repaired 2112 host 0577cbb10e726f946675a9365712d775f3cd1324 is retained as a merge parent. No final APK or device acceptance.

## Checkpoint identity follow-up

New stellar progress documents use version 2 and bind their content to the exact existing hashed profile/mission storage key. Both normal loading and portable backup validation reject a misplaced v2 document. Unbound legacy v1 records remain readable and are upgraded on the next save; their historical origin cannot be independently inferred. This prevents accidental cross-key mixups, not malicious rewriting of an unsigned backup. Added focused cross-profile copy and migration regression. No new personal identifier, network path or key namespace. Flutter runtime verification pending.
