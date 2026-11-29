"""Verify a deliberately pinned Godot opened-hull LOD package before export.

This reads exact source bytes. It does not import Godot, generate assets, modify
the existing Meshy manifest, or certify skin clearance and runtime materials.
The caller must supply the reviewed registry SHA; there is no unpinned mode.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import math
from pathlib import Path, PurePosixPath
import re
import struct
import sys


MANIFEST = "assets/kart/production/tail_passage/lod_families.json"
REVISION = "opened_hull_coherent_lods_r02"
DESIGNS = frozenset((
    "blitz", "boru_rally", "comet", "gecko_velo", "glider", "iva_aurora",
    "koloss", "nala_comet", "noa_tide", "phantom", "stella", "terra",
    "turbo", "zuri_volt",
))
HASH = re.compile(r"[0-9a-f]{64}\Z")
MAX_MANIFEST_BYTES = 4 * 1024 * 1024
MAX_GLB_BYTES = 64 * 1024 * 1024
COMPONENT_BYTES = {5120: 1, 5121: 1, 5122: 2, 5123: 2, 5125: 4, 5126: 4}
COMPONENTS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


class ContractError(ValueError):
    """The reviewed package contract does not match the actual source files."""


def require(condition: bool, message: str) -> None:
    if not condition:
        raise ContractError(message)


def digest(value: bytes) -> str:
    return hashlib.sha256(value).hexdigest()


def strict_json(value: bytes, label: str):
    def unique(pairs):
        result = {}
        for key, item in pairs:
            require(key not in result, f"{label}: duplicate JSON key {key}")
            result[key] = item
        return result

    def nonfinite(token):
        raise ContractError(f"{label}: non-finite JSON number {token}")

    def finite_float(token):
        result = float(token)
        require(math.isfinite(result), f"{label}: non-finite JSON number {token}")
        return result

    try:
        return json.loads(value, object_pairs_hook=unique, parse_constant=nonfinite,
                          parse_float=finite_float)
    except (UnicodeError, json.JSONDecodeError) as error:
        raise ContractError(f"{label}: invalid JSON: {error}") from error


def read_source(root: Path, relative: str, maximum: int) -> bytes:
    require(isinstance(relative, str), "A source path must be text")
    path = PurePosixPath(relative)
    require(not path.is_absolute() and path.parts and ".." not in path.parts
            and "\\" not in relative and str(path) == relative,
            f"Unsafe or noncanonical source path: {relative}")
    current = root
    for part in path.parts:
        current /= part
        require(not current.is_symlink(), f"Symlink is not a pinned source file: {relative}")
    require(current.is_file(), f"Missing source file: {relative}")
    require(0 < current.stat().st_size <= maximum,
            f"Unexpected source size: {relative}")
    return current.read_bytes()


def checked_source(root: Path, relative: str, size, expected: str) -> bytes:
    require(type(size) is int and 0 < size <= MAX_GLB_BYTES,
            f"Invalid declared byte count: {relative}")
    require(isinstance(expected, str) and HASH.fullmatch(expected) is not None,
            f"Invalid declared SHA-256: {relative}")
    raw = read_source(root, relative, MAX_GLB_BYTES)
    require(len(raw) == size and digest(raw) == expected,
            f"Actual size or SHA-256 differs: {relative}")
    return raw


class GLB:
    """Read the uncompressed, embedded GLB 2 source emitted by our authoring path."""

    def __init__(self, raw: bytes, label: str):
        self.label = label
        require(len(raw) >= 28, f"{label}: incomplete GLB")
        magic, version, size = struct.unpack_from("<4sII", raw)
        require(magic == b"glTF" and version == 2 and size == len(raw),
                f"{label}: invalid GLB header/length")
        chunks = []
        offset = 12
        while offset < len(raw):
            require(offset + 8 <= len(raw), f"{label}: truncated chunk header")
            length, kind = struct.unpack_from("<II", raw, offset)
            offset += 8
            require(length % 4 == 0 and offset + length <= len(raw),
                    f"{label}: invalid chunk length")
            chunks.append((kind, raw[offset:offset + length]))
            offset += length
        require([item[0] for item in chunks] == [0x4E4F534A, 0x004E4942],
                f"{label}: expected one embedded JSON and BIN chunk")
        self.document = strict_json(chunks[0][1], label)
        self.binary = chunks[1][1]
        require(self.document.get("asset", {}).get("version") == "2.0",
                f"{label}: unsupported glTF version")
        buffers = self.document.get("buffers", [])
        require(len(buffers) == 1 and "uri" not in buffers[0],
                f"{label}: source must have one embedded buffer")
        self.buffer_size = buffers[0].get("byteLength")
        require(type(self.buffer_size) is int
                and 0 <= len(self.binary) - self.buffer_size <= 3,
                f"{label}: declared buffer length differs")

    def view(self, index: int) -> bytes:
        views = self.document.get("bufferViews", [])
        require(type(index) is int and 0 <= index < len(views),
                f"{self.label}: invalid bufferView")
        view = views[index]
        start, size = view.get("byteOffset", 0), view.get("byteLength")
        require(view.get("buffer", 0) == 0 and type(start) is int and start >= 0
                and type(size) is int and size >= 0
                and start + size <= self.buffer_size,
                f"{self.label}: bufferView exceeds its embedded buffer")
        return self.binary[start:start + size]

    def accessor(self, index: int) -> tuple[dict, bytes, int]:
        accessors = self.document.get("accessors", [])
        require(type(index) is int and 0 <= index < len(accessors),
                f"{self.label}: invalid accessor")
        accessor = accessors[index]
        require("sparse" not in accessor, f"{self.label}: unexpected sparse authored accessor")
        component = COMPONENT_BYTES.get(accessor.get("componentType"))
        columns = COMPONENTS.get(accessor.get("type"))
        count, start = accessor.get("count"), accessor.get("byteOffset", 0)
        require(component is not None and columns is not None
                and type(count) is int and count > 0 and type(start) is int and start >= 0,
                f"{self.label}: invalid authored accessor layout")
        view_index = accessor.get("bufferView")
        data = self.view(view_index)
        element = component * columns
        stride = self.document["bufferViews"][view_index].get("byteStride", element)
        require(type(stride) is int and stride >= element and stride % component == 0
                and start + (count - 1) * stride + element <= len(data),
                f"{self.label}: accessor exceeds its bufferView")
        return accessor, data[start:], stride

    def image_hashes(self) -> list[str]:
        hashes = []
        for image in self.document.get("images", []):
            require("uri" not in image and image.get("mimeType") in ("image/png", "image/jpeg"),
                    f"{self.label}: image must remain embedded PNG/JPEG")
            hashes.append(digest(self.view(image.get("bufferView"))))
        return hashes

    def surface_contract(self) -> tuple[list[int], int]:
        nodes = [node for node in self.document.get("nodes", []) if "mesh" in node]
        require(len(nodes) == 1, f"{self.label}: expected one actual hull mesh node")
        meshes = self.document.get("meshes", [])
        index = nodes[0]["mesh"]
        require(type(index) is int and 0 <= index < len(meshes),
                f"{self.label}: invalid mesh reference")
        primitives = meshes[index].get("primitives", [])
        materials = self.document.get("materials", [])
        require(primitives and materials, f"{self.label}: missing surfaces or materials")
        slots, triangles = [], 0
        for primitive in primitives:
            require(primitive.get("mode", 4) == 4 and "extensions" not in primitive,
                    f"{self.label}: expected uncompressed triangle surfaces")
            material = primitive.get("material")
            require(type(material) is int and 0 <= material < len(materials),
                    f"{self.label}: invalid material slot")
            position, _, _ = self.accessor(primitive.get("attributes", {}).get("POSITION"))
            require(position["type"] == "VEC3" and position["componentType"] == 5126,
                    f"{self.label}: positions must use Float32 VEC3")
            indices, index_bytes, stride = self.accessor(primitive.get("indices"))
            code = {5121: "B", 5123: "H", 5125: "I"}.get(indices["componentType"])
            require(indices["type"] == "SCALAR" and code is not None
                    and indices["count"] % 3 == 0,
                    f"{self.label}: invalid triangle indices")
            require(all(struct.unpack_from("<" + code, index_bytes, i * stride)[0] < position["count"]
                        for i in range(indices["count"])),
                    f"{self.label}: index outside actual position array")
            slots.append(material)
            triangles += indices["count"] // 3
        return slots, triangles


def verify(root: Path, manifest_sha256: str, designs=DESIGNS) -> dict:
    root = root.resolve(strict=True)
    require(root.is_dir(), "Source root must be a directory")
    expected_designs = frozenset(designs)
    require(expected_designs and expected_designs <= DESIGNS, "Unknown or empty design selection")
    require(isinstance(manifest_sha256, str) and HASH.fullmatch(manifest_sha256) is not None,
            "An explicit reviewed registry SHA-256 is required")
    raw = read_source(root, MANIFEST, MAX_MANIFEST_BYTES)
    require(digest(raw) == manifest_sha256, "Registry differs from the explicit reviewed SHA-256")
    document = strict_json(raw, MANIFEST)
    require(isinstance(document, dict) and set(document) == {"schema_version", "revision", "families"}
            and type(document["schema_version"]) is int and document["schema_version"] == 1
            and document["revision"] == REVISION,
            "Unsupported LOD registry schema or revision")
    families = document["families"]
    require(isinstance(families, dict) and set(families) == expected_designs,
            "Registry inventory differs from the requested exact design inventory")
    results = []
    for design in sorted(families):
        family = families[design]
        require(isinstance(family, dict), f"{design}: family must be an object")
        near_path = f"assets/kart/production/meshy/{design}.glb"
        require(family.get("design") == design and family.get("near_path") == near_path
                and family.get("platform") in ("comet", "glider", "turbo"),
                f"{design}: invalid family identity or near path")
        near_raw = checked_source(root, near_path, family.get("near_bytes"), family.get("near_sha256"))
        near = GLB(near_raw, near_path)
        near_images = near.image_hashes()
        require(near_images and near_images == family.get("near_image_sha256"),
                f"{design}: original embedded images differ")
        source_revision = near.document["asset"].get("extras", {}).get("lumo_tail_passage", {}).get("revision")
        require(source_revision == family.get("source_revision")
                and isinstance(source_revision, str) and source_revision.startswith("driver_passage_"),
                f"{design}: near hull has no matching authored clearance revision")
        slots, near_triangles = near.surface_contract()
        require(slots == family.get("material_slots"), f"{design}: near material surface order differs")
        materials_hash = digest(json.dumps(near.document["materials"], sort_keys=True,
                                           separators=(",", ":")).encode())
        levels = family.get("levels")
        require(isinstance(levels, list) and len(levels) == 2
                and all(isinstance(level, dict) and type(level.get("level")) is int for level in levels)
                and [level.get("level") for level in levels] == [1, 2],
                f"{design}: exactly ordered LOD1 and LOD2 are required")
        level_results = []
        for row in levels:
            number = row["level"]
            path = f"assets/kart/production/tail_passage/lods/{design}_lod{number}.glb"
            require(row.get("path") == path, f"{design}: unexpected LOD source path")
            raw_level = checked_source(root, path, row.get("bytes"), row.get("sha256"))
            asset = GLB(raw_level, path)
            require(not asset.document.get("images") and not asset.document.get("textures")
                    and row.get("embedded_image_sha256") == [],
                    f"{design}: derived LOD must not duplicate or redirect textures")
            level_slots, triangles = asset.surface_contract()
            require(level_slots == slots and type(row.get("triangles")) is int
                    and triangles == row["triangles"],
                    f"{design}: actual LOD surface slots or triangle count differs")
            expected_names = [material.get("name", f"Material_{i}")
                              for i, material in enumerate(near.document["materials"])]
            require([material.get("name") for material in asset.document["materials"]] == expected_names,
                    f"{design}: actual LOD material names/order differ from near hull")
            provenance = row.get("provenance")
            require(isinstance(provenance, dict)
                    and asset.document["asset"].get("extras", {}).get("lumo_lod_family") == provenance,
                    f"{design}: embedded LOD provenance differs from registry")
            expected = {"design": design, "level": number, "source_near_path": near_path,
                        "source_near_sha256": family["near_sha256"],
                        "source_image_sha256": near_images, "source_materials_sha256": materials_hash,
                        "source_revision": source_revision, "material_slots": slots,
                        "shared_near_materials_required": True, "blender": "4.3.2"}
            require(all(provenance.get(key) == value for key, value in expected.items())
                    and provenance.get("shared_near_materials_required") is True,
                    f"{design}: LOD source/material provenance is inconsistent")
            for key in ("generator_sha256", "geometry_writer_sha256"):
                require(isinstance(provenance.get(key), str) and HASH.fullmatch(provenance[key]) is not None,
                        f"{design}: missing authoring source digest {key}")
            level_results.append({"level": number, "path": path, "sha256": row["sha256"],
                                  "bytes": len(raw_level), "triangles": triangles})
        results.append({"design": design, "near_sha256": family["near_sha256"],
                        "near_bytes": len(near_raw), "near_triangles": near_triangles,
                        "embedded_image_sha256": near_images, "material_slots": slots,
                        "levels": level_results})
    return {"schema_version": 1, "status": "STATIC_PACKAGE_CONTRACT_PASS",
            "scope": "complete_near_hull_inventory" if expected_designs == DESIGNS else "selected_designs_only",
            "manifest": MANIFEST, "manifest_sha256": manifest_sha256, "families": results,
            "engine_import_verified": False, "live_material_binding_verified": False,
            "driver_clearance_verified": False, "visual_acceptance": False,
            "device_performance_measured": False}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot-root", type=Path, required=True)
    parser.add_argument("--manifest-sha256", required=True)
    parser.add_argument("--designs", help="Explicit partial review only; omitted requires all 14 near hulls")
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    try:
        designs = args.designs.split(",") if args.designs else DESIGNS
        require(len(designs) == len(set(designs)), "Duplicate requested designs")
        report = verify(args.godot_root, args.manifest_sha256, designs)
        code = 0
    except (ValueError, OSError, KeyError, TypeError, IndexError, AttributeError, struct.error) as error:
        report = {"schema_version": 1, "status": "FAIL", "error": str(error),
                  "visual_acceptance": False, "device_performance_measured": False}
        code = 1
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print("[DriverLODPackage]", report["status"], flush=True)
    return code


if __name__ == "__main__":
    sys.exit(main())
