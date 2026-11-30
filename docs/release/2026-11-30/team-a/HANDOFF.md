# Team A ongoing handoff

Work branch: `release/team-a-store-readiness-20261130` in
`Ullmann27/lumo-lernen`.

Read `../COORDINATION.md`, `SCOPE.md`, `TASKS.md` and `EVIDENCE.md` first.
The coordination prompt is saved in `../TEAM_B_PROMPT.md`. The first integrated
implementation repairs native full reset and the existing API36 compile-test
tool discovery. Actual combined JVM/API36 verification passes 26 cases with no
skips. Independent PR248 Godot execution reproduces the old seated-root bug and
confirms its correction against both fresh and identical original imports.
It contains no new APK or AAB.

The Play builder now supports verified native-candidate reuse with input/output
alias protection; both independently reproduced defects are repaired. Root's
integrated 24 builder + 10 measurement + 29 original importer tests pass with
no skips. Together with the earlier reset/backup run, 89 distinct Python/JVM
test cases have passed; these are not device tests. The new bundletool helper
is ready to measure a real APKS but no actual LUMO Play size has been measured.
The stale 2110 reservation is corrected from immutable original evidence.

Next steps: finish transport-entrypoint and game-route checks, read the final
Team B PR578 handoff again, selectively integrate its PR575 prerequisite and
tested changes, then create the shared source/PCK checkpoint. Keep the optional
Kart-film checkpoint separate while its required action film is absent.
Exact 4.6.3 and original native evidence are recovered; the large PCK has not
been downloaded in the capacity-constrained shared environment. Do not remove
another project's work or rebuild an old APK merely to redeliver it.

Keep production signing, independent provider tests, complete source/assets,
Team B handoff and actual Android runtime acceptance open until performed.
The initial Git CLI push has no configured HTTPS credentials here. GitHub API
tree/commit/ref checkpoints are used with expected-head leases and exact
local/remote tree comparison; no source or evidence success is inferred from
an unsuccessful push.
