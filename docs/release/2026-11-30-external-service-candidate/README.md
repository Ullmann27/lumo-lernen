# External-service candidate gate — implementation handoff

## Decision and source binding

The release candidate uses local learning assistance. No external chat, generated-task or alternate speech provider has been approved for this candidate. An old parent preference, custom URL, parent token, successful health response or Android `family` distribution flag must not grant that approval.

Implementation base: Team B `8046097e3bce3f1fb9852cac851163b7e385e78d`.

Product checkpoint: local `6f1c315e5422e09d57f1b452028f17dc9a73a444`. Root preserved its identical Git tree `827b5ef081853f187d7acaf81419710810533b0a` remotely as `3fca565b8a57d3e2c2d62ee888e4d55920662b1c` on `release/team-a-external-ai-gate-20261130`.

Source/test freeze before this documentation commit: `136ef156213c54e1bde6f4d50d2c5fed23869961`. Its only change after the product checkpoint fixes the new test's use of `LumoVoice.speak`, which returns `Future<void>`. No product bytes changed after the product checkpoint.

Final Team B subsequently handed off `58759111f3c3d7d4f4cb1e3d3406f8977623a496` (product checkpoint `34a9a3eda60d5a807db025509e1305eb6308a82e`). This patch has not itself been rebased onto that final source. Root is responsible for one integrated source and test run. A read-only comparison found only two overlaps among this patch's pre-existing files: `lib/core/lumo_ai_proxy_client.dart` and `test/ai_transport_regression_test.dart`. The Team-B delta there contains formatting/block-brace cleanup and the already type-guarded `c.toString().trim()` cleanup in task parsing. Preserve that final Team-B work during integration.

## Implemented boundaries

| Entry or consumer | Effective candidate behavior |
| --- | --- |
| `LumoAiProxyClient.isConfigured` | False even when a restored parent preference is true. |
| `ask`, `fetchTaskBatch`, `parentSmokeTest` | Return a local result before constructing an HTTP client. |
| `checkHealth`, `warmup` | Cannot wake, probe or validate an unapproved provider. |
| `LumoSulafatClient.synthesize` | Rejects before constructing an HTTP client, including with a syntactically valid synthetic parent token. |
| `LumoSpeechReadiness.check` | Local unavailable status before HTTP construction. |
| Dynamic `LumoVoice` request | Gate occurs before calling a parent-authorization callback. Existing recordings and local voice remain available. |
| `AiTutorService.refillIfNeeded`, `takeNext` | Unapproved generated tasks cannot be fetched or consumed. |
| `LearningContent` | Draft hydration, asynchronous scope recheck and next-task selection require effective approval. Stored draft bytes are retained. |
| Parent settings, report and insight dashboard | Show the local learning-help variant; the candidate has no user control that can enable these external providers. |
| Child agent header | Uses effective configuration, so old preferences cannot display an online availability claim. |

`LumoExternalServicePolicy` is immutable, defaults closed and has no preference or build define for approving a provider. The sole alternate policy is an explicit test zone. It requires actual assertions, a non-product runtime and a non-profile runtime. It accepts only HTTP endpoints whose literal host is exactly `127.0.0.1` or `::1`, without credentials. It accepts no DNS name, public host or HTTPS provider. The normal candidate remains closed outside that zone.

All seven existing AI/speech HTTP-client construction paths force `DIRECT`; all associated requests disable automatic redirects. Thus authorized loopback transport regressions cannot broaden their allowed destination through a configured proxy or HTTP redirect. No application startup or settings path calls the test-zone entry point.

The existing positive transport assertions are preserved behind explicit loopback test wrappers. Candidate-negative tests are outside that wrapper. Existing fake-response tests explicitly advertise their fake configured state; their purpose remains lifecycle, privacy and rendering regression coverage, not provider approval.

## Local behavior and limits

Local exercise generation, the local companion/brain, local visual aids, existing recordings and the local voice path remain in place. The patch preserves stored parent choices and AI-task cache entries, while preventing their use as release approval. It does not erase caches to conceal an old-data path.

The Team-B base already makes the visual-aid service and teacher image display local. That prerequisite must remain present in the final integrated source; the policy patch alone is not a replacement for Team B's changes.

This is not a claim that the entire application has no network or data processing. Updates, multiplayer and other separately scoped services are outside this gate. Android system microphone behavior, device services and MLKit require their own documented acceptance. The independent Android agent reported an existing on-device-only recognizer contract and its separate JVM checks; this handoff does not turn those checks into a real-device, operating-system or MLKit certification.

No key, provider, infrastructure, version code, native pin or production signing setting was changed.

## Verification actually performed

| Check | Observed result and limit |
| --- | --- |
| Pure-Dart policy probe with assertions | Passed. Explicit loopback zone works; candidate remains closed outside it. |
| Same probe without assertions | Passed: test-zone entry is rejected. |
| Same probe with `dart.vm.product=true` | Passed: test-zone entry is rejected. This is a Dart mode-boundary probe, not an Android release build. |
| Same probe with `dart.vm.profile=true` | Passed: test-zone entry is rejected. |
| Same probe with an unrecognized external-AI define | Passed: the define does not approve any provider or unlock the normal candidate. |
| Dart formatter parser at `6f1c315e` | Exit 0 for 31 changed Dart files with `--output=none`. This checks parsing only, not type correctness or runtime behavior. |
| Independent static review | Android reviewer found no new P0/P1 in the product gate, confinement or old-draft flow. A child-header availability mismatch was identified and fixed before the checkpoint. Reviewer also inspected the new negative-test fixtures. This is a static result. |
| Flutter attempt 01 at `6f1c315e` | Failed compilation in the new test because a void speech result was used as a boolean. No tests passed. The test-only error is fixed in `136ef156`. The stalled run was stopped; raw failure output remains. |
| Flutter attempt 02 at `136ef156` | Incomplete, no test verdict. The custom log parser did not handle Flutter service-event JSON arrays. The parser is corrected in the supplied runner. No successful test claim is made. |
| Flutter attempt 03 at `136ef156` | Blocked before Flutter: three stable samples at or above 2 GiB available memory were not reached within 45 seconds. |
| Flutter attempt 04 at `136ef156` | Stopped during the resource wait, before Flutter, after Root selected a single final integrated test checkout. |

The Flutter suite, new negative network tests, redirect/proxy regressions, candidate widget captures and actual preserved-draft navigation have **not yet passed an executed run in this handoff**. Their code is ready for the integrated run. Do not promote this handoff to Android, APK, store, complete-offline or production acceptance.

The 2-GiB start threshold and 900-MiB runtime reserve were not lowered. A temporary attempt to move the agent's generated test cache between `/dev/shm` and `/tmp` did not improve memory because both are tmpfs. The mistake is recorded. After another full hash comparison, only that reproducible 137,950,815-byte generated cache was discarded. All original source, assets and failure records remain. Other projects' processes and files were not stopped or removed.

## Pending integrated run

The `runner/run_focused.py` copy records the exact 20-file targeted suite, resource guard and machine-log processing. Its original paths and source base are intentionally retained as provenance. Root should bind the selected test list to its final integrated checkout, package configuration, source hashes and tool versions rather than run this historical path blindly.

The three new tests cover:

- Zero HTTP-client construction through direct entry points, enabled restored preferences and a valid synthetic parent token; zero parent-auth callback invocation for unavailable alternate voice.
- No DNS/public endpoint expansion from the controlled test zone; actual local redirect servers and forced direct connections for every transport.
- Accurate parent and child availability at narrow widths; original cache bytes retained and a valid saved AI draft not selected or consumed through real lesson next-task navigation.

The preserved-draft fixture has been independently inspected: `local_candidate_1` matches the real cache key for child `Candidate`, grade 1; `quickPractice`, subject and `Alle` select the applicable path; AI IDs survive in `legacyId`. Cache-byte and fresh-count assertions catch old draft consumption even if a generated prompt happens to match a local prompt. Runtime execution remains required.

Source hashes, tool binding, raw partial logs, resource samples and explicit unsuccessful verdicts are in this directory's evidence. No screenshot was generated or claimed by the unfinished runs.
