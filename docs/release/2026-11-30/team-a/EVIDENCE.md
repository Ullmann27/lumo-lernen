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

## Play builder and download measurement implementation

The Play builder now uses the established noninteractive Flutter environment
and accepts `--native-candidate DIRECTORY --godot-source DIRECTORY` together.
This mode invokes the unchanged strict native importer; all exact source,
resource, PCK, original-log and probe gates remain. Failed import never falls
back to a fresh export. The normal fresh-export route retains its private
temporary checkout. Production signing remains a preflight requirement before
any preparation or tool download.

Independent review found and reproduced two input-mutation defects during
development: native inputs nested in host output directories, and a host output
symlink pointing to otherwise separate native inputs. Both are now rejected
before preparation. The guard checks resolved input boundaries and walks
existing generated host trees without following links, including nested and
dangling links. These findings and the actual before/after reproduction are
retained in `evidence/play/independent-final-review.json` and its bound logs.

`scripts/measure_play_download.py` runs actual `bundletool get-size total`
commands against an existing `.apks` when real inputs are supplied, once for
the base module and once for initial installation. It binds input hashes,
tool version, optional device filter and original MIN/MAX byte CSV. It does
not create/sign an APKS. Invalid output, changed inputs, tool failure, unsafe
ZIP paths and output overwrite are rejected. Its result explicitly marks
AAB source binding and device coverage as unverified, and signature/store/
release acceptance false.

The root integrator executed **24 builder + 10 measurement + 29 unchanged
native-importer tests: 63 passed, no skips**, in 17.183 unittest seconds.
The independent reviewer executed the same scope separately, plus the two
original mutation probes. The suites use real Bash/Python and filesystem/Git
but controlled external tool and candidate fixtures. No actual AAB, original
release-APKS measurement, signing or Android run is claimed. Root receipts and
full outputs are in `evidence/play/integrated-play-and-import-tests.*`.

Official command reference: https://developer.android.com/tools/bundletool
The existing local `bundletool-1.18.0.jar` is a Gradle library without Main-Class,
not an executable CLI. It was not used as if it could produce real size data.

## Live integration and historical register correction

`evidence/production/production-followup-20261130.json` records the scoped live
branch/PR/release checks. Team B is actually working in PR578, observed at
`8046097e3bce3f1fb9852cac851163b7e385e78d`, with PR575 as its base. Its
handoff remains in progress; its code and store claims need final combined
verification. No live cross-chat access or completed Team B acceptance is
implied.

The same investigation binds the incomplete native Kart-film dependency of
host PR571. Its required film is absent from the complete native checkpoint
tree; the one-frame CPU render cannot satisfy that dependency. That feature
remains separate from the current functioning native launch.

Only the historical 2110 row of `config/android-version-reservations.json`
was corrected using the immutable original APK-VERIFICATION and
BUILD-PROVENANCE reports at `4231478f1659b253d1cda8d0fe2ef79798cf8bd7`.
The original top-level live-check timestamp was retained. No new version,
successful whole-builder run, fresh download or Android acceptance was invented.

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
