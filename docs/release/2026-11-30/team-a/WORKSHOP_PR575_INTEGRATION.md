# PR575 prerequisite integration

This checkpoint integrates existing, preserved work; it does not claim a new
Android build or new successful Flutter test run.

## Exact source

- Team A parent: `da4b2b0606c118c1bdeac533ebaaa2d407370b28`.
- Workshop parent: `6ca8a0182dd932994e0e6cdadb49e6eb3df894e3`, PR575.
- Actual common Git ancestor: `2f8c667041303768eedf3cf308c98bc511a7101e`.
- Git merge completed without conflicts. Both histories are retained.
- Before adding this new integration evidence, the merged index tree was
  `b5ee3aa6f7c8bd56b3bf6ca594de1f58ea1dffdf`.

The merged `lib`, `test`, `assets`, `pubspec.yaml` and `pubspec.lock` are
Git-identical to PR575. Team A's reset/build/test-infrastructure changes remain
present. The later Team B PR578 changes have not been silently substituted for
this prerequisite.

All 677 original host assets (87,419,691 bytes) were read from the separate
immutable Team B 8046097 snapshot, independently matched against Team A's
committed Git blob identities, put into the local Git object cache, and
materialized into Team A's own sparse checkout. No asset was regenerated or
downloaded and no other working copy was modified. The source manifest covers
1,845 actual Flutter source, test, asset and package files.

## Actual local preparation and blocked test attempts

`flutter pub get --offline --enforce-lockfile` completed with exit 0 using the
existing Flutter 3.44.9/Dart 3.12.2 and exact existing package cache. Its literal
console line "Downloading packages..." is retained; the invocation was offline
and no network package download was requested. Tracked inputs stayed unchanged.

The intended test selection is the existing catalog, math coverage, model,
place-value continuity and navigation suite, with concurrency 1. Three capacity
prechecks prevented a Flutter test process from starting. The first also
prevented package setup; the second completed the small offline package step
but did not start tests; the third again recorded not_started. The start gate
requires at least 2 GiB of shared available memory. Measured test-start values
in the latter two attempts were 1,991,118,848 and 1,831,096,320 bytes.

No other project's processes were killed and no test assertion was removed,
skipped or presented as passed. This is a resource blocker before execution,
not evidence of a source defect. Preserve these attempts when a later real run
is added.

`evidence/workshop-pr575/` contains their original receipts, the actual offline
setup log and the one shared original input manifest; all three captured input
manifests were byte-identical. The collected evidence inventory binds their
original paths and checksums.

## Historical checks remain historical

PR575 already retains its original 46-test Flutter run, later 12 affected
regressions and real image checks for the feedback correction, plus the 3,492
pure-Dart conditions and independent mathematical review. These reports remain
at their actual source identities and are not counted as new executions by
Team A. No complete-school-curriculum claim follows from 93 workshop guides.

The next combined candidate still needs the final Team B handoff, the affected
new Flutter executions, full game/PCK integration and the independent
Android/provider/store gates.
