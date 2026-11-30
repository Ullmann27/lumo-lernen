#!/usr/bin/env python3
"""Collect original output from successful jobs in the current GitHub QA run.

This job produces a proof archive before the workflow finishes. A separate
completion workflow verifies the final provider status and the independent
GitLab run. The collector does not publish or claim dual-platform acceptance.
"""
from __future__ import annotations

import argparse
from datetime import datetime, timezone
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
from complete_dual_platform_release import pages, github_artifact, download_github_artifact, extract_archive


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
    gate.require(plan.get("schema") == "game.github-proof-plan/v1", "Invalid job proof plan")
    gate.require({item["id"] for item in plan["checks"]} == {item["id"] for item in policy["required_checks"]}
                 and len(plan["checks"]) == len(policy["required_checks"]), "Job plan differs from required checks")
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
    engine_version = subprocess.check_output([str(engine), "--version"], text=True).strip()
    gate.require(engine_version.startswith(policy["engine"]["version"] + ".")
                 and gate.file_sha256(engine) == policy["engine"]["binary_sha256"],
                 "Actual engine differs from the reviewed version or binary")
    output.mkdir(parents=True)
    (output / "source-files.json").write_text(json.dumps(inventory, indent=2) + "\n", encoding="utf-8")
    (output / "evidence").mkdir()
    validations = []
    original_artifacts = {}
    with tempfile.TemporaryDirectory(prefix="lumo-original-qa-artifacts-") as temporary:
        temporary = Path(temporary)
        for check in plan["checks"]:
            evidence_path = output / "evidence" / (check["id"] + ".zip")
            with zipfile.ZipFile(evidence_path, "w", zipfile.ZIP_STORED) as evidence:
                evidence.writestr("executed-jobs.json", json.dumps(selected[check["id"]], indent=2))
                for name_template in check["artifacts"]:
                    name = name_template.replace("{run_id}", run_id)
                    if name not in original_artifacts:
                        metadata = github_artifact(policy, run_id, source["commit"], name)
                        archive = temporary / (str(metadata["id"]) + ".zip")
                        download_github_artifact(policy, metadata, archive)
                        original_artifacts[name] = (metadata, archive)
                    metadata, archive = original_artifacts[name]
                    evidence.write(archive, name + ".zip")
                    evidence.writestr(name + ".metadata.json", json.dumps(metadata, indent=2))
            validations.append({"id": check["id"], "status": "passed", "executed": True, "return_code": 0,
                                "evidence": evidence_path.relative_to(output).as_posix(),
                                "evidence_sha256": gate.file_sha256(evidence_path)})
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
        (output / "host").mkdir()
        host_provenance = output / "host/BUILD-PROVENANCE.json"
        shutil.copyfile(provenance_path, host_provenance)
    started = min(gate.timestamp(job["started_at"], "QA job start") for jobs in selected.values() for job in jobs)
    record = {
        "schema": gate.PROVENANCE_SCHEMA, "source": source, "source_manifest": "source-files.json",
        "environment": {"provider": "github", "run_id": run_id, "job_id": str(own_jobs[0]["id"]),
                        "url": f"https://github.com/{policy['repository']}/actions/runs/{run_id}",
                        "fresh_checkout": True, "fresh_import": True,
                        "engine_version": policy["engine"]["version"], "engine_binary_sha256": gate.file_sha256(engine),
                        "started_at": started.isoformat(), "finished_at": datetime.now(timezone.utc).isoformat()},
        "validation": {"plan_sha256": gate.object_sha256(policy), "status": "passed", "checks": validations},
        "artifacts": [{"kind": "apk", "path": apk.relative_to(output).as_posix(), "bytes": apk.stat().st_size,
                       "sha256": gate.file_sha256(apk), "source_commit": source["commit"],
                       "signing_certificate_sha256": policy["expected_signing_certificate_sha256"]}],
        "host_binding": {"path": "host/BUILD-PROVENANCE.json", "sha256": gate.file_sha256(host_provenance)},
    }
    gate.validate_record(record, output, policy, "github")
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
