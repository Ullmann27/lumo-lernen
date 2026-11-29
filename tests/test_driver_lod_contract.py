"""Exercise the package verifier with real small GLB files and corrupt variants."""
from copy import deepcopy
import hashlib
import importlib.util
import json
from pathlib import Path
import struct
import tempfile
import unittest


MODULE = Path(__file__).resolve().parents[1] / "scripts/validate_driver_lod_families.py"
SPEC = importlib.util.spec_from_file_location("driver_lod_contract", MODULE)
CONTRACT = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(CONTRACT)
PNG = bytes.fromhex(
    "89504e470d0a1a0a0000000d49484452000000010000000108060000001f15c489"
    "0000000b49444154789c636000020000050001a5f645400000000049454e44ae426082"
)


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def encode_glb(document, binary):
    encoded = json.dumps(document, separators=(",", ":")).encode()
    encoded += b" " * (-len(encoded) % 4)
    binary += b"\0" * (-len(binary) % 4)
    return (struct.pack("<4sII", b"glTF", 2, 28 + len(encoded) + len(binary))
            + struct.pack("<II", len(encoded), 0x4E4F534A) + encoded
            + struct.pack("<II", len(binary), 0x004E4942) + binary)


def fixture_glb(provenance=None):
    binary = struct.pack("<12f", 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1)
    binary += struct.pack("<12H", 0, 2, 1, 0, 1, 3, 0, 3, 2, 1, 2, 3)
    materials = [{"name": "OriginalPaint", "pbrMetallicRoughness": {"roughnessFactor": 0.7}},
                 {"name": "TailPassageInterior", "pbrMetallicRoughness": {"roughnessFactor": 0.9}}]
    document = {
        "asset": {"version": "2.0", "extras": {}},
        "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0}],
        "meshes": [{"primitives": [
            {"attributes": {"POSITION": 0}, "indices": 1, "material": i, "mode": 4}
            for i in (0, 1)]}],
        "materials": materials, "buffers": [{"byteLength": len(binary)}],
        "bufferViews": [{"buffer": 0, "byteOffset": 0, "byteLength": 48},
                        {"buffer": 0, "byteOffset": 48, "byteLength": 24}],
        "accessors": [{"bufferView": 0, "componentType": 5126, "count": 4, "type": "VEC3"},
                      {"bufferView": 1, "componentType": 5123, "count": 12, "type": "SCALAR"}],
    }
    if provenance is None:
        document["asset"]["extras"]["lumo_tail_passage"] = {"revision": "driver_passage_r02"}
        document["images"] = [{"bufferView": 2, "mimeType": "image/png"}]
        document["bufferViews"].append({"buffer": 0, "byteOffset": len(binary), "byteLength": len(PNG)})
        binary += PNG
        document["buffers"][0]["byteLength"] = len(binary)
    else:
        document["asset"]["extras"]["lumo_lod_family"] = provenance
    return document, binary


class PackageContractTest(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory(prefix="lumo-lod-contract-")
        self.addCleanup(self.directory.cleanup)
        self.root = Path(self.directory.name)
        self.near_document, self.near_binary = fixture_glb()
        near_raw = encode_glb(self.near_document, self.near_binary)
        self.near_path = "assets/kart/production/meshy/comet.glb"
        self.write(self.near_path, near_raw)
        self.family = {
            "design": "comet", "platform": "comet", "near_path": self.near_path,
            "near_sha256": sha(near_raw), "near_bytes": len(near_raw),
            "near_image_sha256": [sha(PNG)], "material_slots": [0, 1],
            "source_revision": "driver_passage_r02", "levels": [],
        }
        self.level_data = []
        for number in (1, 2):
            provenance = {
                "design": "comet", "level": number, "source_near_path": self.near_path,
                "source_near_sha256": sha(near_raw), "source_image_sha256": [sha(PNG)],
                "source_materials_sha256": sha(json.dumps(self.near_document["materials"],
                    sort_keys=True, separators=(",", ":")).encode()),
                "source_revision": "driver_passage_r02", "blender": "4.3.2",
                "generator_sha256": sha(b"fixture-generator"),
                "geometry_writer_sha256": sha(b"fixture-writer"),
                "material_slots": [0, 1], "shared_near_materials_required": True,
            }
            document, binary = fixture_glb(deepcopy(provenance))
            self.level_data.append([document, binary])
            raw = encode_glb(document, binary)
            path = f"assets/kart/production/tail_passage/lods/comet_lod{number}.glb"
            self.write(path, raw)
            self.family["levels"].append({
                "level": number, "path": path, "sha256": sha(raw), "bytes": len(raw),
                "embedded_image_sha256": [], "triangles": 8, "provenance": provenance,
            })
        self.registry = {"schema_version": 1, "revision": CONTRACT.REVISION,
                         "families": {"comet": self.family}}

    def write(self, relative, raw):
        path = self.root / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(raw)

    def manifest_hash(self):
        raw = (json.dumps(self.registry, indent=2) + "\n").encode()
        self.write(CONTRACT.MANIFEST, raw)
        return sha(raw)

    def verify(self):
        return CONTRACT.verify(self.root, self.manifest_hash(), {"comet"})

    def update_level(self, index=0):
        raw = encode_glb(*self.level_data[index])
        level = self.family["levels"][index]
        self.write(level["path"], raw)
        level.update(sha256=sha(raw), bytes=len(raw))

    def test_valid_package_is_explicitly_partial_and_not_engine_acceptance(self):
        result = self.verify()
        self.assertEqual(result["status"], "STATIC_PACKAGE_CONTRACT_PASS")
        self.assertEqual(result["scope"], "selected_designs_only")
        self.assertEqual(result["families"][0]["levels"][0]["triangles"], 8)
        for key in ("engine_import_verified", "live_material_binding_verified",
                    "driver_clearance_verified", "visual_acceptance", "device_performance_measured"):
            self.assertIs(result[key], False)

    def test_default_inventory_rejects_a_single_review_design(self):
        with self.assertRaisesRegex(CONTRACT.ContractError, "inventory"):
            CONTRACT.verify(self.root, self.manifest_hash())

    def test_all_fourteen_actual_families_are_required_for_complete_inventory(self):
        for design in CONTRACT.DESIGNS - {"comet"}:
            family = deepcopy(self.family)
            family.update(design=design, near_path=f"assets/kart/production/meshy/{design}.glb")
            self.write(family["near_path"], (self.root / self.near_path).read_bytes())
            for index, row in enumerate(family["levels"]):
                row["path"] = f"assets/kart/production/tail_passage/lods/{design}_lod{index + 1}.glb"
                row["provenance"].update(design=design, source_near_path=family["near_path"])
                document, binary = deepcopy(self.level_data[index])
                document["asset"]["extras"]["lumo_lod_family"] = deepcopy(row["provenance"])
                raw = encode_glb(document, binary)
                self.write(row["path"], raw)
                row.update(bytes=len(raw), sha256=sha(raw))
            self.registry["families"][design] = family
        report = CONTRACT.verify(self.root, self.manifest_hash())
        self.assertEqual(report["scope"], "complete_near_hull_inventory")
        self.assertEqual(len(report["families"]), 14)
        self.assertIs(report["engine_import_verified"], False)

    def test_an_explicit_registry_digest_is_mandatory(self):
        self.manifest_hash()
        for value in ("", "0" * 64, "A" * 64):
            with self.subTest(value=value), self.assertRaises(CONTRACT.ContractError):
                CONTRACT.verify(self.root, value, {"comet"})

    def test_corrupt_actual_glb_cannot_be_hidden_by_an_unchanged_manifest(self):
        path = self.root / self.family["levels"][0]["path"]
        raw = bytearray(path.read_bytes())
        raw[-2] ^= 1
        path.write_bytes(raw)
        with self.assertRaisesRegex(CONTRACT.ContractError, "SHA-256 differs"):
            self.verify()

    def test_missing_second_lod_is_rejected(self):
        (self.root / self.family["levels"][1]["path"]).unlink()
        with self.assertRaisesRegex(CONTRACT.ContractError, "Missing source"):
            self.verify()

    def test_traversal_and_symlink_are_rejected(self):
        original = self.family["levels"][0]["path"]
        self.family["levels"][0]["path"] = "../comet_lod1.glb"
        with self.assertRaisesRegex(CONTRACT.ContractError, "source path"):
            self.verify()
        self.family["levels"][0]["path"] = original
        path = self.root / original
        target = path.with_suffix(".saved")
        path.rename(target)
        path.symlink_to(target.name)
        with self.assertRaisesRegex(CONTRACT.ContractError, "Symlink"):
            self.verify()

    def test_derived_texture_duplication_is_rejected_even_with_updated_hashes(self):
        document, binary = self.level_data[0]
        document["images"] = [{"bufferView": 2, "mimeType": "image/png"}]
        document["bufferViews"].append({"buffer": 0, "byteOffset": len(binary), "byteLength": len(PNG)})
        self.level_data[0][1] += PNG
        document["buffers"][0]["byteLength"] = len(self.level_data[0][1])
        self.update_level()
        with self.assertRaisesRegex(CONTRACT.ContractError, "duplicate or redirect textures"):
            self.verify()

    def test_actual_material_mapping_is_checked_independently_of_registry(self):
        self.level_data[0][0]["meshes"][0]["primitives"][0]["material"] = 1
        self.update_level()
        with self.assertRaisesRegex(CONTRACT.ContractError, "surface slots"):
            self.verify()

    def test_actual_material_names_are_checked(self):
        self.level_data[0][0]["materials"][0]["name"] = "UnrelatedPaint"
        self.update_level()
        with self.assertRaisesRegex(CONTRACT.ContractError, "names/order"):
            self.verify()

    def test_wrong_near_material_provenance_fails_even_if_both_copies_agree(self):
        row = self.family["levels"][0]
        row["provenance"]["source_materials_sha256"] = "0" * 64
        self.level_data[0][0]["asset"]["extras"]["lumo_lod_family"] = deepcopy(row["provenance"])
        self.update_level()
        with self.assertRaisesRegex(CONTRACT.ContractError, "source/material provenance"):
            self.verify()

    def test_registry_cannot_claim_an_unembedded_revision(self):
        self.family["levels"][0]["provenance"]["source_revision"] = "driver_passage_r99"
        with self.assertRaisesRegex(CONTRACT.ContractError, "embedded LOD provenance"):
            self.verify()

    def test_near_embedded_image_identity_is_required(self):
        self.family["near_image_sha256"] = ["0" * 64]
        with self.assertRaisesRegex(CONTRACT.ContractError, "embedded images differ"):
            self.verify()

    def test_malformed_triangle_storage_fails_without_an_engine_import(self):
        document = self.level_data[0][0]
        document["accessors"][1]["count"] = 15
        self.update_level()
        with self.assertRaisesRegex(CONTRACT.ContractError, "accessor exceeds"):
            self.verify()

    def test_out_of_range_actual_index_fails(self):
        binary = bytearray(self.level_data[0][1])
        struct.pack_into("<H", binary, 48, 99)
        self.level_data[0][1] = bytes(binary)
        self.update_level()
        with self.assertRaisesRegex(CONTRACT.ContractError, "index outside"):
            self.verify()

    def test_duplicate_registry_keys_and_nonfinite_numbers_are_rejected(self):
        for raw in (b'{"schema_version":1,"schema_version":2}', b'{"test":NaN}', b'{"test":1e999}'):
            with self.subTest(raw=raw), self.assertRaises(CONTRACT.ContractError):
                CONTRACT.strict_json(raw, "fixture")


if __name__ == "__main__":
    unittest.main()
