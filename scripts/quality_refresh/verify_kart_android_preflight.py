#!/usr/bin/env python3
"""Inspect the actual pinned Godot AAR and Android SDK without packaging an APK."""
from __future__ import annotations

import argparse
import hashlib
import io
import json
from pathlib import Path
import re
import struct
import subprocess
import zipfile


def digest(path: Path) -> str:
    with path.open("rb") as handle:
        return hashlib.file_digest(handle, "sha256").hexdigest()


def inspect_elf(data: bytes, machine: int) -> dict:
    if len(data) < 64 or data[:6] != b"\x7fELF\x02\x01":
        raise ValueError("Expected a complete little-endian ELF64 Godot library")
    if struct.unpack_from("<H", data, 18)[0] != machine:
        raise ValueError("Godot ELF machine does not match the selected ABI")
    offset = struct.unpack_from("<Q", data, 32)[0]
    size, count = struct.unpack_from("<HH", data, 54)
    if size < 56 or count < 1 or offset + size * count > len(data):
        raise ValueError("Invalid Godot ELF program-header table")
    alignments = []
    for index in range(count):
        start = offset + index * size
        if struct.unpack_from("<I", data, start)[0] == 1:
            alignment = struct.unpack_from("<Q", data, start + 48)[0]
            if alignment < 16384 or alignment & (alignment - 1):
                raise ValueError("Godot load segment does not support 16-KiB pages")
            alignments.append(alignment)
    if not alignments:
        raise ValueError("Godot ELF contains no load segments")
    return {"bytes": len(data), "sha256": hashlib.sha256(data).hexdigest(),
            "machine": machine, "load_segment_alignments": alignments}


def inspect(args: argparse.Namespace) -> dict:
    root = Path(__file__).resolve().parents[2]
    pin_path = root / "config/godot-source.json"
    pin = json.loads(pin_path.read_text())
    if pin["revision"] != args.expected_godot_revision or pin["engine"] != "4.6.3":
        raise ValueError("Godot source pin or engine changed during the bounded preflight")
    host = (root / "scripts/prepare_embedded_games.py").read_text()
    coordinate = "org.godotengine:godot:4.6.3.stable"
    if f'implementation("{coordinate}")' not in host:
        raise ValueError("The actual Android host dependency does not match the inspected AAR")
    expected_sha1 = args.aar_sha1.read_text().strip().lower()
    if re.fullmatch(r"[0-9a-f]{40}", expected_sha1) is None:
        raise ValueError("Maven did not return a valid published AAR SHA-1")
    with args.aar.open("rb") as handle:
        actual_sha1 = hashlib.file_digest(handle, "sha1").hexdigest()
    if actual_sha1 != expected_sha1:
        raise ValueError("AAR differs from the published Maven checksum")
    libraries = {}
    with zipfile.ZipFile(args.aar) as archive:
        if archive.testzip() is not None:
            raise ValueError("AAR ZIP integrity failed")
        names = archive.namelist()
        if len(names) != len(set(names)):
            raise ValueError("AAR contains duplicate entries")
        with zipfile.ZipFile(io.BytesIO(archive.read("classes.jar"))) as classes:
            for name in ("org/godotengine/godot/Godot.class",
                         "org/godotengine/godot/plugin/GodotPlugin.class"):
                if name not in classes.namelist():
                    raise ValueError("Actual host API missing from AAR: " + name)
        for abi, machine in (("arm64-v8a", 183), ("x86_64", 62)):
            entry = f"jni/{abi}/libgodot_android.so"
            libraries[abi] = {"entry": entry, **inspect_elf(archive.read(entry), machine)}
    sdk = args.sdk_root
    android_jar = sdk / "platforms/android-36/android.jar"
    build_tools = sdk / "build-tools/36.0.0"
    if not android_jar.is_file():
        raise ValueError("Actual Android API36 platform is unavailable")
    versions = {}
    for command in ("aapt", "apksigner"):
        executable = build_tools / command
        versions[command] = subprocess.check_output(
            [str(executable), "version"], text=True, stderr=subprocess.STDOUT, timeout=30).strip()
    versions["godot"] = subprocess.check_output(["godot", "--version"], text=True, timeout=30).strip()
    if not versions["godot"].startswith("4.6.3.stable"):
        raise ValueError("Actual Godot executable is not the pinned stable engine")
    protected = ("config/godot-source.json", "config/test-apk-request.json",
                 "config/intelligence-2-0-apk-request.json", "pubspec.yaml")
    return {
        "schema": 1, "status": "PASS", "scope": "actual AAR/SDK inspection and unchanged source identity",
        "flutter_commit": subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=root, text=True).strip(),
        "godot_pin": pin, "godot_dependency": coordinate, "aar_bytes": args.aar.stat().st_size,
        "aar_sha256": digest(args.aar), "published_maven_sha1": expected_sha1,
        "aar_origin": "https://repo.maven.apache.org/maven2/org/godotengine/godot/4.6.3.stable/godot-4.6.3.stable.aar",
        "jni_libraries": libraries, "sdk_platform": "android-36", "build_tools": "36.0.0",
        "android_jar_sha256": digest(android_jar), "tool_versions": versions,
        "protected_source_sha256": {path: digest(root / path) for path in protected},
        "pck_export_performed": False, "apk_built": False, "android_runtime_measured": False,
        "fold7_performance_measured": False,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--aar", type=Path, required=True)
    parser.add_argument("--aar-sha1", type=Path, required=True)
    parser.add_argument("--sdk-root", type=Path, required=True)
    parser.add_argument("--expected-godot-revision", required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    try:
        report = inspect(args)
    except Exception as exc:
        report = {"schema": 1, "status": "FAIL", "error": f"{type(exc).__name__}: {exc}",
                  "apk_built": False, "pck_export_performed": False, "android_runtime_measured": False}
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(report, indent=2) + "\n")
    print(json.dumps(report))
    return 0 if report["status"] == "PASS" else 1


if __name__ == "__main__":
    raise SystemExit(main())
