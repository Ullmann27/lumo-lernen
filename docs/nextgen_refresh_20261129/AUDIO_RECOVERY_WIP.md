# Audio-Abschluss – erfolgreiche Wiederaufnahme und historische Rekonstruktion

Date: 2026-11-29.

## Restored-workspace verification completed

The recovery candidate was materialized in the restored workspace and its outstanding audio work was completed. A fresh combined run of **96 tests passed**; the full output is in [audio-completion-regression.log](evidence/audio-completion-regression.log). This validates the current local source after restoration, not retrospectively the original recovery commit.

The expanded controller/native-contract file now covers **11 tests**, including native pause/resume errors and the rule that a learning audio frame cannot announce whole-answer completion after its first segment. The widget/native-contract test mounts **five separate conversations inside one widget-test clock**: complete multi-segment reply, failed second segment, explicit Stop, profile change, and a single microphone tap without continuous opt-in. All five scenarios passed. The remaining tests exercise existing voice, clip, context, owner-lifecycle, recognition, readiness and privacy contracts.

The fixture defects were resolved without broadening the production speech architecture: the event listener returns void; audibility is explicitly mocked; assertions are made outside mock-native callbacks; native cancellation is drained in the widget clock; and the process-wide player is not carried into a retired fake clock. Pause/resume transport errors also invalidate a later completion of a recorded source.

These are simulated native-method/event tests and Flutter widget tests. They are not evidence of physical Android microphone recognition, audible speaker output or acoustic echo cancellation. The original recovery history and previously failed attempts are retained below for traceability.

## Historischer Wiederherstellungsstand (vor den oben bestandenen Prüfungen)

Die nachfolgenden damaligen Einschränkungen und Fortsetzungsaufträge sind als historische Dokumentation erhalten. Sie beschreiben den isolierten Wiederherstellungscommit, nicht den später geprüften Integrationsstand. Die oben genannten 96 Tests und der separate Baby-Lumo-UI-Bericht bilden den aktuellen Abschluss.

### Status and provenance

This is an isolated recovery candidate based on **af6bdda7eeeb26b54bfaac198298fd033a7640af** (base tree **674b08e95ba68befe88a5f96b35da8f411765f31**). The development executor became unavailable and was recreated with an empty workspace. The additional local changes had not yet reached the previously secured refresh branch.

The files here were **reconstructed from the recorded source-method outputs and successful patch contents**, then applied to the exact remotely retained baseline. This is not a claim that the original uncommitted filesystem bytes or their hashes survived. No refresh branch, main branch, Godot pin, release manifest, parent permission or continuous-conversation default was changed by this recovery.

**Do not describe this reconstructed commit as tested or release ready.** It requires a fresh formatter/analyzer/test run in the restored development environment.

## Concrete defect addressed

The Agent used a global completedPlaybackCount increase plus the latest request revision as proof that its whole answer had been spoken. This admits at least two false positives:

1. An older, already playing source finishes during a newer request's preflight, while that newer preflight subsequently fails.
2. The first generated segment finishes, while a later segment of the same answer fails.

Either count increase could incorrectly allow the explicitly opted-in microphone loop to reopen. A native clip completion is not a whole-answer completion receipt.

## Reconstructed code

- **lib/core/lumo_voice.dart**
  - Existing Future<void> speak and speakAndWait APIs remain callable.
  - New speakAndWaitCompleted returns a bool for that complete request.
  - Native source completion uses Completer<bool>; native onComplete resolves true, while Stop, watchdog, failed start and cancelled preparation resolve false.
  - Local and dynamic synthesis require every generated segment to complete.
  - Success additionally requires the same current request revision, speech generation and enabled state.
  - The previously secured playbackRequestRevision attribution remains in force.
- **lib/core/lumo_conversation_controller.dart**
  - Existing speak remains Future<void>; new speakCompleted exposes the whole own answer result.
  - Validates conversation generation, utterance, current audio request, context revision and learning identity before returning success.
  - Learning audio frames stop using the global completion count. Earlier segment completion alone does not publish whole-answer completed.
  - Playing/paused frames from a foreign source are ignored even while a newer request owns preflight.
- **lib/features/agent/lumo_agent_content.dart**
  - Only _applyReply is changed: the existing opt-in loop consumes speakCompleted's request-specific bool.
  - Microphone default, explicit start, generation, task/profile, route, permission and assessment gates are retained.
  - Existing proxy injection is part of the retained baseline.
- **test/lumo_conversation_playback_ownership_test.dart**
  - Reconstructed eight-case controller/native-method contract suite.
- **test/lumo_agent_half_duplex_completion_test.dart**
  - Reconstructed five-case widget/native-method suite. Its previous attempted run was not successful; see below.
- **test/helpers/lumo_native_audio_harness.dart**
  - onListen now uses a void block to store its sink. The former expression returned MockStreamHandlerEventSink, which cannot be encoded as a native reply. This narrow fixture fix had not run before executor loss and is unverified in this candidate.

## Observed evidence before the executor failure

These results belong to the **earlier local working tree**, not automatically to this reconstructed commit.

The eight-case controller/native test completed with:

```text
00:00 +0: (setUpAll)
00:00 +0: a pending reply cannot adopt an older asynchronous native start
00:00 +1: only confirmed own playback drives the avatar across pause and finish
00:00 +2: foreign completion during failed preflight is not answer completion
00:00 +3: complete answer succeeds only after every own generated segment
00:00 +4: a later segment failure invalidates an earlier completed segment
00:00 +5: stop cannot finish a pending multi-segment answer
00:00 +6: profile change cannot finish a pending multi-segment answer
00:00 +7: mute cannot finish a pending multi-segment answer
00:00 +8: (tearDownAll)
00:00 +8: All tests passed!
```

The three production files had an analyzer run with no errors/warnings; reported infos were the existing typed_data import and brace style suggestions.

The new widget suite began with **opt-in microphone loop: complete answer** and failed before the environment disappeared:

- Platform stream error: **Invalid argument: Instance of 'MockStreamHandlerEventSink'**. The fixture change above addresses this observed cause.
- A subsequent condition failed with listens=1, synthesis=2, VoiceStatus.error and the local-synthesis unavailable message. Its cause is **not yet established**. Do not assume the fixture fix also resolves it.
- No successful widget-loop result, whole speech-suite result, APK result, physical microphone result or audible device proof was obtained for this additional wave.

The already secured first playback-ownership fix had a separate 54-test result reported before this completion wave. It does not validate the new completion logic.

## Required continuation

1. Materialize this exact branch locally without replacing the secured refresh checkout.
2. Run dart format and dart analyze on the three changed production files and both new/expanded tests.
3. Run the eight ownership/completion cases and the five widget cases. Resolve the second synthetic-audio failure and any fake-clock/native-event lifecycle problems explicitly. Native events and PCM remain test fixtures.
4. Run the existing voice request-ownership, conversation owner-lifecycle, clips, free voice, speech-listener and conversation-context suites together with these tests.
5. Independently review API compatibility, profile/lifecycle cancellation, and a successful full multi-segment loop.
6. Only after these gates consider promotion to the existing isolated refresh branch and the Android candidate build.

Suggested targeted command after restoring Flutter and dependencies:

```sh
flutter test --no-pub \
  test/lumo_conversation_playback_ownership_test.dart \
  test/lumo_agent_half_duplex_completion_test.dart \
  test/lumo_voice_request_ownership_test.dart \
  test/lumo_conversation_owner_lifecycle_test.dart \
  test/lumo_voice_clips_test.dart \
  test/lumo_free_voice_test.dart \
  test/lumo_speech_listener_plugin_boundary_test.dart \
  test/lumo_context_conversation_test.dart \
  --reporter expanded
```

## Deferred child-facing header adjustment

No child-facing header/safety-panel change is included. The planned small UX improvement remains: a friendly Lumo title and learning invitation, concise truthful status of a verified online answer, reachable parent controls, and technical explanation behind a clear details affordance. The full-voice completion fix has priority. Any later UI adjustment requires the existing phone/small-cover/Fold/text-scale tests and regenerated real Flutter raster captures.
