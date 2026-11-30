# Kart opening: host integration draft

Status: SOURCE CHECKPOINT ONLY. No APK, Flutter widget pass, Android launch or full release acceptance is claimed for this draft.

This isolated branch starts at host `e0a3c7eef5b9fbce1eb2f8f9be7495bb50708d13` (candidate 0.15.23+2110). It preserves the current native pin `9616e292c468cea6022351d0eae527248b30d3bf`, the family/test package, original signing configuration, resources and saved-game handling. The matching new native cinematic implementation is a separate work in progress; the current pin does not include that implementation.

## Existing launch route

After successful reward saving and profile/daily-limit validation, the Kart opening phase shows an opaque black frame. The launcher awaits the actual end of the rendered frame and checks ownership and the daily limit again before invoking the existing `launch3D` MethodChannel. The original saving/preparing phases and real errors remain visible.

The film is requested only for Kart when app reduced animations, calm mode and the system disabled-animation preference are all false. The final loaded preferences reach the overlay and the existing launch options through the same Activity. A false film request remains explicit for Kart. No new channel, Activity or ready event is introduced; the existing native-return future and all cleanup paths remain authoritative.

The private Godot Activity theme uses a black window background and disables the platform preview window to avoid a coloured or icon splash between the painted Flutter frame and Godot. The shared private-engine theme also supplies the black window background for other native games; their existing actual loading interfaces remain unchanged.

## Matching native contract

The native follow-up accepts boolean `kartOpeningFilm`, shows black during genuine ResourceLoader work, preserves error/retry/back controls, and consumes the film once per fresh Kart entry. The planned sequence and media require independent native tests and a new common source/PCK checkpoint before this host branch is incorporated into a new APK.

## Verification observed before the execution environment disconnected

- The modified Python preparation regression `EmbeddedAndroidTest.test_same_package_private_engine_repeatable_preparation` passed against a real temporary generated manifest/theme, including the black background, disabled preview, existing private Activity and repeatable preparation.
- Dart 3.12 parsed all four modified Dart source/test files with `dart format --output=none`; this was a syntax/formatter check, not analysis or widget execution.
- The additional widget regressions cover actual black-frame handoff, pointer absorption, unchanged non-opening/reduced-mode states, return cleanup, and profile invalidation during the new awaited frame. These regressions have not run.
- No Flutter, Gradle, emulator, Android phone or native renderer was executed for this draft.

The runtime became unavailable before the final remote checkpoint. The seven file contents were recovered from the saved exact base files and stored edit patches; the Dart token streams were checked against the already parsed backup. No product pin, package/signing identity or version reservation was changed.
