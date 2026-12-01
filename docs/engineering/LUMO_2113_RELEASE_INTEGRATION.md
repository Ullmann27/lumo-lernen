# LUMO 2113 — release-quality integration audit

No release, no store publication, no main merge. 2112 must finish successfully before 2113 APK production. Existing family package and signer unchanged; direct-distribution work must not switch package or signing implicitly.

## Verified source recovery
- Both 2111 build/export commits are ancestors of this branch: 1407cb669dbd7f3d115bd8ed2457649fdc6d93a0 and b19ae6e02e8d19e521a9eef15f52c0cad941dd4d.
- 2112 host 057d4466e83ab8bd8a057c00f7d2a7ea9b1ef6f0 is preserved.
- Native 2113 d406333c88fd9d4dd701b34ef15bbf46263110ac changes only the rendered Fold pause-layout test watchdog, 180→600s. Assets and scripts trees identical to bf49931c0354a4b97c7b35b6dcfa682201c73cd7.
- GitLab 2112 job 18533994939: native PCK boot PASS (28 checks), JumpTests PASS, KartTests PASS, candidate policy PASS; failed in real-render pause layout at 180s. Retry pipeline 3138589248 uses unchanged product sources and bounded controller-only time budget. No APK verified yet.

## Branch review evidence
- GitHub live ref census before native 2113 creation: 944 host and 412 native branch refs. GitLab projects 88341389 (505), 88341388 (148), 89650561 (381) are private and need separate mirror checks; census is not proof of synchronization.
- Confirmed by GitHub compare: host #550, #566, #573, #574, #577, #555 and current Grok abnahme/media-tool changes are already ancestors; native #233/#234/#235/#236 are already ancestors, including 24 motor voices and 20 tracks.
- Native #252: old 480s import change present; current Jump test uses shared teardown including release_audio; actual 2112 JumpTests PASS. Do not copy obsolete test helper over newer teardown.
- Host #530: newer #588 documented equivalent tutor functionality; current visual tutoring code is newer. #557: original Baby-LUMO conversation avatar and controller present, current playbackRequestRevision guard stronger; verify remaining paths before closing.
- Native checkpoint/team-a-native-preparation-20261201 differs only in historical evidence documents; retain them, do not claim new runtime acceptance.
- Host #571 and native checkpoint/lumo-offline-intro-20261130 are divergent paired cinematic work. Native frame rendering succeeded, but film quality/full release not accepted. Do not enable a black-only handoff or treat it as ready. Needs actual compatible integrated native/host checks and visual acceptance.
- prep/lumo-direct-launch-20261201 integrated into the 2113 history: all five existing file blobs exactly matched its original parent and three new files were absent; all eight source blobs and original file modes copied without overwriting newer work. The direct package and private certificate remain opt-in, never activate in the family preview build. No release signer supplied or created. Full Flutter/Android and direct-channel security checks remain pending.
- Website branches are separate web deliverables, not Android gameplay changes; no silent replacement or deletion.

## Full-history audit
tools/release/audit_release_refs.py inventories every supplied branch/PR ref; groups exact heads, tests ancestry, compares the changed paths of divergent heads against the candidate (file mode and blob SHA). All unresolved differences remain review_required, including historical or unrelated roots. A changed-path match is source evidence, not runtime acceptance. A failed gate must lead to explicit path-by-path review and corrected source, not branch deletion or marking everything integrated.

The script passed a local real-Git fixture for ancestor, identical independently committed patch, conflicting branch, and fail/pass gate behavior. SHA256 b11c0a9e9d7a6a220531c5368a037c6c9d1c8fafce6449e73c8e1dca16d5c4d9. No Flutter or Godot SDK in local audit environment. Full repository audit still required.

## Acceptance
No 2113 APK production until 2112 success and the full relevant-branch review is complete. Require exact native/host pins; complete existing Flutter, Godot, package/signature, device, save/update and provider gates; release-quality evidence and appropriate store/privacy/signing review. Do not represent preparation as a final release.

## 2112 compact selection recovery (new checkpoint)

2113 inherits actual 2112 compact fleet layout correction (c5655a96149054eb8e4e8f21aaed73e7519fe655, native fcfef4b398e876bc0c7a0805d671e46e1e1681c0, tree 4f0941954ec16de05305285992cef74ac210f498). Failure job 18534813007 showed clipped kart cards in six cases; the new shared toolbar frees drawer height and retains all 24 cards and 48/72/90dp minima. Test assertions extended, no bypass. All native assets unchanged. Corrected 2112 pipeline 3138742587 is running; 2113 release audit must be rebound to current heads and no 2113 APK before 2112 success and closure of relevant branch differences.

Earlier audit pipeline 3138657128 applies to older heads only; its results cannot approve this revision.
