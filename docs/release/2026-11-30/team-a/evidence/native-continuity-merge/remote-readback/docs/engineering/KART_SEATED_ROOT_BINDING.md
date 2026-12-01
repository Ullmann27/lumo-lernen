# Kart seated Root binding

The original standalone celebration raises the original actor's Root. The kart adapter previously restored seated leg rotations and corrected the feet to fixed pedals while retaining this stand-up Root translation. Direct decoding of the unchanged GLB establishes a 26.903805 mm model-space Root rise at the previously captured 0.6-second sample; local Pelvis translation is constant. The actual Godot sample agrees with that decoded original channel.

## Correction

The adapter caches only the actual Root pose position after the existing initial `kart_seated` sample and restores that translation after subsequent kart animation samples, clip switches and Reduced Motion sampling, before existing contact IK.

Original GLB and animation resources, Root rotation/scale, limb proportions, seat/pedal/grip markers, chassis and strict geometry verifier are unchanged. The standalone actor retains its original celebration displacement. Existing Reduced Motion behavior remains intact, including holding the pose and rejecting new decorative gestures. A failed bind is freed by the actual vehicle caller.

## Actual targeted RED/GREEN

The same final regression and fixture ran on the exact original model in Godot 4.6.3. The existing imported 9616 worktree was reused; this was not a fresh complete build or independent provider test.

| Check | Original adapter | Corrected adapter |
| --- | --- | --- |
| Exit status | 1 | 0 |
| Checks | 63 | 63 |
| Failures | 6 Root-binding failures | 0 |
| Maximum seated Root world-position drift | 42.4058437347412 mm | 0 mm |
| Original standalone Root rise at 0.6 seconds | 26.9038081169128 mm model-space Y | unchanged |
| Original head gesture in non-reduced cases | 0.039649710059166 rad | unchanged |
| Maximum supporting-hand fixture error in the successful run | — | 1.14359008148313 mm |

The regression covers moving finish animation at 30, 60 and 120 Hz; parked finish; menu celebration; direct visual advancement; gesture clearing; pause; and Reduced Motion. Initial test-harness assumptions incorrectly required decorative animation while Reduced Motion was enabled. Those historical sources and failed logs are retained; they are not counted as product defects. The accepted matched comparison is `red-confirmed` versus `green-confirmed`.

Exact hashes:

- Adapter before: `e7ee9141f00e7db3e90c2af79b8c3841ac63127e927046fdc4de00a21f9d0e1a`.
- Adapter after: `a89b7709689d9589554880863c6750c867a0d64e3261a0ae1908b716b5aacff5`.
- Identical test: `fdc1b78cfcf77b457df225276c543431ea74a34e81fbefe46f2590884278acad`.
- Identical fixture: `41bd9d32488ae05a4f2cda9047508f765aaa45c31d174ac261c46abf3044a3b8`.
- Unchanged original model: `e14aea79eb9918f5184c8ded64e8c1343bf71f553772a4f59298ada6862d9524`.
- Godot 4.6.3 executable: `f64d4ed19fc9df9440321653fcc80df8c6e365ba7b6de0a29e2cfa9fa71bfeb3`.

Complete raw process receipts, reports, logs, all harness versions, original/candidate source bytes, applied patch and before/after restoration inspections are permanently preserved in [evidence commit 1cff820b11f395725cca19ef67f8854629c45fe3](https://github.com/Ullmann27/lumo-godot/tree/1cff820b11f395725cca19ef67f8854629c45fe3/docs/evidence/kart-driver-clearance-round5-20261130/root-binding/runtime-red-green). All 26 files were fully read back and matched to their uploaded bytes. The existing production checkout, original export worktree source and previous PCK were left unchanged by the temporary test.

Run the limited regression with:

```sh
Godot_v4.6.3-stable_linux.x86_64 --headless --path /isolated/native-worktree --script res://scripts/tests/kart_seated_root_regression.gd -- --output=/fresh/root-regression.json
```

## Acceptance boundary

This fixture establishes seated Root anchoring, preservation of the original standalone clip and upper-body gesture, plus supporting-hand contact against the fixture grips. It does not establish actual upholstery contact, acceptable vehicle geometry, complete 27-pose/24-design BVH, rendering, full GitHub/GitLab gates or game acceptance.

Changing the kart pose invalidates earlier pose-specific candidate geometry assumptions. Fresh captures and unchanged complete geometry/contact/visual checks are required before any geometric candidate is activated. No rejected seat model or other production resource is replaced by this correction.
