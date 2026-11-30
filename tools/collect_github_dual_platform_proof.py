#!/usr/bin/env python3
"""Collect original output from successful jobs in the current GitHub QA run.

This job produces a proof archive before the workflow finishes. A separate
completion workflow verifies the final provider status and the independent
GitLab run. The collector does not publish or claim dual-platform acceptance.
"""
from __future__ import annotations

import argparse
from datetime import datetime, timezone
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile

import verify_dual_platform_provenance as gate
from complete_dual_platform_release import (pages, github_artifact, download_github_artifact,
                                            extract_archive, validate_archive_entries)


def validate_plan(policy: dict, plan: dict) -> None:
    gate.require(plan.get("schema") == "game.github-proof-plan/v1", "Invalid job proof plan")
    checks = plan.get("checks")
    gate.require(isinstance(checks, list) and bool(checks), "Mandatory check producer plan is empty")
    names = [check.get("id") for check in checks if isinstance(check, dict)]
    gate.require(len(names) == len(checks) and all(isinstance(name, str) and gate.CHECK_ID.fullmatch(name) for name in names),
                 "Invalid check producer ID")
    gate.require(len(names) == len(set(names)), "Duplicate check producer IDs")
    required = {check["id"] for check in policy["required_checks"]}
    missing, unexpected = sorted(required - set(names)), sorted(set(names) - required)
    gate.require(not missing and not unexpected,
                 "Mandatory check producers are incomplete; missing: " + (", ".join(missing) or "none")
                 + "; unexpected: " + (", ".join(unexpected) or "none")
                 + ". No executed check or release acceptance is inferred from other job logs.")
    for check in checks:
        for field in ("jobs", "artifacts"):
            values = check.get(field)
            gate.require(isinstance(values, list) and bool(values)
                         and all(isinstance(value, str) and value.strip() for value in values)
                         and len(values) == len(set(values)), "Incomplete producer " + field + ": " + check["id"])


def verify_engine(engine: Path, expected: dict) -> tuple[str, str]:
    version = subprocess.check_output([str(engine), "--version"], text=True).strip()
    pinned = expected["version"]
    version_matches = version == pinned or (re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", pinned) is not None
                                            and version.startswith(pinned + "."))
    digest = gate.file_sha256(engine)
    gate.require(version_matches and digest == expected["binary_sha256"],
                 "Actual engine differs from the reviewed version or binary")
    return version, digest


def extract_packaged_pck(root: Path, apk: Path, provenance: dict, commit: str, target: Path) -> dict:
    """Extract only the PCK already embedded in this exact host ARM64 artifact."""
    gate.require(gate.HEX40.fullmatch(commit) is not None and provenance.get("flutter_source_commit") == commit,
                 "PCK input APK does not belong to the exact host commit")
    gate.require(provenance.get("sha256") == gate.file_sha256(apk)
                 and provenance.get("bytes") == apk.stat().st_size and provenance.get("abis") == ["arm64-v8a"],
                 "PCK input APK bytes or ARM64 identity differ")
    native = gate.read_json(root / "config/godot-source.json")
    gate.require(native.get("repository") == "https://github.com/Ullmann27/lumo-godot.git"
                 and gate.HEX40.fullmatch(str(native.get("revision", ""))) is not None,
                 "PCK input has no exact reviewed native source")
    gate.require(not target.exists(), "Refusing to replace an existing extracted PCK")
    with zipfile.ZipFile(apk) as package:
        names = package.namelist()
        gate.require(len(names) == len(set(names)) and "assets/lumo_game.pck" in names
                     and "assets/lumo_game_source.json" in names, "Missing or ambiguous embedded native resources")
        libraries = {name for name in names if name.startswith("lib/") and name.endswith(".so")}
        gate.require({name.split("/")[1] for name in libraries} == {"arm64-v8a"}
                     and {"lib/arm64-v8a/" + name for name in ("libflutter.so", "libapp.so", "libgodot_android.so")}.issubset(libraries),
                     "The actual PCK input APK is not the complete ARM64 host")
        gate.require(0 < package.getinfo("assets/lumo_game_source.json").file_size <= 1_000_000,
                     "Invalid embedded native source manifest size")
        packaged = json.loads(package.read("assets/lumo_game_source.json"))
        gate.require(isinstance(packaged, dict) and packaged == provenance.get("godot")
                     and all(packaged.get(key) == native.get(key) for key in ("repository", "revision", "engine")),
                     "Embedded native source differs from the source pin or original BUILD-PROVENANCE")
        info = package.getinfo("assets/lumo_game.pck")
        gate.require(type(packaged.get("bytes")) is int and 4 < info.file_size == packaged["bytes"] <= 2_000_000_000
                     and gate.HEX64.fullmatch(str(packaged.get("pck_sha256", ""))) is not None,
                     "Embedded PCK size or checksum declaration is invalid")
        target.parent.mkdir(parents=True, exist_ok=True)
        created = False
        try:
            with package.open(info) as incoming, target.open("xb") as output:
                created = True
                header = incoming.read(4)
                gate.require(header == b"GDPC", "Embedded payload is not a Godot PCK")
                output.write(header)
                shutil.copyfileobj(incoming, output, 1024 * 1024)
            digest = gate.file_sha256(target)
            gate.require(digest == packaged["pck_sha256"] and target.stat().st_size == info.file_size,
                         "Actual embedded PCK differs from its recorded bytes")
        except Exception:
            if created:
                target.unlink(missing_ok=True)
            raise
    # Host and native source identities remain distinct.
    return {"bytes": target.stat().st_size, "sha256": digest, "source_commit": commit,
            "native_source_commit": native["revision"], "embedded_in_apk_sha256": provenance["sha256"]}


def add_original_evidence(bundle: zipfile.ZipFile, archive: Path, metadata: dict) -> None:
    """Keep exact small evidence members once; APK/PCK payloads have one owner."""
    prefix = "original-artifacts/" + str(metadata["id"]) + "/"
    inventory = []
    with zipfile.ZipFile(archive) as source:
        entries = source.infolist()
        validate_archive_entries(entries)
        evidence_bytes = sum(entry.file_size for entry in entries
                             if not entry.is_dir() and Path(entry.filename).suffix.lower() not in {".apk", ".pck"})
        gate.require(evidence_bytes <= 250_000_000,
                     "Original QA log/resource evidence exceeds 250 MB; split its report producer without duplicating binaries")
        for entry in entries:
            if entry.is_dir():
                continue
            row = {"path": entry.filename, "bytes": entry.file_size}
            if Path(entry.filename).suffix.lower() in {".apk", ".pck"}:
                row["storage"] = "binary-omitted-from-check-logs; actual ARM64 APK/PCK are bound as deliverables"
            else:
                digest = hashlib.sha256()
                with source.open(entry) as incoming, bundle.open(prefix + "members/" + entry.filename, "w") as output:
                    while chunk := incoming.read(1024 * 1024):
                        output.write(chunk)
                        digest.update(chunk)
                row.update(storage="exact-original-member", sha256=digest.hexdigest())
            inventory.append(row)
    bundle.writestr(prefix + "provider-metadata.json", json.dumps(metadata, indent=2))
    bundle.writestr(prefix + "member-inventory.json", json.dumps(inventory, indent=2))


def validate_jobs(jobs: list[dict], plan: dict) -> dict[str, list[dict]]:
    selected = {}
    for check in plan["checks"]:
        matches = []
        for name in check["jobs"]:
            candidates = [job for job in jobs if job.get("name") == name]
            gate.require(len(candidates) == 1, "Missing or ambiguous successful QA job: " + name)
            job = candidates[0]
            gate.require(job.get("status") == "completed" and job.get("conclusion") == "success"
                         and job.get("started_at") and job.get("completed_at") and bool(job.get("steps")),
                         "QA job did not execute successfully: " + name)
            for required_step in check.get("fresh_steps", []):
                steps = [step for step in job["steps"] if step.get("name") == required_step]
                gate.require(len(steps) == 1 and steps[0].get("conclusion") == "success"
                             and steps[0].get("status") == "completed",
                             "Fresh native import was not executed in " + name)
            matches.append(job)
        selected[check["id"]] = matches
    return selected


def collect(root: Path, output: Path) -> dict:
    policy = gate.read_json(root / "ci/dual-platform-policy.json")
    plan = gate.read_json(root / "ci/github-proof-plan.json")
    gate.validate_policy(policy)
    validate_plan(policy, plan)
    gate.require(not output.exists(), "Proof output must be a new directory")
    source, inventory = gate.collect_source(root, policy)
    run_id = os.environ.get("GITHUB_RUN_ID", "")
    gate.require(re.fullmatch(r"[1-9][0-9]*", run_id) is not None
                 and os.environ.get("GITHUB_REPOSITORY") == policy["repository"]
                 and os.environ.get("GITHUB_SHA") == source["commit"], "Collector is not running for the exact source")
    run_url = f"https://api.github.com/repos/{policy['repository']}/actions/runs/{run_id}"
    run = gate.api_get(run_url, "github")
    gate.require(run.get("head_sha") == source["commit"]
                 and str(run.get("path", "")).split("@", 1)[0] == policy["github_workflow_path"],
                 "Collector run identity differs")
    attempt = run.get("run_attempt")
    gate.require(isinstance(attempt, int) and attempt > 0, "GitHub run attempt is missing")
    jobs = pages(f"{run_url}/attempts/{attempt}/jobs", "github", "jobs")
    selected = validate_jobs(jobs, plan)
    own_jobs = [job for job in jobs if job.get("name") == plan["collector_job"]]
    gate.require(len(own_jobs) == 1 and str(own_jobs[0].get("id", "")).isdigit(), "Collector job identity is missing")
    executable = shutil.which(plan["engine_executable"])
    gate.require(bool(executable), "The actual QA engine executable is missing")
    engine = Path(executable).resolve()
    engine_version, engine_digest = verify_engine(engine, policy["engine"])
    output.mkdir(parents=True)
    (output / "source-files.json").write_text(json.dumps(inventory, indent=2) + "\n", encoding="utf-8")
    (output / "evidence").mkdir()
    validations = []
    original_artifacts = {}
    with tempfile.TemporaryDirectory(prefix="lumo-original-qa-artifacts-") as temporary:
        temporary = Path(temporary)
        evidence_path = output / "evidence/complete-qa.zip"
        # Every check references this one authenticated archive; original APKs
        # and repeated native scope reports are never nested again per check.
        with zipfile.ZipFile(evidence_path, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as evidence:
            for check in plan["checks"]:
                evidence.writestr("checks/" + check["id"] + "/executed-jobs.json", json.dumps(selected[check["id"]], indent=2))
                for name_template in check["artifacts"]:
                    name = name_template.replace("{run_id}", run_id)
                    if name not in original_artifacts:
                        metadata = github_artifact(policy, run_id, source["commit"], name)
                        archive = temporary / (str(metadata["id"]) + ".zip")
                        download_github_artifact(policy, metadata, archive)
                        original_artifacts[name] = (metadata, archive)
                        add_original_evidence(evidence, archive, metadata)
                evidence.writestr("checks/" + check["id"] + "/artifact-bindings.json", json.dumps([
                    {"name": name.replace("{run_id}", run_id),
                     "id": original_artifacts[name.replace("{run_id}", run_id)][0]["id"]}
                    for name in check["artifacts"]], indent=2))
        evidence_digest = gate.file_sha256(evidence_path)
        for check in plan["checks"]:
            validations.append({"id": check["id"], "status": "passed", "executed": True, "return_code": 0,
                                "evidence": evidence_path.relative_to(output).as_posix(),
                                "evidence_member": "checks/" + check["id"] + "/executed-jobs.json",
                                "evidence_sha256": evidence_digest})
        apk_artifact_name = plan["apk_artifact"].replace("{run_id}", run_id)
        gate.require(apk_artifact_name in original_artifacts, "APK artifact is not part of the mandatory checks")
        extracted = temporary / "apk-source"
        extract_archive(original_artifacts[apk_artifact_name][1], extracted)
        provenance_path = gate.contained_file(extracted, plan["host_provenance_path"])
        provenance = gate.read_json(provenance_path)
        order = gate.read_json(root / "config/intelligence-2-0-apk-request.json")
        version = order.get("version", "")
        gate.require(re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+\+[1-9][0-9]*", version) is not None,
                     "Host version order is invalid")
        apk_name = "Lumo-Lernen-Test-" + version.replace("+", "-") + ".apk"
        apk_source = gate.contained_file(extracted, "release/" + apk_name)
        gate.require(provenance.get("flutter_source_commit") == source["commit"]
                     and provenance.get("sha256") == gate.file_sha256(apk_source)
                     and provenance.get("bytes") == apk_source.stat().st_size,
                     "APK build provenance differs from this source and actual artifact")
        (output / "artifacts").mkdir()
        apk = output / "artifacts" / apk_name
        shutil.copyfile(apk_source, apk)
        pck = output / "artifacts/lumo_game.pck"
        pck_binding = extract_packaged_pck(root, apk, provenance, source["commit"], pck)
        (output / "host").mkdir()
        host_provenance = output / "host/BUILD-PROVENANCE.json"
        shutil.copyfile(provenance_path, host_provenance)
    started = min(gate.timestamp(job["started_at"], "QA job start") for jobs in selected.values() for job in jobs)
    record = {
        "schema": gate.PROVENANCE_SCHEMA, "source": source, "source_manifest": "source-files.json",
        "environment": {"provider": "github", "run_id": run_id, "job_id": str(own_jobs[0]["id"]),
                        "url": f"https://github.com/{policy['repository']}/actions/runs/{run_id}",
                        "fresh_checkout": True, "fresh_import": True,
                        "engine_version": policy["engine"]["version"], "engine_observed_version": engine_version,
                        "engine_binary_sha256": engine_digest,
                        "started_at": started.isoformat(), "finished_at": datetime.now(timezone.utc).isoformat()},
        "validation": {"plan_sha256": gate.object_sha256(policy), "status": "passed", "checks": validations},
        "artifacts": [{"kind": "apk", "path": apk.relative_to(output).as_posix(), "bytes": apk.stat().st_size,
                       "sha256": gate.file_sha256(apk), "source_commit": source["commit"],
                       "signing_certificate_sha256": policy["expected_signing_certificate_sha256"]},
                      {"kind": "pck", "path": pck.relative_to(output).as_posix(), **pck_binding}],
        "host_binding": {"path": "host/BUILD-PROVENANCE.json", "sha256": gate.file_sha256(host_provenance)},
    }
    gate.validate_record(record, output, policy, "github")
    limit = policy.get("proof_bundle_max_bytes", 1_900_000_000)
    gate.require(type(limit) is int and 0 < limit <= 1_900_000_000, "Invalid reviewed proof bundle byte limit")
    sizes = {path.relative_to(output).as_posix(): path.stat().st_size for path in output.rglob("*") if path.is_file()}
    record["proof_storage"] = {"max_bytes": limit, "payload_bytes": sum(sizes.values()), "files": sizes,
                               "source_artifact_zips_duplicated": False}
    # Reserve extra space for JSON formatting and ZIP metadata below the
    # verifier's two-gigabyte archive limit. Provider limits may be lower.
    gate.require(sum(sizes.values()) + len(json.dumps(record, indent=2).encode()) + 100_000 <= limit,
                 "Complete proof exceeds the reviewed byte limit: " + json.dumps(record["proof_storage"], sort_keys=True))
    (output / "provenance.json").write_text(json.dumps(record, indent=2) + "\n", encoding="utf-8")
    return record


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output-directory", type=Path, required=True)
    args = parser.parse_args()
    try:
        record = collect(Path(__file__).resolve().parents[1], args.output_directory)
        print("Original GitHub QA proof assembled for " + record["source"]["commit"]
              + ". Workflow completion and independent GitLab acceptance remain mandatory.")
        return 0
    except (gate.GateError, ValueError, OSError, subprocess.SubprocessError, zipfile.BadZipFile) as error:
        print("QA PROOF COLLECTION BLOCKED: " + str(error), file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())

