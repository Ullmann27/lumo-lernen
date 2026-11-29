# Opened-hull LOD package contract

This verifier is a preparatory export gate for the separate `assets/kart/production/tail_passage/lod_families.json` registry. It does not change the pinned Godot source, the existing Meshy manifest, the application version, or the active APK export path.

## Explicit input and scope

Run `scripts/validate_driver_lod_families.py` against an already reviewed Godot checkout. `--manifest-sha256` is mandatory: the caller supplies the exact reviewed SHA-256 of the registry. There is no accept-latest or unpinned mode.

```sh
python3 scripts/validate_driver_lod_families.py \
  --godot-root "$GODOT_REVIEWED_SOURCE" \
  --manifest-sha256 "$REVIEWED_LOD_MANIFEST_SHA256" \
  --output build-proof/driver-lod-package.json
```

The default inventory is the 14 existing Meshy near-hull designs, each with two derived levels. This is 14 original-material near files plus 28 geometry-only LOD files; it does not claim to cover the other ten Fleet-only designs. `--designs=comet` is available for an isolated review and its report explicitly says `selected_designs_only`. A partial registry cannot pass the default full-inventory invocation.

The accepted schema is version 1, revision `opened_hull_coherent_lods_r02`. The checker reads the actual files and verifies registry digest, exact inventory and paths, absence of symlinks, GLB container sizes, file hashes, embedded original image hashes, near clearance revision, material surface ordering, actual triangle counts and index storage, matching embedded source provenance, and the absence of duplicated/redirected LOD textures. LOD provenance must identify the same near file, source material JSON, embedded images and surface slots. Authoring digests and Blender 4.3.2 provenance remain recorded. Material names must agree, but placeholder coarse materials are not interpreted as proof of live Godot material sharing.

The existing `assets/kart/production/meshy/manifest.json` remains a separate contract with its existing structure. When reviewed near files are eventually adopted, only their genuine size/SHA entries may change. The LOD registry receives its own explicitly reviewed digest. Do not reinterpret the old Meshy manifest as an LOD inventory or silently accept a generated registry after export.

## Verification performed for this helper

The local Python standard-library suite passed 16 tests using small real GLB containers generated solely as test fixtures. It verifies a valid partial and full inventory, and rejects stale registry/file hashes, missing levels, traversal and symlinks, texture duplication, mismatched surface/material ordering, wrong source provenance, altered image claims, truncated accessor storage, out-of-range indices, duplicate JSON keys and non-finite JSON numbers.

```sh
python3 -m unittest discover -s tests -p 'test_driver_lod_contract.py' -v
```

These fixtures are not production vehicle assets. The current Comet authoring review is independent, and no completed 14-family registry digest has been selected here.

## Integration still required

After the actual Comet and fleet candidates pass their required engine/geometry/image checks, pin the reviewed Godot commit and registry digest together with the unchanged-or-explicitly-updated near-hull manifest digest. Invoke this checker before the existing import/export step, archive its JSON with the APK provenance, and preserve the existing dirty-source, engine-version, PCK, signature and device-tour gates. This helper has deliberately not been wired to an unfinished candidate.

`STATIC_PACKAGE_CONTRACT_PASS` certifies source-package consistency only. The report explicitly leaves engine import, live material-instance identity, skin/seat/pedal clearance, visual acceptance and device performance false. Those remain separate real Godot and Android checks. No APK or Fold7 performance result is produced by this helper.
