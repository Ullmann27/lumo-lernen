# Local Android preparation and regular Godot data-pack path

## Actually executed host contracts

Source commit: `f4d2f2834b75dcea2e25d1381de39208c7da2ecf`. The recorded Python invocation ran 91 existing host/export/import-cleanup/package-identity/version tests and exited 0. Its original log is retained losslessly with deterministic gzip; original bytes: 55751, SHA256 `018ac1b9686257c8fe800ca9ffa8277c12982824cde77a623fbf22636a856130`. Tracked source remained clean. These fixture tests do not compile Android, export a real game pack, install an APK or measure a phone.

No Godot pin, Flutter application version, application identifier or foreign branch was changed for this checkpoint.

## Toolchain facts and resource boundary

The read-only existing Flutter SDK is 3.44.9, Dart 3.12.2, SDK commit `6b182d2c7585eba26d4edce0f97630effd256c33`, with Android architecture caches. The actual available Java binary reports 21.0.13.1+2; the normal CI asks for Java 17. Existing SDK components include API 36 and Build Tools 35. The required NDK 28.2.13676358 and Build Tools 36 are not installed in the isolated build workspace.

Official package metadata and central-directory sizes establish 2,294,132,951 unpacked bytes for that NDK and 153,141,817 unpacked bytes for Build Tools 36, in addition to their 722,261,334-byte and 63,737,259-byte transport archives. This excludes the build JVM, Gradle, AAR, PCK, APK and an emulator. Own transport archives can be removed after verified extraction.

The current writable private `/tmp` and `/home/agent` locations are tmpfs and consume RAM. One direct observation reported MemAvailable 2,787,488 KiB and zero swap; no cgroup filesystem was exposed, so a hard cgroup memory limit could not be read. This is a resource observation, not a claimed cause of earlier signal-9 exits. No concurrent NDK installation or Android build was launched while the real renderer/geometry reviews were active.

The authoritative project build script creates its Android host with the actual Flutter SDK when absent, runs the repository's `prepare_android.py` and related host preparation, exports the pinned Godot pack, then builds/signs the APK and verifies package identity. Its generated wrapper/AGP files have not yet been produced locally; SDK template defaults are not a substitute for that actual generated state.

## Existing smaller PCK stage

The regular existing stage is in `scripts/export_embedded_game.py`, function `export`:

```text
godot --headless --single-threaded-scene --path <exact-godot-checkout> --export-pack Android <absolute-output>.pck
```

This is the same command used by the real application export script, not an alternative package implementation. The checked Godot preset blob is `7baecd11910fb9405cd25ea1189f208de5f276d3`, SHA256 `653ddce96751667fe16bcc19e7e640b7d9192ab7c713a0b7cb11543524bb75e2`: Android, `all_resources`, compiled scripts, no pack encryption. Explicit dynamic roster/driver/world/audio data and attribution files are included. Test, tool, documentation, art-source and evidence directories are excluded by the existing preset. Keep those exact reviewed filters; later driver-specific dynamic metadata must have its own explicit export contract.

The exact [Godot 4.6.3 EditorNode source](https://github.com/godotengine/godot/blob/4.6.3-stable/editor/editor_node.cpp) handles `pack_only` directly through `export_pack`; normal platform configuration/template checks occur in the separate complete-project branch. The exact [platform export implementation](https://github.com/godotengine/godot/blob/4.6.3-stable/editor/export/editor_export_platform.cpp) forwards that pack call to `save_pack`. Thus this data stage does not require compiling Android with NDK/Gradle or constructing an APK. It can still import or reimport platform resources and needs a bounded resource window.

Do not point the unchanged complete Flutter exporter at an unpinned review checkout: it intentionally switches to the revision in `config/godot-source.json`. For an isolated review PCK, use the existing inner export command against the explicit immutable source, capture its full log, and preserve the same source/version/header/hash proof. The required checks are exit 0, no engine errors, source identity and cleanliness, actual `GDPC` header with engine version 4.6.3, byte count and SHA256. No new PCK is claimed by this preparation document.

The repository's workflow additionally probes the actual embedded PCK after extracting it from the signed ARM64 APK, including the driver-package assets/race phases and runtime-data contract. Those real package/device steps remain outstanding for the new reviewed combined source.
