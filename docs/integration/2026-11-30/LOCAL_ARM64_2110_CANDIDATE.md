# LUMO 2110: next exact native candidate

Status: source checkpoint only. No 2110 APK, Android runtime pass or full release acceptance is claimed by this document.

## Preserved history and identity

The completed ARM64 candidate 0.15.23+2109 remains unchanged:

| Item | Actual recorded value |
| --- | --- |
| Host commit | a834dc6d143f4890c7716a3dfc3185649a8e9687 |
| Host tree | 5b9869f70eb80cd98208ea010d9fbdea1d6e09ec |
| Package | dev.ullmann.lumo.lumo_lernen.coachpreview |
| APK bytes | 738343334 |
| APK SHA-256 | 3746b88d30ba0607ca48017aff4b63d761fa7660932f23e1550d5f91940669b2 |
| Actual signer SHA-256 | a6b1ef61bf59db4e0794c742aeb3b5506d130f4d21175c9975140e6acdb80702 |
| Embedded native commit | bd7f66bcf20ebe05fcdadf5e751acaf7a90785cf |
| Embedded PCK bytes | 479104212 |
| Embedded PCK SHA-256 | a155e1b96061db709e8ec14d89d1129b23244b7084675eb3e881e311ffed52d4 |

The original local ARM64 build ended with exit 0. Independent verification read the actual APK bytes, Android manifest and ABI, ran the original apksigner, and streamed the embedded PCK hash. Evidence is preserved in [checkpoint ce7d9c8](https://github.com/Ullmann27/lumo-lernen/tree/ce7d9c862d4c95f302b268724c3c1242aeb8f8bd/docs/evidence/local-apk-toolchain-20261130/independent-2109-and-reuse). Installation, device launch, complete gameplay and release acceptance remain unproved.

The 2110 source keeps a834 as an actual ancestor, including the narrow [PR569 legacy upload fix](https://github.com/Ullmann27/lumo-lernen/pull/569). The independent production branch and its completed outputs are retained. Main is unchanged.

## New 2110 source contract

The next package-specific reservation is 0.15.23+2110, recorded in config/android-version-reservations.json after refreshing current GitHub/GitLab refs, open pull requests, active versions, runs and known artifacts.

- Native commit: 9616e292c468cea6022351d0eae527248b30d3bf.
- Native tree: 52cad126b397c48ee0cba916d00aaa2f2acaf3e0.
- Original engine: Godot 4.6.3.
- Source: https://github.com/Ullmann27/lumo-godot.
- A new exact PCK must come from the existing tools/cloud/lumo_candidate.py producer. The old bd7 PCK is not accepted under the new pin.
- Original family/test package, certificate, compatible data and all APK/PCK checks remain required.

This native checkpoint includes the confirmed audio-test timing correction and the closed original Kupferpfeil LOD2 radiator geometry. Open driver/body clearance, full-fleet visual, Android and dual-provider acceptance work remains open. Later intro/seat work is a separate source change and requires fresh source and binary evidence.

## Original wrapper, smaller pinned distribution

The existing scripts/prepare_android.py now configures the generated original wrapper to use the official Gradle 9.1.0 binary distribution:

- URL: https://services.gradle.org/distributions/gradle-9.1.0-bin.zip
- SHA-256: a17ddd85a26b6a7f5ddb71ff8b05fc5104c0202c6e64782429790c933686c806
- Published archive bytes: 134528013.

The version stays 9.1.0. The wrapper JAR and launch scripts remain intact. Preparation rejects other versions, nonofficial URLs, contradictory or duplicate checksum properties, ambiguous Java-properties keys and symlinked output boundaries. An existing official All distribution checksum must match its own published archive before the properties can be converted. Replacement is atomic and retains file mode.

The distribution pin is checked by the real wrapper when it downloads a fresh distribution. This does not retroactively authenticate arbitrary existing extracted caches. Use a fresh private wrapper cache or an independently verified original installation; never synthesize cache success markers.

Official references: [Gradle 9.1.0 release artifacts](https://github.com/gradle/gradle-distributions/releases/tag/v9.1.0) and [Gradle Wrapper documentation](https://docs.gradle.org/current/userguide/gradle_wrapper.html).

## Build route and measured storage

The sole Android builder remains scripts/build_unified_apk.sh. Its existing LUMO_LOCAL_ARM64=1 option preserves original package, signer, complete assets and APK checks. The explicit --native-candidate argument imports an actual source-bound candidate through the existing strict importer. The portable preview wrapper does not currently forward that argument; use the documented direct builder.

Existing matching LUMO JDK17, SDK36, Build Tools36, NDK28.2, Flutter3.44.9 and Gradle9.1.0 are already present in the completed local LUMO producer. Independent full manifests verified all expected JDK, Gradle, Build Tools and NDK bytes, modes and links. Reuse verified tools instead of reinstalling them. Preserve that other producer's checkout, outputs and active work.

Measured completed ARM64 build evidence reports peak observed process RSS 2682867712 bytes. Its existing build directory occupies about 4.05 GB, Android scaffolding about 642 MB and dist about 738 MB. These include separate APK and PCK intermediate copies; final APK size alone is not a build-space budget. Warm dependency caches and old failed/universal intermediates are separately identifiable. Before execution, reserve actual free disk and RAM for the next isolated build and run only one heavy process.

The code-level wrapper/host/signing/learning regression tests are recorded beside this checkpoint. They do not constitute a new Gradle execution, APK build, installation or overall quality approval.

