# GitLab host port: binding for Lumo 0.15.23+2126 (2026-12-05)

`source-contract.json` is bound to the reviewed GitHub product commit
`8f4687ee61ed331950f8dbaf95452e681dc1b861` (tree `7adcc6146f87977efe9565646a8d1f3f3a251dec`) on
`integration/lumo-gitlab-ready-20261205` and to the native commit
`7d6be253764838e4309953ece238afff88d5a5b5` (tree `045b80a6029283c71132fd92e91949fb366e3d2d`), version
`0.15.23+2126`, requests 44/95, workflow blob `55d87a2768fadf45c23db59e61a956742c994281`.
The commit carrying this binding differs from that product commit only in
`.gitlab/ci/**`. Native transport stays `github_public_bootstrap`.

No GitLab job was started for this binding: gitlab.com was unreachable from the
preparing environment. The sections below describe the earlier 2107/2113
preparation and remain as history. Current state, evidence and open items:
`docs/handoffs/LUMO_2126_GITLAB_UEBERGABE_2026-12-05.md`.

---

# GitLab host port: preparation for Lumo 0.15.23+2107

This CI-only preparation keeps the existing published 2106 branch and APK
unchanged. The requested new execution branch is
`integration/lumo-gitlab-2107-20261130`. Its final native material-fix pin and
actual host product baseline have not yet been bound: the source contract is
intentionally still the byte-identical 2106 contract. Do not publish or execute
this preparation as a 2107 candidate until those actual source identities,
version 0.15.23+2107 and requests 31/87 have been reviewed and committed.

The 2106 APK was actually built and verified in GitLab job18474700728 on
commit354a08661d903cb72ee25de8f7730773581f8458. This later preparation is not an
APK rebuild, Android-tour acceptance or public release.

## Release candidates and controller refs

The product version is not the name of a scheduling branch. The root workflow
allows only the three explicit controller refs in its branch allowlist for this
host project; the 2113 integration branch is not one of them. The contract tests
check that exact allowlist, trigger sources, variable forwarding and disabled
auto-cancellation. Do not add a version-derived branch merely to make a test pass.
This distinction neither starts a job nor satisfies the 2112 or mirror gates.

## Bound source and execution

The current, deliberately unchanged host product baseline is
`549b9259608bb7b04cacccd65dcbab979bb2467d`, tree
`27d4aa241e74aeb275d2e233cd5c64e3f545eb85`. Its native source is
`76d7f0ab8996728e294665ef2c9dc3f8b84c6bed`, tree
`71200bffce7a30b10d68324aa4ccd37858854e51`. A future source contract must name
actual accepted new commits and trees, never a predicted/self-referential SHA.
The unchanged upstream workflow is
bound by Git blob `eb5f2dc7cf9e51599cd08a61d3041e2c44c5615a` and SHA-256.
`host_ci.py` reads its actual command bodies and rejects any unreviewed change.

The top-level pipeline permits only project88341389 and the exact branch
`integration/lumo-gitlab-2107-20261130`, through push, web or API. It forwards no
pipeline variables. The separate `migration/lumo-gitlab-port-20261130` checkpoint
does not automatically execute. A branch-scoped resource lock covers the complete
child pipeline; new pushes never cancel an existing attempt.

The child preserves all seven groups and original job limits: learning30min,
Flutter45min, native Android contracts30min, four independent Godot groups90min,
APK150min, Android tour120min and final acceptance25min. Original probe timeouts,
PASS/error checks, test lists, signature, package identity, notices, backup,
in-place update, actual game starts and extracted-APK PCK probes are retained.
The existing parent-insight observation remains explicitly nonblocking, exactly
as in the source workflow; no previously mandatory probe becomes optional.

## Provider replacements

- GitLab Runner performs checkout; actual HEAD and tracked source cleanliness are
  verified against `CI_COMMIT_SHA`. The product tree must exactly match the imported
  host baseline; only these GitLab CI files may differ. The exact baseline commit
  is fetched from the existing host remote if a shallow checkout lacks it.
  The full native Git commit and tree are verified after a depth1
  fetch. An existing directory is never replaced.
- The committed `native_transport_mode` is `github_public_bootstrap`, using only
  `https://github.com/Ullmann27/lumo-godot.git` and the exact native commit/tree
  above. `native_repository_migration_complete` is explicitly `false`. The Git
  child process receives an allowlisted environment without any inherited CI
  token, repository credential URL, authorization header or credential helper.
  System/global Git configuration, interactive authentication and HTTP redirects
  are disabled. A failed public fetch fails the job; there is no fallback.
  This is an explicit public-source transport for a build running on GitLab.
  The legacy migration flag records that selected transport; it does not assert
  that no independently preserved private source copy exists.
- The complete private native import is project89650561,
  `continuum-devicce-ai-group1/lumo-godot-import-20261130`. The actual isolated
  job-token read probe3130686365/job18475789532 failed: Git exit128 and raw
  Files API HTTP403. No deeper permission cause was established. The dormant
  adapter/helper still binds the earlier intended project88341388 path and is
  not selected. No private transport switch, new token or permission change is
  made. For the next product, Root will preserve native GitHub commit A and a
  separate GitLab copy commit B, proving their trees identical while recording
  the distinct commit IDs. The APK source pin remains the actual public A.
- `GITHUB_*` file/identity names used by old command bodies are explicitly mapped
  to this GitLab job. `GITLAB-CI-PROVENANCE.json` records the actual provider,
  pipeline/job URLs, explicit native transport mode and migration status.
  `toolchain-proof/NATIVE-CHECKOUT.json` records the actual checked commit/tree
  after the fetch. No GitHub CI run is claimed. Final acceptance rejects mixed
  transport modes, trees or migration claims among the required job results.
- GitHub proof caches are not reused. All actual native probes execute.
- The existing `build_unified_apk.sh --repo` option uses the already verified
  native checkout. No second full native clone or historical binary history is
  needed. Source cleanliness, importer contracts and all packaging checks remain.
- ARM64 plus small evidence remains in the normal GitLab APK-job artifact. The
  extra x86_64 package uses private same-project generic package storage to avoid
  exceeding GitLab.com's1GB per-job artifact limit. Its path includes the current
  pipeline and commit, every byte is read back and verified, and a pre-existing
  different object is never overwritten. Artifact download is not acceptance.
- `publish:false` is checked before any work. The final job requires successful
  same-pipeline results from every group and verifies actual ARM64 bytes and
  provenance again. It creates no release and changes no signing credentials.
  Its artifact contains the final identity documents and combined evidence only.
  The unchanged ARM64 APK remains in the original APK-job artifact; it is not
  duplicated beside all tour images in another archive. Every individual job
  retains its own original evidence, including failures.

## Toolchain

The versioned official Eclipse Temurin17 Ubuntu24.04 image supplies the same Java
distribution/major version as setup-java. Official image metadata observed during
porting lists `17.0.21.1_2-jdk-noble`. Flutter3.44.9 stable x64 is downloaded from
its official release metadata and checked against its published SHA-256.
The original Godot4.6.3 installer and pinned archive hash remain unchanged.
APK SDK packages remain platform36/build-tools36.0.0; the original NDK28.2.13676358
preflight and bounded invalid-ZIP retry remain unchanged. Command-line tools16.0
(12266719) match setup-android v3's observed default. The tour uses its original
action's command-line tools20.0 (14742923), API35 google_apis x86_64 image,
emulator build14472402, Pixel5 profile,4GB RAM, two cores, host GPU over Xvfb/Mesa
llvmpipe, KVM acceleration and600-second boot limit. SDK license acceptance is
the same setup behavior as the original actions. Download hashes and installed
versions are retained; Android archive hashes are observed, not pre-pinned hashes.

Only the APK job selects `saas-linux-medium-amd64` (16GB RAM,50GB disk); all other
jobs retain the Small runner. The observed Small preflight had22GB free before
any checkout and about8GB RAM. Exact source-tree blob sizes are2,025,765,089bytes
for the host and1,284,460,531bytes for native, before Git object storage, tools,
imports, build intermediates and split APKs. Medium uses the existing compute
allowance at its documented2x factor; this port makes no purchase or quota change.

The APK job alone receives a dedicated `.ci-tools/gradle-user-home`. Its user
properties limit Gradle to4GB heap,1GB metaspace,256MB code cache and two workers.
Gradle user properties override the generated project properties, so the actual
Flutter3.44.9 template's8GB heap/4GB metaspace/512MB code cache is bounded without
editing Android product sources. `toolchain-proof/GRADLE-RESOURCES.json` records
the configured file and hash. This is a resource bound, not an observed APK OOM
claim or assurance that every later build fits its available memory/disk.

## Known prerequisites, not accepted work

1. Before this preparation becomes executable, bind a real new host product
   commit/tree and accepted native material-fix commit/tree. The resulting
   execution tree may differ from its exact product baseline only in
   `.gitlab-ci.yml` and `.gitlab/ci/**`; an old product checkout fails the guard.
2. The chosen public bootstrap must fetch the exact new native GitHub A and
   prove its tree. The private GitLab copy is preserved independently; current
   CI_JOB_TOKEN access is blocked by the actual HTTP403 probe above.
3. The mandatory tour expects the exact previous x86_64 baseline ZIP at:
   `projects/88341389/packages/generic/lumo-android-update-baseline/2082/LUMO-EMULATOR-APK-45569841812.zip`.
   Source artifact15005606309,656207161bytes, SHA-256
   `78f9fefa8dbb2523bc34fd1a645ae38358b25eca222b5a99339b3d50b3fe3d61`.
   No GitHub token is requested from or injected into GitLab.
4. Actual Small and Medium probes found no `/dev/kvm`; the 2106 tour
   job18474700729 failed before emulator work for that reason. The mandatory
   tour remains active and cannot be accepted from desktop/unit tests. The
   independent APK job succeeded, with its limitations recorded separately.
5. The group exposes a400-minute configured compute allowance; remaining usable
   minutes were not established. No paid runner or budget change is made here.

## Local validation and handoff

Run `python3 -m unittest discover -s .gitlab/ci/tests -v` with PyYAML6.0.3.
The handoff separately records real local results. These tests cover adapter
identity, exact branch/pipeline gates, mandatory native groups, no proof-cache
reuse, exact checkout transformations, token scoping and redirect stripping,
immutable package transport, unsafe archive rejection, missing-KVM failure and
rejection of incomplete final evidence. They do not execute Flutter, Godot,
Android, a network package upload or an APK build.

The separate actual Gradle probe is reproducible with:

```sh
python3 .gitlab/ci/tests/verify_gradle_limits.py \
  --gradle /path/to/gradle-9.1.0/bin/gradle \
  --report-dir .gitlab/ci/evidence
```

It runs the unchanged Flutter3.44.9 project template offline under real Gradle,
first expecting the8GB default to fail the4GB contract, then requiring the
dedicated CI user-home properties to pass. It records actual JVM heap, metaspace,
code-cache flags, worker count and an unchanged project-template hash. The local
runtime is explicitly recorded in its report; it does not substitute for the
separate CI Temurin17/Android build. The Gradle9.1.0 distribution is the existing
native-contract version, SHA-256
`a17ddd85a26b6a7f5ddb71ff8b05fc5104c0202c6e64782429790c933686c806`.

## Required Android SDK in the native contract job

The native-contracts Bash body relies on Android API36 in the runner environment.
The explicit Temurin container now provisions the same reviewed Android SDK
used by the APK job before executing that unchanged Bash body. It retains Java17,
the existing checksum-pinned Gradle9.1.0 Kotlin compiler, and all original tests.

The job can only report PASS when its original unittest report contains exactly
one successful `LocalBackupAndroidCompileTest.test_real_saf_bridge_compiles_against_android_api`
result and a complete success summary without skips. A missing, skipped, failed,
duplicate or misidentified compile result fails the job. Its exact report hash
is recorded in JOB-RESULT.json. This closes the missing-SDK skip observed in
GitLab job18474700723 on commit354a08661d903cb72ee25de8f7730773581f8458;
that earlier job remains an incomplete Android compile acceptance.

The bounded adapter regression uses the original observed skip text and a
clearly synthetic positive SDK fixture. It exercises the real adapter and Bash
environment propagation; it does not claim an actual local Android compilation.
The actual diagnostic job18475353056 on2513b495cbdcd4b5e6964cc0cb97746ede55c78b
then passed all39 native contract tests with zero skips, including the real
Android API36 SAF compile. That same product's APK was not rebuilt by this
separate diagnostic, and no complete same-pipeline acceptance is claimed.


## Actual emoji-font repair and version-bound package identities

Both bootstrap package lists include `fonts-noto-color-emoji`, followed by a
required nonempty `/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf` check.
No application font, screenshot fixture, test assertion or skip condition is
changed. The original full Flutter job18474700722 failed with four missing-font
setup errors. The actual corrected full run18475353058 on2513b495 passed
4272 tests, retained193 explicit optional skips and had zero failures; its
pipeline3130604708 completed successfully. These are 2106 product results,
not tests of the still-unbound native material repair for2107.

The final ARM64 comparison and both x86 package-name constructions now derive
versionName/versionCode from the strict committed source contract. Malformed
versions, stale2106 provenance under a2107 contract and a2106 x86 package manifest
are rejected. Pipeline ID, exact commit, byte hashes, signer, ABI, source and PCK
requirements remain unchanged. Two actual local RED cases reproduced the old
2106 hardcodes; all31 adapter tests and the unchanged34 original Bash bodies plus
Android action script passed after the correction. These are synthetic adapter
fixtures and syntax checks, not a new APK or Android run.

Official references used for this port:
- https://docs.gitlab.com/ci/yaml/
- https://docs.gitlab.com/ci/resource_groups/
- https://docs.gitlab.com/ci/runners/hosted_runners/linux/
- https://docs.gitlab.com/ci/jobs/ci_job_token/
- https://docs.gitlab.com/ci/jobs/job_artifacts/
- https://docs.gitlab.com/user/packages/generic_packages/
- https://docs.gradle.org/current/userguide/build_environment.html
- https://github.com/flutter/flutter/blob/3.44.9/packages/flutter_tools/templates/app/android.tmpl/gradle.properties.tmpl
- https://github.com/android-actions/setup-android/tree/v3
- https://github.com/reactivecircus/android-emulator-runner/tree/v2
- https://github.com/docker-library/official-images/blob/master/library/eclipse-temurin
