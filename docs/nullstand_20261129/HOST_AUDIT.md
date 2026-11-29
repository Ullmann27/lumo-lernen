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

## Added repeatable integration gates

The existing integration workflow now recognizes the isolated four-chat branch.
Its early Flutter job includes both ghost regression files and the new manifest
validator tests. The existing racing matrix runs strict reference-quality,
reference-rival, record-revision and runtime-catalog probes.

The APK job runs those same probes against the resource pack extracted from its
ARM64 APK. It uses a fresh empty resource root and external test scripts; runtime
resources must therefore resolve from the package. It also drives full
Apex-Lagune and Tiefenrausch races plus the Tiefenrausch hitch scenario. The exact
native manifest is compared with the actual Dart invitation map, in both
directions. Successful machine-readable reports are mandatory in the integration
archive, and all logs/reports remain available as failure artifacts.

All seven existing jobs and their downstream acceptance dependencies remain.
The new branch is not enabled for public publication. Version, native pin and
the build-request contents are deliberately coordinated in the final integration
commit.

Current verification of this CI addition: YAML parsed; all 33 Bash blocks passed
`bash -n`; the unchanged Python import/version suites reran successfully
(22 tests). The complete packaged native suite still requires execution against the final
combined pin. No native runtime success is inferred from syntax validation.

## Fresh host verification after reconstruction

The reconstructed host and its added validator were then executed again in the
replacement environment with the same Flutter 3.44.9 / Dart 3.12.2 toolchain.
`flutter pub get --enforce-lockfile` succeeded and `pubspec.lock` is unchanged.

- 66 focused Flutter tests passed with no failures. This includes all seven
  previously listed test files plus `test/kart_track_catalog_sync_test.dart`.
  The run used `--concurrency=1` to avoid competing with native imports.
- 22 Python import/version regression tests passed again.
- The five changed/new Dart files were analyzed. A relative-import lint in the
  new CLI was corrected to the normal package import; final analysis reports
  no issues.
- The final CLI was compiled and exercised with no argument, an unreadable
  manifest and malformed JSON. It returned the required nonzero exit codes
  (2, 1 and 1). These checks test the failure boundary, not native runtime data.
- Static workflow verification parsed all 33 Bash blocks, compiled the embedded
  package-evidence Python, retained all seven jobs and confirmed that the
  reference checks run after the actual APK PCK extraction.

Fresh unedited logs and the static result are committed under
`docs/nullstand_20261129/evidence/host/`. These are new execution records;
they do not reconstruct the inaccessible original logs.
The actual APK-PCK runs remain separate, mandatory integration gates.

## Actual native catalog comparison

The final Dart CLI also passed against a manifest freshly emitted by the real
Godot 4.6.3 engine: all 20 native IDs and display names match the host exactly.
The manifest reports `passed: true`, includes course/record revisions and names
the production catalog resource.

This particular local native run used a component harness containing the exact
production catalog, definitions and dependencies from native
`05cd67d3ec863f49b1f524e536632e5a3bca30c2`. It had no replacement gameplay code
or autoload stubs. Its scope is catalog integration, not a full-project boot,
played race, exported PCK or device-performance acceptance. The unedited manifest,
native log and Dart comparison log are included alongside the host evidence.

The workflow independently repeats the comparison using the PCK extracted from
the actual ARM64 APK. The component result does not bypass that package gate.
