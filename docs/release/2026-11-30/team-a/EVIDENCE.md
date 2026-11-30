# Implementation evidence and its limits

## Current source

GitHub PR577 was read directly. Its product parent is
`083b11b39b15cba265f6ccdad4113b974349ef5e`; the checkout at
`7c2e5b045c1f198fe418792fbb5779237269cc6b` contains that source and production
documentation. Initial `git status --porcelain` is empty. Source commit and
native pin are recorded in the shared coordination document.

## Reproduced reset defect

The unchanged current Kotlin `clearGameEvents` branch was compiled with a
small JVM boundary adapter and the original Java backup ownership policy.
JDK21 and Kotlin2.0.20 were used. Real temporary owned saves were created.
Two legacy examples were removed, ten newer owned examples survived despite
success(true), and the unrelated control was preserved. This demonstrates
file-selection behavior, not an Android UI/device run.

## Reset repair and actual integrated verification

The production MainActivity reset branch now delegates file selection to the
same Java ownership policy already used by local backups. It includes newer
native saves and their temporary files, prechecks owned links/unexpected file
types before the existing event-store reset, preserves unrelated data, retains
the running-engine rejection, and reports deletion errors. This is not a
transaction spanning all deletions; a later I/O error can leave a partial reset
and is returned as an error rather than success.

The unchanged final 11-case regression was run against the original source
at `7c2e5b045c1f198fe418792fbb5779237269cc6b` and the corrected source:
7 failures before, all 11 passed after, no skips. It compiles the actual Kotlin
branch and Java helper, uses real filesystem entries, and substitutes only
Android method-result/event-store boundaries. It covers 52 owned save/temp
examples, repeat reset, unrelated data, links, directories, engine-running and
write/delete failures. The delete-denial case actually ran as uid 1000.

The root integrator then ran these 11 tests together with all 15 existing backup
tests: **26 passed, no skips**, in 10.940 seconds of unittest execution.
The latter include actual Java/Kotlin compilation against the API36 SDK,
transaction recovery after injected process death, rollback and path safety.
Production file hashes, full output and invocation are in
`evidence/reset/integrated-reset-backup-tests.json` and its `.log` companion.
This does not prove installation, Android UI, Activity lifecycle or migration
of a compiled candidate.

An existing verification defect was also reproduced: the API36 compile test
skipped when Gradle was available only through PATH, matching the current CI
setup. It now discovers the existing Kotlin compiler through
`LUMO_KOTLIN_LIB_DIR`, `GRADLE_HOME/lib`, or the resolved Gradle executable,
following the established speech/reset test convention. Compiler arguments,
assertions and the release rule rejecting skips are unchanged. The integrated
26-case run had both compiler-directory variables unset and used PATH.

## Independent native PR248 execution

`evidence/godot-pr248/` contains the complete 26-file independent receipt set,
including original logs, checksums, source binding and scope. The original
4.6.3 executable and original GLB were hash-verified. Both variants use the
same unchanged 63-check regression and fixture with all actual preload
dependencies, no replacement actor/model and no missing-dependency stubs.

The base adapter from `9616e292c468cea6022351d0eae527248b30d3bf` fails six
seated-root checks; PR248 at `0281237fa0a025ab855e4ccf6c465c582f9727ee`
passes all 63. Maximum tested root displacement changes from 42.4058437 mm
to 0 mm; the original standalone celebration and tested upper-body gesture
remain unchanged. Separate fresh imports were not byte-identical; a further
63/63 run using the exact same imported scene as the failed base run removes
that confound. Those raw import differences are retained, not hidden.

This is a minimal, explicitly isolated headless project. It does not import the
full application or exercise all production vehicles, tracks, visual rendering,
device FPS, PCK packaging or Android integration. The host native pin remains
unchanged until an appropriate shared source/PCK checkpoint exists.

## Current build environment

The unchanged `scripts/portable-android.sh doctor` was actually run with the
existing Flutter 3.44.9, JDK21, SDK36 and recovered exact Godot 4.6.3. It exits
0 with warnings for missing NDK28.2, limited free disk and missing xvfb-run.
Its successful tool check is not a full build-capacity, renderer or release
acceptance gate. Original output and receipt are in `evidence/environment/`.
No build or resources download was triggered by that doctor invocation.

## Existing package, not freshly rebuilt here

Original reports at commit `4231478f1659b253d1cda8d0fe2ef79798cf8bd7`, under
`docs/evidence/local-apk-toolchain-20261130/independent-2109-and-reuse/2110-recovered-package/`,
identify the existing ARM64 2110 preview as 738346182 bytes, SHA-256
`1ac422aeccdff015761c9476574474da0754523b2dc188d9df31da446e99e608`.
The source is host `2f8c667041303768eedf3cf308c98bc511a7101e`, native
`9616e292c468cea6022351d0eae527248b30d3bf`.
Original device status is not_performed and release_accepted is false.
Reading these reports is not a new binary or device verification.

## Official Android/store sources opened on 30 November 2026

- Target API: https://support.google.com/googleplay/android-developer/answer/11926878?hl=en
  New smartphone apps and updates require API36 from 31 August 2026.
- Play sizes: https://support.google.com/googleplay/android-developer/answer/9859372?hl=en
  Current base-module limit is 500 MB compressed download; bundletool is an
  approximation and Play Console is authoritative. APK file size alone is
  not the corresponding device-specific bundle download measurement.
- 16K: https://developer.android.com/guide/practices/page-sizes
  Includes ELF/ZIP checks and actual 16K runtime verification. Current page
  names 1 February 2027 for blocking unsupported updates; do not substitute
  historical deadlines or infer device compatibility from alignment alone.
- Samsung: https://developer.samsung.com/galaxy-store/faq.html
  Requires a separate package/delivery assessment; its AAB route creates a
  universal APK and does not support PAD/PFD.

No Play Console or Seller Portal account status has been verified here.
No final AAB, store sign-off, physical performance or production key is claimed.
