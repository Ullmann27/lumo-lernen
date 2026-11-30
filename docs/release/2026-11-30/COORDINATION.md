# LUMO Final Release: coordination for Team A and Team B

Status: implementation in progress; not a product, APK, or store acceptance.
Owner instruction: Heinz's Final Release & Store Readiness master task,
30 November 2026. Preserve existing source, data, assets, signatures and main.

## Active work

Team A uses `release/team-a-store-readiness-20261130` in `Ullmann27/lumo-lernen`.
Its source baseline is `7c2e5b045c1f198fe418792fbb5779237269cc6b`, the reviewed
production documentation on top of product commit
`083b11b39b15cba265f6ccdad4113b974349ef5e`. The pinned native source is still
`9616e292c468cea6022351d0eae527248b30d3bf` / Godot 4.6.3.

The requested separate Team B chat has been given
[the complete parallel task](TEAM_B_PROMPT.md). Its work is now observed in
host PR578, `release/team-b-learning-tutor-store-20261130`, based on PR575.
The observed snapshot is `8046097e3bce3f1fb9852cac851163b7e385e78d`; its
handoff still says ongoing implementation, no integration PASS. Team A's
implementation is in PR579. Teams communicate through exact commits,
reviewable pull requests and these documents; no automatic cross-chat link is
claimed. Both teams read the latest counterpart handoff before integration.

| Area | Owner | Current task / boundary |
| --- | --- | --- |
| Shared release integration and branch/commit inventory | A coordinator | Preserve current product; selectively integrate tested deltas |
| Native games, game return, persistence, runtime and visual QA | A games | Repair confirmed reset coverage defect; review seated-driver fix |
| Android, AAB/APK, native libraries and signing | A Android | Connect proven local build path to Play builder; preserve verifier gates |
| Build capacity, Render, artifact recovery and GitLab parity | A production | Reuse exact original artifacts; no paid changes or destructive redeploy |
| Learning content, workshop, grading and pedagogy | B1 | PR575 prerequisite integrated into A; final B work still awaits handoff |
| Baby LUMO, tutor, learning interaction and child-safe fallback | B2 | Preserve profiles, journal and writing trainer; coordinate native changes |
| Data-flow, licenses, privacy and store content | B3 | Evidence-bound documents and genuine screenshots from final candidate |

Team A owns version assignments, lockfiles, engine/SDK settings, Android
manifest, signing, production scripts, native export/PCK/AAR and shared
navigation. Team B owns scoped learning/tutor files and its documents/tests.
Shared-file changes need an explicit patch/handoff to the coordinator. This
does not require Heinz to approve routine reversible implementation choices.

## Baseline and separate candidates

| Item | Exact identity | Interpretation |
| --- | --- | --- |
| Delivered preview 2110 host | `2f8c667041303768eedf3cf308c98bc511a7101e` | Historical APK source, not this new branch |
| Delivered preview 2110 native | `9616e292c468cea6022351d0eae527248b30d3bf` | Existing native baseline |
| Host PR574 | `083b11b39b15cba265f6ccdad4113b974349ef5e` | Output budget changes present in baseline |
| Host PR577 | `7c2e5b045c1f198fe418792fbb5779237269cc6b` | Production documentation present in baseline |
| Host PR575 | `6ca8a0182dd932994e0e6cdadb49e6eb3df894e3` | Conflict-free source integration in A; independent new Flutter run blocked before launch by available memory |
| Host PR571 | `3b180b0e0f02fc0e893f2c04c1a6adf96714b7a3` | Black Kart handoff: matching native film remains absent; not integrated |
| Host PR578 | `8046097e3bce3f1fb9852cac851163b7e385e78d` | Observed Team B work snapshot on PR575; final handoff/testing still in progress |
| Host PR573 | `cd0f473ef172707299dfc5d5035892950e0bfe3f` | Continuity delta: review before integration |
| Native PR248 | `0281237fa0a025ab855e4ccf6c465c582f9727ee` | Seated-root fix, not in current host pin |
| Native PR247 | `6025663aac908667c3d4c58d0caf6af54eb5130e` | Continuity delta: review before integration |
| Native PR250 | `abdd0cc5e23ffa350a812786f4c1117fc21b5c92` | Documentation based on older 8bb source; do not replace newer product |

These are observed snapshots, not permanent branch locks. Re-read remote heads
and version reservations before a new package. No new APK version is reserved
by this document. Do not label modified bytes as the existing 2110 artifact.
The historical 2110 binary record has been corrected from the original reports;
its whole-builder exit remains 1 and device/release acceptance remains false.
Before a new family/test package, assign and commit an appropriate unused version
against the actual integrated source and intended package identity.

## Explicit integration dependencies

- PR248 is independently confirmed for its narrow seated-root regression. A new
  complete native source/PCK checkpoint and the full relevant gates are still
  required before changing the host pin.
- Host PR571 depends on native checkpoint
  `a007bbf36393f4bd227e2caf551c19421607ef0a`. Its required
  `assets/kart/track_stage/clips/lumo_kart_action_v1.ogv` is absent from the
  complete 11681-entry Git tree. The one CPU-frame preview is not a film or
  Android acceptance. Preserve the existing working launch route until that
  dependency is complete.
- Team B's store recheck leaves external chat, generated task batches and
  alternative cloud speech as unresolved release gates. Default-off preferences
  alone do not prove an immutable store-candidate network restriction. Team A
  is checking the actual transport entrypoints before deciding the final gate.

## Handoff rules

Each team keeps its own `SCOPE.md`, `TASKS.md`, `EVIDENCE.md`, `HANDOFF.md` under
`team-a/` or `team-b/`. Include exact source and tests; distinguish static/JVM,
headless scene, rendered runtime, Android emulator, and physical-device results.
Unexecuted checks remain unexecuted. Final reports and store materials must be
reconciled against the integrated source and actual package bytes.

GitHub remains canonical. Preserve exact commit and tree identity on GitLab;
file-API recreations with a different commit are not identical Git provenance.
Independent provider checks, final Android runs, production signing, legal and
licensing review remain gates. No public store submission is authorized by
this coordination file.
