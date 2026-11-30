# Team A scope and baseline

Baseline: host `7c2e5b045c1f198fe418792fbb5779237269cc6b` on top of
`083b11b39b15cba265f6ccdad4113b974349ef5e`; native pin
`9616e292c468cea6022351d0eae527248b30d3bf`, engine 4.6.3.

Initial implementation paths:

- `tools/auto_install/MainActivity.kt` and the existing native backup ownership
  policy in `LumoBackupTransaction.java`: complete and safe native reset.
- `scripts/build_play_bundle.sh` and narrowly related release tests: local
  Flutter bot environment and verified native-candidate reuse.
- Separate bundletool size inspection: scope and files to be recorded when
  implemented; no estimated result is claimed before measuring an actual AAB.
- `docs/release/2026-11-30/`: shared coordination and bounded evidence.

Learning content, learning workshop views, Baby LUMO/tutor, data-flow/license
documents and store copy are allocated to Team B. Team A preserves their
current implementation and integrates their reviewable handoff later.

Main and existing working branches remain unchanged. The current checkout was
created separately; older dirty local checkouts and original assets were not
modified. The source checkout starts sparse to avoid downloading large binary
assets for code-only checks. It is not a complete build-resource snapshot.
