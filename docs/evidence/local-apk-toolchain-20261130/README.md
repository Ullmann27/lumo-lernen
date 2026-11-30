# Exact local LUMO 2109 toolchain checkpoint

This checkpoint preserves the actual installation evidence before temporarily
releasing only the newly downloaded, reproducible NDK in the shared execution
environment. It changes no application source, installed profile, production
model, signer or release gate.

The candidate host remains `9508a2938cf76ea1dd1e90d1971df30dfedc9266`,
version `0.15.23+2109`, native pin
`bd7f66bcf20ebe05fcdadf5e751acaf7a90785cf`.
Its 55 focused importer, shell-orchestration and ABI tests passed locally; no
Gradle/APK/Android acceptance is implied.

## Recorded actual installations

- JDK Temurin 17.0.21.1+2: exact upstream SHA-256, successful actual `java -version`.
- Android Build-Tools 36.0.0: exact upstream SHA-256, successful actual `aapt version`.
- NDK 28.2.13676358: exact upstream SHA-256, successful actual `clang --version`.
- Gradle 9.1.0: exact upstream SHA-256 and complete ZIP CRC extraction; Gradle was
  not executed.
- Existing neutral Flutter 3.44.9/API 36/Android CLI/platform-tools are referenced;
  no shared tool installation was modified.
- All four own downloaded archives were removed only after their complete
  installation and identity checks.

The NDK manifest records all 8,995 entries, including 8,414 regular files.
Their total size is 2,294,132,384 bytes; ZIP uncompressed size also includes
the stored bytes of symlink targets. The gzip and decompressed JSON SHA-256
values are in `toolchain-installation-proof.json`. Compression has a fixed
zero timestamp. No credentials or project signing keys are included.

The earlier JDK/Gradle move to disk was verified over every file, mode and
symlink and followed by a successful Java invocation. A proposed additional
NDK-resource move was rejected before copying because the native output disk
reserve no longer fit. The environment's later capacity loss occurred outside
these task-owned files.

## Authorized sequential recovery

After this exact checkpoint and its binary manifest have been read back from
GitHub, the task may remove only its freshly installed NDK at the exact path
recorded in the manifest after a fresh full comparison. JDK/Gradle may return
from the private disk location to the private RAM location only after another
complete before/after inventory comparison. Their private compatible paths
remain unchanged. Other workspaces, tools and all source repositories remain
untouched.

The NDK must later be restored from the same recorded official archive and
SHA-256 before any APK compilation. This is temporary build-environment
reconstruction, not an exemption from the existing NDK, source, signature,
APK, Android or dual-provider checks. The inactive `.py.txt` files record
the actual installer and verified first relocation, not another APK pipeline.
