# Host audit and recoverable integration state — 2026-11-29

## Scope and baseline

Repository: Ullmann27/lumo-lernen. The inspected integration baseline is
`715fe8e1c4f4aa8131ea28aa28387bfc991ba0c4` (0.15.23+2106), which includes the
NextGen host work and native fleet/audio pin
`b69baef6e11c05cf33900039786d4e2a92d9248d`.
The two reference courses need the later combined native pin; adding their host
labels alone does not make them playable.

## Corrected production defects

- The invitation catalog contained 14 labels. It now contains all 20 known native
  track identities, including Riesengarten, Vulkanexpress, Wolkensturm,
  Kristallflut, Apex-Lagune and Tiefenrausch. The final name is the exact native
  display name, without an invented subtitle.
- Rounding a race time such as 59,999 ms previously displayed 0:60,0. Integer
  rounding now carries tenths into minutes and displays 1:00,0.
- Complete imported ghost bytes already survived host storage and Base64url
  launch transport. Regression coverage checks both old and current revision
  fields for the six added identities. This does not relax native validation or
  claim that a modified fixture is a valid drivable replay.

## Work already present

The 2106 base contains 40 NextGen learning guides, eight interactive models and
Baby Lumo integration. Existing tests exercise real learning-workshop navigation,
profile/class boundaries, state across scrolling, compact/large-text layout,
audio-request ownership and completion of a full spoken utterance before the
opt-in microphone resumes. Further production packages are separately described
in `docs/nextgen_refresh_20261129/DELIVERY_COVERAGE.md`; this audit does not mark
unproduced asset series as delivered.

## Verification and workspace recovery

Before the execution environment became unavailable, the local production patch
and its regressions were committed as `1d04321e`. The executed focused Flutter
command completed 62 tests without failures, the two Python suites completed
22 tests, and analysis of the three changed Dart files reported no issues:

```sh
flutter test --no-pub --reporter expanded --timeout=60s --concurrency=2 \
  test/kart_friend_ghost_test.dart test/kart_friends_ui_test.dart \
  test/learning/learning_workshop_catalog_test.dart \
  test/learning/learning_workshop_navigation_test.dart \
  test/learning/learning_workshop_models_test.dart \
  test/lumo_conversation_playback_ownership_test.dart \
  test/lumo_agent_half_duplex_completion_test.dart
python3 -m unittest scripts.tests.test_recovered_import_cleanup \
  scripts.tests.test_install_godot_version -v
```

Toolchain used: Flutter 3.44.9 / Dart 3.12.2. Lockfile unchanged.

The local filesystem and its raw logs subsequently became inaccessible. This
remote checkpoint reconstructs the known production patch against the verified
GitHub baseline and restores equivalent regressions. It is not a byte-identical
recovery claim for the test files or logs. Raw logs are not fabricated or copied
from a different run. Remote tests must rerun these reconstructed files; the
earlier successful local run is not evidence that subsequently added CI code has
passed.

## Remaining integration proof

The final native SHA, version and existing APK request are coordinated together.
Runtime catalog comparison and reference-course probes must execute against the
PCK extracted from the actual candidate APK, in an isolated resource directory.
All existing Flutter/native/signature/backup/update/Android-tour gates remain
mandatory. No successful new APK, physical-device listening test, stable 60 FPS,
or completed visual acceptance is claimed by this source checkpoint.
