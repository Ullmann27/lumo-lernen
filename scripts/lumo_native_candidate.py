"""Bind the existing native candidate output to the unchanged Android builder.

This module imports an explicitly labelled test PCK. It neither starts an engine
nor grants provider, Android-device, signing or release acceptance.
"""
from __future__ import annotations

import hashlib
import importlib.util
import json
import os
from pathlib import Path, PurePosixPath
import re
import shutil
import stat
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
NATIVE_REPOSITORY = "Ullmann27/lumo-godot"
NATIVE_URL = "https://github.com/Ullmann27/lumo-godot.git"
HEX64 = re.compile(r"[0-9a-f]{64}")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise ValueError(message)


def digest(path: Path) -> str:
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def unique_object(pairs: list[tuple[str, object]]) -> dict:
    result = {}
    for key, value in pairs:
        require(key not in result, "Duplicate JSON key in native candidate: " + key)
        result[key] = value
    return result


def read_json(path: Path, expected_type: type = dict):
    require(path.stat().st_size <= 32 * 1024 * 1024, "Oversized native candidate metadata")
    result = json.loads(path.read_text(encoding="utf-8"), object_pairs_hook=unique_object)
    require(type(result) is expected_type, "Unexpected native candidate JSON structure: " + path.name)
    return result


def regular_file(root: Path, relative: str) -> Path:
    require(isinstance(relative, str), "Candidate file path must be text")
    value = PurePosixPath(relative)
    require(bool(value.parts) and not value.is_absolute() and ".." not in value.parts
            and "\\" not in relative and value.as_posix() == relative,
            "Unsafe native candidate path")
    path = root.joinpath(*value.parts)
    for component in (path, *path.parents):
        if component == root:
            break
        require(not component.is_symlink(), "Native candidate contains a symlink")
    require(path.is_file() and stat.S_ISREG(path.stat().st_mode)
            and path.resolve().is_relative_to(root), "Missing regular native candidate file: " + relative)
    return path


def bound_file(root: Path, descriptor: dict, expected_path: str) -> Path:
    require(type(descriptor) is dict and descriptor.get("path") == expected_path,
            "Native candidate file descriptor differs: " + expected_path)
    require(type(descriptor.get("bytes")) is int and descriptor["bytes"] > 0
            and isinstance(descriptor.get("sha256"), str)
            and HEX64.fullmatch(descriptor["sha256"]) is not None,
            "Invalid native candidate size or digest")
    path = regular_file(root, expected_path)
    require(path.stat().st_size == descriptor["bytes"] and digest(path) == descriptor["sha256"],
            "Native candidate bytes differ: " + expected_path)
    return path


def provenance_module():
    path = ROOT / "tools/verify_dual_platform_provenance.py"
    spec = importlib.util.spec_from_file_location("_lumo_native_candidate_provenance", path)
    require(spec is not None and spec.loader is not None, "Existing provenance verifier is absent")
    module = importlib.util.module_from_spec(spec)
    sys.modules[spec.name] = module
    spec.loader.exec_module(module)
    return module


def committed_json(root: Path, relative: str) -> dict:
    path = regular_file(root, relative)
    committed = subprocess.check_output(["git", "-C", str(root), "show", "HEAD:" + relative])
    require(path.read_bytes() == committed, "Host native pin must equal its committed source")
    return read_json(path)


def validate_original_boot(native_root: Path, proof_root: Path) -> None:
    # The native tree was completely inventoried before this isolated process.
    # Reuse its original validators, not a second interpretation of runtime PASS.
    program = (
        "import json,sys; from pathlib import Path; "
        "sys.path.insert(0, sys.argv[1]); import aggregate; "
        "p=Path(sys.argv[2]); "
        "texts={n:(p/(n+'.log')).read_text(errors='replace') for n in ('import','export','boot')}; "
        "assert all(texts.values()), 'Empty original native command log'; "
        "assert not any(aggregate.ERROR_PATTERN.search(t) for t in texts.values()), 'Native engine error'; "
        "aggregate.validate_boot_log(texts['boot']); "
        "aggregate.validate_boot_report(json.loads((p/'boot-runtime.json').read_text())); "
        "print('Original native candidate boot validators passed')"
    )
    result = subprocess.run(
        [sys.executable, "-I", "-B", "-c", program, str(native_root / "ci/dual_native"), str(proof_root)],
        capture_output=True, text=True, check=False, timeout=30,
    )
    require(result.returncode == 0, "Original native runtime evidence rejected: "
            + (result.stderr or result.stdout)[-2000:].strip())


def require_host_output(host_root: Path, destination: Path) -> None:
    require(destination.is_relative_to(host_root), "Android output leaves the host checkout")
    cursor = host_root
    for part in destination.relative_to(host_root).parts[:-1]:
        cursor = cursor / part
        require(not cursor.is_symlink() and (not cursor.exists() or cursor.is_dir()),
                "Android output parent is a symlink or non-directory: " + str(cursor))
    require(not destination.is_symlink(), "Android output is a symlink: " + destination.name)
    require(destination.resolve().is_relative_to(host_root), "Android output leaves the host checkout")


def copy_unchanged(source: Path, destination: Path, expected_digest: str, host_root: Path) -> None:
    require_host_output(host_root, destination)
    destination.parent.mkdir(parents=True, exist_ok=True)
    require_host_output(host_root, destination)
    if destination.exists() or destination.is_symlink():
        require(destination.is_file() and not destination.is_symlink()
                and digest(destination) == expected_digest,
                "Refusing to replace different generated Android native input: " + destination.name)
        return
    temporary = destination.with_name(destination.name + ".candidate-new")
    created = False
    try:
        with source.open("rb") as original, temporary.open("xb") as target:
            created = True
            shutil.copyfileobj(original, target, 1024 * 1024)
        require(digest(temporary) == expected_digest, "Native input changed during transfer")
        # An exclusive link prevents replacing a file created by another build.
        os.link(temporary, destination)
    finally:
        if created:
            temporary.unlink(missing_ok=True)


def import_candidate(host_root: Path, native_root: Path, candidate_root: Path) -> dict:
    host_root, native_root, candidate_root = (
        path.resolve(strict=True) for path in (host_root, native_root, candidate_root)
    )
    expected = committed_json(host_root, "config/godot-source.json")
    require(expected.get("repository") == NATIVE_URL, "Unexpected configured native repository")
    record_path = regular_file(candidate_root, "candidate.json")
    record_digest = digest(record_path)
    record = read_json(record_path)
    require(record.get("schema") == "game.native-candidate/v1"
            and record.get("status") == "candidate_available"
            and record.get("release_accepted") is False,
            "A completed, explicitly unaccepted native test candidate is required")
    acceptance = record.get("full_acceptance", {})
    require(acceptance.get("status") == "blocked"
            and acceptance.get("release_accepted") is False
            and acceptance.get("required_providers") == ["github", "gitlab"],
            "A candidate must retain both outstanding complete provider acceptances")

    policy = read_json(regular_file(native_root, "ci/dual-platform-policy.json"))
    require(policy.get("repository") == NATIVE_REPOSITORY, "Wrong native policy repository")
    gate = provenance_module()
    source, inventory = gate.collect_source(native_root, policy)
    required_pending_checks = [
        {"id": item["id"], "github": "not_supplied", "gitlab": "not_supplied"}
        for item in policy["required_checks"]
    ]
    require(acceptance.get("checks") == required_pending_checks,
            "Native candidate omitted or relabelled an outstanding policy check")
    require(source == record.get("source") and source["commit"] == expected.get("revision")
            and record.get("requested_commit") == source["commit"],
            "Native candidate source differs from the complete exact pinned checkout")
    require(record.get("policy_sha256") == gate.object_sha256(policy)
            and record.get("engine") == policy["engine"],
            "Native candidate policy or engine differs")
    full_version = policy["engine"]["version"]
    require(full_version.startswith(expected["engine"] + "."),
            "Native engine differs from the Android host")
    inventory_path = bound_file(candidate_root, record.get("source_manifest"), "source-files.json")
    require(read_json(inventory_path, list) == inventory, "Native source manifest differs")
    proof_bindings = {
        "candidate.json": record_digest,
        "source-files.json": record["source_manifest"]["sha256"],
    }

    artifact = record.get("artifact", {})
    require(artifact.get("kind") == "pck" and artifact.get("source_commit") == source["commit"],
            "Native artifact is not bound to the exact source")
    pack = bound_file(candidate_root, artifact, "lumo3d.pck")
    with pack.open("rb") as stream:
        import struct
        header = stream.read(20)
    require(len(header) == 20 and struct.unpack("<4s4I", header)[0] == b"GDPC"
            and struct.unpack("<4s4I", header)[2:] == tuple(map(int, expected["engine"].split("."))),
            "Invalid or incompatible native PCK header")
    sidecar_path = bound_file(candidate_root, record.get("source_sidecar"), "lumo_game_source.json")
    sidecar = read_json(sidecar_path)
    expected_fields = {
        "repository": NATIVE_URL, "revision": source["commit"], "tree": source["tree"],
        "engine": expected["engine"], "engine_version_full": full_version,
        "engine_binary_sha256": policy["engine"]["binary_sha256"],
        "pck_sha256": artifact["sha256"], "bytes": artifact["bytes"],
        "release_accepted": False, "acceptance_status": "test-candidate-full-acceptance-blocked",
    }
    require(all(type(sidecar.get(key)) is type(value) and sidecar[key] == value
                for key, value in expected_fields.items()), "Native source sidecar differs")

    minimum = record.get("minimum_runtime", {})
    required = {
        "status": "passed", "executed": True, "return_code": 0,
        "fresh_checkout": True, "fresh_import": True,
        "source_commit": source["commit"], "source_tree": source["tree"],
        "pck_sha256": artifact["sha256"], "pck_bytes": artifact["bytes"],
    }
    require(all(type(minimum.get(key)) is type(value) and minimum[key] == value
                for key, value in required.items()), "Native runtime minimum was not executed successfully")
    require(minimum.get("source_integrity", {}).get("passed") is True,
            "Native runtime omitted source integrity")
    for step in ("import", "export", "boot"):
        result = minimum.get(step, {})
        require(type(result.get("exit_code")) is int and result["exit_code"] == 0
                and result.get("timed_out") is False, "Native command did not complete: " + step)
        log = regular_file(candidate_root, "checks/pck-export-boot/" + step + ".log")
        require(log.stat().st_size > 0, "Original native command log is empty")
        log_sha256 = result.get("log_sha256")
        require(isinstance(log_sha256, str) and HEX64.fullmatch(log_sha256) is not None
                and digest(log) == log_sha256,
                "Original native command log digest differs: " + step)
        proof_bindings["checks/pck-export-boot/" + step + ".log"] = log_sha256

    proof = candidate_root / "checks/pck-export-boot"
    original_result = read_json(regular_file(candidate_root, "checks/pck-export-boot/result.json"))
    require(original_result == minimum, "Native runtime result is not the original result")
    runtime = regular_file(candidate_root, "checks/pck-export-boot/boot-runtime.json")
    probe = regular_file(candidate_root, "checks/pck-export-boot/native_pck_boot_probe.gd")
    require(digest(runtime) == minimum.get("boot_runtime_sha256")
            and digest(probe) == minimum.get("boot_probe_sha256")
            and digest(probe) == digest(regular_file(native_root, "tools/ci/native_pck_boot_probe.gd")),
            "Native runtime report or original probe changed")
    validate_original_boot(native_root, proof)
    proof_bindings.update({
        "lumo3d.pck": artifact["sha256"],
        "lumo_game_source.json": record["source_sidecar"]["sha256"],
        "checks/pck-export-boot/result.json": digest(proof / "result.json"),
        "checks/pck-export-boot/boot-runtime.json": minimum["boot_runtime_sha256"],
        "checks/pck-export-boot/native_pck_boot_probe.gd": minimum["boot_probe_sha256"],
    })

    assets = host_root / "android/app/src/main/assets"
    destination = host_root / "build-proof/NATIVE-CANDIDATE-IMPORT.json"
    for output in (assets / "lumo_game.pck", assets / "lumo_game_source.json", destination):
        require_host_output(host_root, output)
    copy_unchanged(pack, assets / "lumo_game.pck", artifact["sha256"], host_root)
    copy_unchanged(sidecar_path, assets / "lumo_game_source.json", record["source_sidecar"]["sha256"], host_root)
    after, after_inventory = gate.collect_source(native_root, policy)
    require(after == source and after_inventory == inventory
            and all(digest(regular_file(candidate_root, relative)) == expected_digest
                    for relative, expected_digest in proof_bindings.items()),
            "Native candidate or source changed during import")
    receipt = {
        "schema": "game.host-native-candidate-import/v1",
        "source": source, "native_candidate_sha256": record_digest,
        "pck": artifact, "source_sidecar": record["source_sidecar"],
        "source_manifest": record["source_manifest"],
        "boot_runtime_sha256": minimum["boot_runtime_sha256"],
        "boot_probe_sha256": minimum["boot_probe_sha256"],
        "method": "original native producer output imported byte-for-byte; no second export",
        "release_accepted": False,
        "scope": "Exact native source and test-PCK handoff only; APK signing, Android and full provider acceptance remain separate.",
    }
    payload = json.dumps(receipt, indent=2, ensure_ascii=False) + "\n"
    require_host_output(host_root, destination)
    destination.parent.mkdir(parents=True, exist_ok=True)
    require_host_output(host_root, destination)
    if destination.exists() or destination.is_symlink():
        require(destination.is_file() and not destination.is_symlink()
                and destination.read_text() == payload, "Refusing different earlier native import receipt")
    else:
        with destination.open("x", encoding="utf-8") as stream:
            stream.write(payload)
    return receipt

