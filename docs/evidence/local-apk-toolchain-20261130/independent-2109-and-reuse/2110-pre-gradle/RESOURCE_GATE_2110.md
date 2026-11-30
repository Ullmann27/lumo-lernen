# 2110: original builder paused before Gradle

This records measured temporary build-layout changes, not an APK or release approval. Source remains e0a3c7eef5b9fbce1eb2f8f9be7495bb50708d13 (0.15.23+2110), with native 9616e292c468cea6022351d0eae527248b30d3bf and the already verified original candidate PCK. No original production checkout, build output, signing identity or required resource was changed.

The original strict importer, complete packaged notices and original `flutter pub get --enforce-lockfile` completed before the existing pause. The original builder has not started Gradle. Its exact phase proof is preserved beside this file.

## Actual resource decision

At 2026-11-30T12:21:01Z available Workspace space was 2,357,661,696 bytes. The refined ARM64 layout requires 2,386,563,072 bytes of future generated output plus a 250,000,000-byte planning reserve: 2,636,563,072 bytes in total. Disk is therefore **BLOCKED**. No resume acknowledgement was created.

MemAvailable was 5,346,381,824 bytes, exceeding the new 5,178,000,000-byte start threshold. That threshold includes the previous measured process peak and an unchanged 1,000,000,000-byte memory reserve. The separate original production volume has 499,339,264 bytes free; only a new owned output directory may use the planned 392,486,912 bytes. Its cap is 393,000,000 bytes plus a 100,000,000-byte remaining planning reserve. All values must be measured again immediately before any resume. A historical successful build is sizing evidence, not a promise of this run's peak.

The old full-build inventory includes unrelated prior Flutter unit-test assets/cache, diagnostic evidence, and a separate dual-ABI AOT fingerprint. The unmodified original builder's current ARM64-only invocation creates none of those additional historical outputs. Their exact conservative deductions and the retained ARM64 fingerprint are documented in output-layout-v3.json. No current source or required APK asset is omitted.

## Sequencing and original checks

The byte-pinned original builder first completes Gradle/Flutter, then invokes its full APK/signature/PCK verifier, then copies the verified APK into dist. The later dist copy is not part of the compilation peak. The actual unchanged Gradle-user properties disable persistent Gradle daemons, select one worker and in-process Kotlin. The actual single-use JVM termination still needs observation during execution; Flutter exit alone is not a JVM-lifetime proof. No whole-APK Python read occurs in this verifier; the largest separate payload is the embedded PCK.

Only previously empty generated directories were redirected. Source assets and native candidate metadata remain at their verified regular paths. The original Wrapper JAR, scripts, official BIN URL and official checksum remain unchanged; its new cache is genuinely empty and must undergo the normal download, verification and extraction. No .ok marker is fabricated.

The existing external monitor retains its original stop floors and can terminate only its observed own child processes. It classifies resource failures as infrastructure failures, never as a passed product check. The fixed pause deadline and original strict resume rechecks remain active. The inactive .py.txt files are an audit record, not another production build route.

The full provider matrix, Android installation/start, visual acceptance, geometry acceptance and release gate remain open.
