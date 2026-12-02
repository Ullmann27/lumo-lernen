#!/usr/bin/env python3
"""Reconstruct and run the recorded 93-guide pure-Dart check without fetching."""
from __future__ import annotations

import argparse
import base64
import gzip
import hashlib
import io
import json
import os
from pathlib import Path, PurePosixPath
import re
import resource
import signal
import subprocess
import sys
import time

BASE_COMMIT = "2f8c667041303768eedf3cf308c98bc511a7101e"
CANDIDATE_COMMIT = "4011bacb65b48ce9d34ce59b58645c81cd89cd04"
EVIDENCE = "docs/evidence/learning-workshop-20261130/"
# These original files are read from CANDIDATE_COMMIT, never from working files.
PINS = {
    "bindings": ("clock-context-fix/SOURCE_BINDINGS.json", 12516,
                 "b2a6e0b2f028f95d769e914bdf2115fb16e77f62628003bb3e65c23fd3194ab7",
                 "d0222fcb181f8f5a6f65f19556834f05bce48d54"),
    "compressed_manifest": ("clock-context-fix/COMPRESSED_EVIDENCE.json", 414,
                            "41e35c1bc8469d823c55b3af053216dd68fc74a3e4fd1c232a8b7234d9231cd9",
                            "69745a55da2e7f028a5ddc1bd15cb5a3dca0bdc7"),
    "oracle_archive": ("clock-context-fix/authored-math-oracle.json.gz.base64", 34945,
                       "830776930983175e6d74f1b1d4f2f9706d384abd58404ebf170c76b32fd9a426",
                       "6fcd37c8f165945b214a3c8aefb27af54738bb25"),
    "original_execution": ("clock-context-fix/execution.json", 15521,
                           "dc6aad2eafa95b16631d4653bae22b3648503822fb8ec019e58e9c7bd6f6e959",
                           "374463ca773ae72754049c9098dc5e129f4cbed1"),
    "checker": ("integrated-93/check_workshop_continuity.dart", 16783,
                "a33abc38baadfa1c0c427785455bac3f24ef735d7992207f031a3634c5f3c733",
                "5a50e572b44d52cf77f2682b58eaecfcda8b8c14"),
    "runner": ("integrated-93/run_pure_dart_check.py", 5468,
               "9215a647f49b9e0540397ff7b8a1fc357b267112738a20633441e42047ad2d49",
               "239076ef4353884f2f2b2c26705e6427cac81733"),
}


def fingerprint(data: bytes) -> dict:
    return {"bytes": len(data), "sha256": hashlib.sha256(data).hexdigest(),
            "git_blob": hashlib.sha1(b"blob " + str(len(data)).encode() + b"\0" + data).hexdigest()}


def verify_bytes(data: bytes, expected: dict, label: str) -> None:
    actual = fingerprint(data)
    if any(actual[key] != expected[key] for key in ("bytes", "sha256", "git_blob")):
        raise ValueError(f"Exact source mismatch: {label}")


def safe_source_path(value: str) -> str:
    if not isinstance(value, str):
        raise ValueError("Source paths must be strings")
    path = PurePosixPath(value)
    if (not value.startswith("lib/")
            or path.is_absolute() or str(path) != value
            or any(part in ("", ".", "..") for part in path.parts)
            or "\0" in value or "\\" in value):
        raise ValueError(f"Invalid source path: {value!r}")
    return value


class GitReader:
    """Only immutable object reads; no checkout, fetch, index or ref writes."""

    def __init__(self, repo: Path):
        self.repo = repo.resolve(strict=True)
        self.env = {key: value for key, value in os.environ.items() if not key.startswith("GIT_")}
        self.env.update(GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_GLOBAL=os.devnull,
                        GIT_NO_REPLACE_OBJECTS="1", GIT_NO_LAZY_FETCH="1",
                        GIT_TERMINAL_PROMPT="0", GIT_OPTIONAL_LOCKS="0")
        top = Path(self.command("rev-parse", "--show-toplevel").decode().strip()).resolve()
        if top != self.repo:
            raise ValueError("--repo must name the actual root of an existing Git checkout")
        promisor = self.command("config", "--get-regexp",
                                r"^(extensions\.partialclone|remote\..*\.promisor)$",
                                allowed_returncodes=(0, 1))
        if promisor.strip():
            raise ValueError("A complete local checkout is required; partial/promisor repositories are refused")

    def command(self, *args: str, allowed_returncodes: tuple[int, ...] = (0,)) -> bytes:
        command = ["git", "--no-replace-objects", "-c", "protocol.allow=never",
                   "-c", "protocol.http.allow=never", "-c", "protocol.https.allow=never",
                   "-c", "protocol.ssh.allow=never", "-c", "protocol.file.allow=never",
                   "-c", "core.hooksPath=/dev/null", "-C", str(self.repo), *args]
        result = subprocess.run(command, env=self.env, stdout=subprocess.PIPE,
                                stderr=subprocess.PIPE, timeout=15, check=False)
        if result.returncode not in allowed_returncodes:
            raise ValueError("Required local Git object or checkout is unavailable: "
                             + " ".join(args) + ". This wrapper never fetches missing history.")
        return result.stdout

    def commit_tree(self, commit: str) -> str:
        if not re.fullmatch(r"[0-9a-f]{40}", commit):
            raise ValueError("A full exact commit SHA is required")
        data = self.command("cat-file", "commit", commit)
        actual = hashlib.sha1(b"commit " + str(len(data)).encode() + b"\0" + data).hexdigest()
        if actual != commit:
            raise ValueError("Git commit object does not match its claimed identity")
        tree_line = data.split(b"\n", 1)[0]
        if not re.fullmatch(rb"tree [0-9a-f]{40}", tree_line):
            raise ValueError("Invalid commit tree header")
        return tree_line[5:].decode()

    def file(self, commit: str, path: str, expected: dict) -> bytes:
        rows = self.command("ls-tree", "-z", commit, "--", path).split(b"\0")
        if len(rows) != 2 or rows[-1] != b"":
            raise ValueError(f"Expected one committed regular file: {path}")
        metadata, actual_path = rows[0].split(b"\t", 1)
        mode, kind, blob = metadata.split(b" ")
        if mode != b"100644" or kind != b"blob" or actual_path.decode() != path:
            raise ValueError(f"Refusing a symlink, nonregular or mismatched Git entry: {path}")
        data = self.command("show", "--no-textconv", "--no-ext-diff", f"{commit}:{path}")
        if fingerprint(data)["git_blob"] != blob.decode():
            raise ValueError(f"Git blob identity mismatch: {path}")
        verify_bytes(data, expected, path)
        return data


def validate_manifest(manifest: dict) -> list[tuple[str, str, dict]]:
    if (manifest.get("schema") != "lumo.workshop-pure-dart-sources/v1"
            or manifest.get("repository") != "Ullmann27/lumo-lernen"
            or manifest.get("base_commit") != BASE_COMMIT):
        raise ValueError("Wrong repository, schema or original source commit")
    common, added = manifest.get("files"), manifest.get("candidate_only_files")
    if not isinstance(common, list) or len(common) != 25 or not isinstance(added, list) or len(added) != 1:
        raise ValueError("The recorded closure requires 25 base and 26 candidate files")
    seen, rows = set(), []
    for row in common:
        path = safe_source_path(row["path"])
        if path in seen:
            raise ValueError("Duplicate source path")
        seen.add(path)
        for side in ("base", "candidate"):
            rows.append((side, path, row[side]))
    path = safe_source_path(added[0]["path"])
    if path in seen:
        raise ValueError("Added candidate path duplicates a base file")
    rows.append(("candidate", path, added[0]))
    return rows


def decode_oracle(encoded: bytes, compression: list, expected: dict) -> bytes:
    matches = [row for row in compression if row.get("source") == "authored-math-oracle.json"]
    if len(matches) != 1 or matches[0].get("file") != "authored-math-oracle.json.gz.base64":
        raise ValueError("Missing or duplicate authored-oracle compression record")
    record = matches[0]
    if record["source_bytes"] != expected["bytes"] or record["source_sha256"] != expected["sha256"]:
        raise ValueError("Conflicting original oracle identities")
    compressed = base64.b64decode(b"".join(encoded.split()), validate=True)
    with gzip.GzipFile(fileobj=io.BytesIO(compressed)) as handle:
        decoded = handle.read(expected["bytes"] + 1)
    verify_bytes(decoded, expected, "decoded authored oracle")
    if not isinstance(json.loads(decoded), list) or len(json.loads(decoded)) != 53:
        raise ValueError("The authored oracle must contain exactly 53 guides")
    return decoded


def make_output(path: Path, repo: Path) -> Path:
    if not path.is_absolute() or path.exists() or path.is_symlink():
        raise ValueError("--output must be a new absolute directory")
    if not path.parent.is_dir() or any(parent.is_symlink() for parent in path.parents):
        raise ValueError("--output needs an existing parent without symlink ancestors")
    if path != path.resolve() or path.is_relative_to(repo.resolve()):
        raise ValueError("--output must be normalized and outside the source checkout")
    path.mkdir(mode=0o700)
    return path


def prepare(reader: GitReader, output: Path) -> dict:
    base_tree = reader.commit_tree(BASE_COMMIT)
    candidate_tree = reader.commit_tree(CANDIDATE_COMMIT)
    evidence = {}
    for role, (path, size, sha256, blob) in PINS.items():
        evidence[role] = reader.file(CANDIDATE_COMMIT, EVIDENCE + path,
                                     {"bytes": size, "sha256": sha256, "git_blob": blob})
    original = json.loads(evidence["original_execution"])
    manifest = json.loads(evidence["bindings"])
    rows = validate_manifest(manifest)
    verify_bytes(evidence["checker"], original["checker"], "original checker")
    verify_bytes(evidence["bindings"], original["source_bindings"], "original bindings")
    oracle = decode_oracle(evidence["oracle_archive"],
                           json.loads(evidence["compressed_manifest"]), original["authored_oracle"])
    contents = {"SOURCE_BINDINGS.json": evidence["bindings"],
                "check_workshop_continuity.dart": evidence["checker"],
                "run_pure_dart_check.py": evidence["runner"], "authored-math-oracle.json": oracle}
    for side, path, expected in rows:
        commit = BASE_COMMIT if side == "base" else CANDIDATE_COMMIT
        contents[f"{side}/{path}"] = reader.file(commit, path, expected)
    source = output / "sources"
    source.mkdir()
    for relative, data in contents.items():
        target = source / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        with target.open("xb") as handle:
            handle.write(data)
    return {"base_commit": BASE_COMMIT, "base_tree": base_tree,
            "candidate_commit": CANDIDATE_COMMIT, "candidate_tree": candidate_tree,
            "original_manifest_candidate_commit": manifest["candidate_commit"],
            "base_files": 25, "candidate_files": 26,
            "prepared_files": {path: fingerprint(data) for path, data in contents.items()},
            "original_dart_executable": original["dart_executable"]}


def recheck_sources(source: Path, expected: dict) -> None:
    for relative, identity in expected.items():
        path = source / relative
        if path.is_symlink() or any(p.is_symlink() for p in path.parents):
            raise ValueError(f"Prepared source became a symlink: {relative}")
        verify_bytes(path.read_bytes(), identity, relative)


def run_checker(source: Path, dart: Path, output: Path) -> int:
    command = [sys.executable, "-I", "-B", str(source / "run_pure_dart_check.py"),
               "--dart", str(dart), "--output", str(output / "run")]
    # SDK 3.12.2's isBot() suppresses telemetry for BOT, unless these IDE/test
    # overrides exist. This changes no SDK preference file or CI evidence.
    environment = dict(os.environ)
    environment.pop("FLUTTER_HOST", None)
    environment.pop("FLUTTER_ANALYTICS_LOG_FILE", None)
    environment["BOT"] = "true"
    with (output / "runner.log").open("xb") as log:
        process = subprocess.Popen(command, cwd=source, stdout=log, stderr=subprocess.STDOUT,
                                   start_new_session=True, env=environment)
        try:
            return process.wait(timeout=85)
        except BaseException:
            if process.poll() is None:
                os.killpg(process.pid, signal.SIGKILL)
            process.wait()
            raise


def validate_result(output: Path, returncode: int) -> dict:
    execution = json.loads((output / "run/execution.json").read_text())
    result_bytes = (output / "run/result.json").read_bytes()
    verify_bytes(result_bytes, execution["result"], "new Dart result")
    result = json.loads(result_bytes)
    checks = result.get("checks")
    if (returncode != 0 or execution.get("returncode") != 0
            or execution.get("status") != "passed" or result.get("status") != "passed"
            or execution.get("failure_count") != 0 or result.get("failure_count") != 0
            or not isinstance(checks, list) or not checks
            or any(row.get("passed") is not True for row in checks)
            or execution.get("check_count") != len(checks)
            or result.get("original_guides") != 40 or result.get("candidate_guides") != 93
            or result.get("widget_runtime_checked") is not False
            or result.get("apk_runtime_checked") is not False):
        raise ValueError("The original pure-Dart runner or its result did not pass")
    return {"check_count": len(checks), "failure_count": 0,
            "execution": fingerprint((output / "run/execution.json").read_bytes()),
            "result": fingerprint(result_bytes)}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--dart", type=Path)
    parser.add_argument("--prepare-only", action="store_true",
                        help="Verify and reconstruct inputs only; never reports a test pass")
    args = parser.parse_args()
    if args.dart is None and not args.prepare_only:
        parser.error("--dart is required unless --prepare-only is selected")
    report = {"schema": "lumo.workshop-offline-reproduction/v1", "status": "failed",
              "network_used": False, "git_mutated": False, "checks_executed": False,
              "widget_runtime_checked": False, "apk_runtime_checked": False,
              "original_evidence_modified": False}
    started, output = time.monotonic(), None
    try:
        reader = GitReader(args.repo)
        output = make_output(args.output, reader.repo)
        report.update(prepare(reader, output))
        source = output / "sources"
        recheck_sources(source, report["prepared_files"])
        if args.prepare_only:
            report["status"] = "prepared"
        else:
            dart = args.dart.resolve(strict=True)
            verify_bytes(dart.read_bytes(), report["original_dart_executable"], "recorded Linux Dart executable")
            report["dart_executable"] = str(dart)
            report["checks_executed"] = True
            code = run_checker(source, dart, output)
            report["runner_returncode"] = code
            recheck_sources(source, report["prepared_files"])
            verify_bytes(dart.read_bytes(), report["original_dart_executable"], "recorded Dart executable after run")
            report["new_result"] = validate_result(output, code)
            report["status"] = "passed"
    except Exception as exc:
        report["error"] = f"{type(exc).__name__}: {exc}"
    finally:
        report["elapsed_seconds"] = time.monotonic() - started
        report["children_max_rss_kib"] = resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss
        if output is not None:
            (output / "reproduction.json").write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n")
    print(json.dumps({key: report[key] for key in ("status", "checks_executed", "elapsed_seconds")}
                     | ({"error": report["error"]} if "error" in report else {})))
    return 0 if report["status"] in ("prepared", "passed") else 1


if __name__ == "__main__":
    raise SystemExit(main())
