# Historischer Wiederherstellungscheckpoint – erste Welle 2102

**Historische Momentaufnahme vor dem anschließenden 2103-/2104-Abschluss.** Die darin genannten nächsten Schritte wurden später teilweise umgesetzt und neu geprüft. Maßgeblich für den aktuellen Kandidaten sind `VALIDATION.md` und `docs/44_integration/SESSION_HANDOFF.md`; die folgenden ursprünglichen Angaben bleiben als Wiederherstellungsprotokoll erhalten.

29 November 2026. Environment reset after the first verified checkpoint. The source tree af6bdda7eeeb26b54bfaac198298fd033a7640af remains durable. This build candidate adds only consistent 2102 manifests and the reviewed isolated-branch workflow entry. Main is unchanged.

Verified before reset: 68 workshop/generator/cross-grade tests; 17 Baby/layout/capture tests; 54 targeted audio transport/ownership tests including the new playback owner fix (these groups overlap and must not be added as unique test counts); 24 Python build contracts. Global analyzer: zero errors, five existing warnings, 306 informational findings. Actual logs and screenshots are in docs/nextgen_refresh_20261129/evidence.

The later six-model workshop wave and whole-utterance completion correction are not part of this verified candidate. Separate recovery branches preserve reconstructable edits, marked WIP until compilation and regression checks pass.

Godot material draft is PR #233. Exact source 0ca8ab162cc202946f6e2f7b5238be4dc0eddd36 passed nine actual GL comparison captures in run46271419913. Runtime mesh/driver/parts/evolution checks passed in run46271424973. This is not Android or physical-device acceptance. Flutter native pin remains 76e9.

Next: finish the full2102 build and actual Android gates; restore and test recovery branches; validate pilot vehicle source and all remaining visual/learning production tasks. No unverified APK URL or completed overall refresh claim.
