# Audio loop gate integration — 2026-11-29

Imported only the gate and strict cleanup additions from host
`26251284f14943ff6741ab3f7af9ef27f03e3811` onto the four-chat integration.
Its version/pin/build requests were not imported.

- The existing ARM64 APK-PCK audio loop now also executes the external
  `kart_motor_loop_bounds.gd` probe and requires
  `[KartMotorLoopBounds] PASS` through the unchanged strict runner.
  The 120-second gate remains; the native probe has a 100-second work budget.
- The exact native source
  `b28667005e1db285c69b4142565b11c23b86ad12` joins the narrow recovered-import
  allowlist. The earlier fleet source and all existing entries remain.
  No cleanup path or GLB/PNG/UID/dirty-source check was relaxed.
- The existing PCM preservation regression already iterated every audio/fleet
  pin. Adding the new SHA to that tested tuple applies the complete contract to
  this source too, including preservation of tracked and unknown WAV imports.
- Both full native Git trees were freshly fetched without truncation. The four
  allowed original assets match exact type, mode, byte size and blob SHA; the
  third-party notice blob is unchanged. The upstream evidence is preserved.

Verification: all 22 Python import/version tests passed; all 33 workflow Bash
blocks parsed; all seven jobs and every new reference-course/catalog/record/
rival/whole-race PCK gate remain; version, native pin and request files are
unchanged. Raw regression and static-check results are alongside this report.

The new native loop probe still needs execution from the final combined APK
resource pack. This host change adds the mandatory gate and does not claim its
future result. The final combined native SHA also needs its own exact identity
review and allowlist entry when the integration lead selects that pin.
