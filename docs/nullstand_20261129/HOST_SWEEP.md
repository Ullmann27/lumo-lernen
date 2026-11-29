# Independent host sweep — 2026-11-29

Source under review: `c535bf9a1489fc19d679d7886107e6ad2e3cf780`.
This follow-up did not alter application code. It inspected actual navigation,
learning ownership, persistence boundaries and the protected writing/journal
paths after the earlier 66-test checkpoint.

## Scope and implementation

The original NextGen refresh permitted direct implementation or precise
production assignments for the broader concepts and asset series. That scope
must not be silently replaced with a claim that every future production package
was already required to be finished.

The learning workshop has actual search and class/subject/type filters, 40 local
guides and eight interactive stations using six model types. Guide self-checks
do not award mastery or rewards. Class browsing does not change the active
profile's enrolled class. Generation and ownership checks prevent stale writes
after a profile switch. Existing Core/Lab contextual-help routes retain the
owned task when returning from their own conversation, and retire obsolete
owners on foreign overlays, task changes or background interruptions.

Direct Baby Lumo integration for all 40 new text guides and automatic restart
resumption of those guides remain explicitly documented production work in
`docs/nextgen_refresh_20261129/LEARNING_WORKSHOP.md`; this sweep does not report
them as delivered. The existing companion conversation, voice and mouth
ownership are separate implemented paths. No further reproducible application
defect was established by the follow-up below.

All ten checked protected writing, journal and backup files are byte-identical
to pre-refresh source `15dd5623ff1ed1152a87f2575af5b612df6fe53f`.
`evidence/host/protected-path-identity.json` preserves the exact blob checks.

## Follow-up results and unresolved process failure

These runs used unchanged source, Flutter 3.44.9 / Dart 3.12.2,
`CI=true FLUTTER_SUPPRESS_ANALYTICS=true`, `--no-pub`,
`--timeout=60s` and `--concurrency=1`.

1. The six-file persistence/return sweep finished **27 tests successfully** and
   then reported the existing test
   `practical cards open existing exact practice and protected journal`
   as **did not complete**. The overall process exited **1**. This is not a
   passing suite. The log supplies no assertion failure or established cause.
2. The same practical-card test, isolated without code changes, **passed** with
   exit **0**, in **5.61 seconds**. It exercised the exact practice route,
   return navigation and the protected journal destination.
3. The original two-test file, again unchanged and in its original order,
   completed **both semantic tests**, but also reported
   **The Dart compiler exited unexpectedly** as a loading error while the
   first test was starting. The overall result was **+2 -1**, exit **1**,
   in **7.43 seconds**. It is not a clean full-file pass.

Observed available-memory samples were recorded, but do not prove a kernel
kill or another root cause. In the verbose logs, the tester's later `-9` follows
Flutter's explicit `Terminating flutter_tester process` cleanup and must not
be presented as the unexplained compiler failure's cause.

No further local Flutter repetition is claimed. The mandatory complete Flutter
and Android jobs on the final combined candidate remain the acceptance gate.
The raw logs and result JSON files are preserved verbatim under
`evidence/host/host-*`. Earlier successful focused evidence remains a separate
checkpoint and does not erase these nonzero results.

## Which existing CI job supplies Android interaction evidence

Of the seven existing jobs, `android-tour` provisions the Android 35 x86_64
emulator, installs the APK, and runs the executable UI tour, backup/restore
probe and update probe. The scripts use actual ADB/uiautomator2 interaction.
They are executable gates, not just a written manual tour.

`intelligence-tests` and `flutter-full` exercise Flutter; `native-contracts`
runs JVM contracts; `native-qa` runs Godot on Linux; `apk` builds/signs and
checks the extracted production resource pack on Linux; `publish` verifies
and publishes artifacts only after its dependencies. Those jobs alone are not
Android installation or interaction evidence.

The Android tour does not claim physical Fold-device GPU performance, actual
audio output or a complete two-lap race and reward. Those remain distinct
acceptance evidence and must not be inferred from APK creation.
