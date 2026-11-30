# Pure-Dart continuity check

## Exact inputs

Original: `Ullmann27/lumo-lernen@2f8c667041303768eedf3cf308c98bc511a7101e`.
Candidate: `d079573df7c4b25fe2483c765596c943a852ac3e`, tree `b92e4fc0494571fcb77a831347086516208411d8`.

The separate `base/` and `candidate/` folders contain the complete 25-file pure-Dart dependency closure of the catalog. Every original file was compared with the original `BASE_SOURCE.json` byte count, SHA-256 and Git blob. Every candidate file was compared with the complete, non-truncated GitHub tree at the exact candidate commit. `SOURCE_BINDINGS.json` records both inventories. These are isolated copies. The product checkout and existing tests were not edited.

## What the checker executes

- Match every original guide by unique ID and preserve the relative ordering of all 40 original guides. Additional explicitly authored IDs are allowed and reported; candidate count is not replaced with a guessed expected count.
- Compare grade, subject, unit, title, goal, every main step including its model labels, mistake, challenge, accepted answers, answer explanation, case sensitivity and extension flag exactly.
- Keep all prior model IDs, with only the explicitly requested `guide-g2-place` binding to `place-value-thirty-four` allowed.
- Execute original and candidate `accepts` methods on each original answer and a shared corpus of punctuation, whitespace, case, invalid suffix and unknown inputs.
- Independently specify positive and negative expectations for ordinary content, writing-sensitive punctuation/case, punctuation-only input, decimal comma and non-transliterated German spelling.
- Exercise the actual 34/52 guide's targeted wrong-answer hints, right-answer priority, unknown and empty inputs. Separate synthetic guides prove that a hint overlapping a right answer cannot turn it into an error, and that case-sensitive hints keep the writing contract.

This is catalog/answer logic only. It does not prove layout, lifecycles, writes, media, Android installation or full product acceptance. The separate widget test draft is still required for those specific UI contracts.

## Status and execution

Actual approved run: **1,361 checks passed, zero failures**, original40/candidate40, process exit0. Runtime1.156702731s; maximum child RSS255,712KiB. The original SDK reported `Dart SDK version: 3.12.2 (stable) (Tue Jun 9 01:11:39 2026 -0700) on "linux_x64"`; its executable hash is recorded in `../pure-run-d079-v1/execution.json`. Both test sources also passed formatting and a subsequent zero-change format check. No Flutter engine, package download, widget execution or Flutter type analysis occurred. The `execution:not_run` field in `SOURCE_BINDINGS.json` is the unchanged historical preparation record; actual execution is recorded separately and binds that exact manifest hash.

To reproduce in a separately authorized slot, use the existing verified Dart executable with:

```sh
python -B run_pure_dart_check.py --dart /absolute/existing/dart --output /absolute/fresh/review-result
```

The wrapper hashes all 50 imported source files before and after the run, captures the original Dart log and a source-bound execution receipt, rejects an existing output directory, and records nonzero/exception outcomes as failures. It does not reinterpret a compiler error as a pass. The Dart result itself refuses to overwrite an older result file.

Further negative-run validation should mutate only a separate copy of this review fixture, keeping the original inventory and candidate unchanged. A main-step edit or weakened writing comparison must make the actual checker fail; such an intentionally changed fixture must never receive the real candidate's identity.
