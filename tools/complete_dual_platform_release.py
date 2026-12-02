#!/usr/bin/env python3
"""Complete a release after two finished QA runs, without building or signing.

Provider IDs select original archives through authenticated provider APIs. No
caller-supplied artifact URL, cached acceptance file or in-progress QA is used.
The original owner signer remains responsible for any later signing step.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import shutil
import stat
import subprocess
import sys
import tempfile
from typing import Any, Callable
import urllib.error
import zipfile

import verify_dual_platform_provenance as gate
from require_dual_platform_release import current_source, require_release


def require(condition: bool, message: str) -> None:
    gate.require(condition, message)


def validate_archive_entries(entries: list[zipfile.ZipInfo]) -> None:
    require(0 < len(entries) <= 100_000, "Invalid proof archive entry count")
    require(sum(entry.file_size for entry in entries) <= 4_000_000_000,
            "Proof archive is larger than the supported extraction limit")
    names = set()
    for entry in entries:
        name = entry.filename
        path = PurePosixPath(name)
        require(bool(path.parts) and not path.is_absolute() and ".." not in path.parts
                and "\\" not in name and name.rstrip("/") == path.as_posix()
                and all(ord(character) >= 32 and ord(character) != 127 for character in name),
                "Unsafe proof archive member")
        require(path.as_posix() not in names, "Duplicate proof archive member")
        names.add(path.as_posix())
        require(stat.S_IFMT(entry.external_attr >> 16) in {0, stat.S_IFREG, stat.S_IFDIR},
                "Proof archive contains a link or special file")
        require(entry.file_size <= 2_000_000_000, "Oversized proof member")


def extract_archive(archive: Path, destination: Path) -> None:
    """Extract a new original-proof directory without links or ambiguous names."""
    require(not destination.exists(), "Proof destination already exists")
    with zipfile.ZipFile(archive) as source:
        entries = source.infolist()
        validate_archive_entries(entries)
        destination.mkdir(parents=True)
        for entry in entries:
            target = destination / entry.filename
            if entry.is_dir():
                target.mkdir(parents=True, exist_ok=True)
            else:
                target.parent.mkdir(parents=True, exist_ok=True)
                with source.open(entry) as incoming, target.open("xb") as output:
                    shutil.copyfileobj(incoming, output)


def pages(url: str, provider: str, key: str | None,
          fetch: Callable[[str, str], Any] = gate.api_get) -> list[dict[str, Any]]:
    result = []
    for page in range(1, 101):
        separator = "&" if "?" in url else "?"
        response = fetch(f"{url}{separator}per_page=100&page={page}", provider)
        batch = response.get(key) if key else response
        require(isinstance(batch, list), "Invalid provider list response")
        result.extend(batch)
        if len(batch) < 100:
            return result
    raise gate.GateError("Provider pagination did not terminate")


def github_artifact(policy: dict[str, Any], run_id: str, commit: str, name: str,
                    fetch: Callable[[str, str], Any] = gate.api_get) -> dict[str, Any]:
    artifacts = pages(f"https://api.github.com/repos/{policy['repository']}/actions/runs/{run_id}/artifacts",
                      "github", "artifacts", fetch)
    matches = [item for item in artifacts if item.get("name") == name and item.get("expired") is False]
    require(len(matches) == 1, "Missing or ambiguous complete GitHub producer artifact: " + name
            + ". No release evidence can be inferred from source snapshots or unrelated logs.")
    artifact = matches[0]
    require(str(artifact.get("id", "")).isdigit()
            and artifact.get("workflow_run", {}).get("id") == int(run_id)
            and artifact.get("workflow_run", {}).get("head_sha") == commit,
            "GitHub artifact belongs to another run or source")
    require(re.fullmatch(r"sha256:[0-9a-f]{64}", str(artifact.get("digest", ""))) is not None,
            "The original GitHub archive digest is missing")
    return artifact


def download_github_artifact(policy: dict[str, Any], artifact: dict[str, Any], target: Path,
                             download: Callable[[str, str, Path], None] = gate.download_archive) -> None:
    download(f"https://api.github.com/repos/{policy['repository']}/actions/artifacts/{artifact['id']}/zip",
             "github", target)
    require(gate.file_sha256(target) == artifact["digest"][7:], "Downloaded GitHub archive differs from its original digest")


def inspect_inputs(policy: dict[str, Any], commit: str, github_run: str,
                   gitlab_project: str, gitlab_pipeline: str,
                   fetch: Callable[[str, str], Any] = gate.api_get) -> dict[str, Any]:
    """Check completed run and producer identities without downloading payloads."""
    gate.validate_policy(policy)
    require(re.fullmatch(r"[0-9a-f]{40}", commit) is not None, "An exact source commit is required")
    require(all(re.fullmatch(r"[1-9][0-9]{0,19}", value) for value in (github_run, gitlab_project, gitlab_pipeline)),
            "Provider IDs must be positive integers")
    allowed = {str(project["id"]): project["path"] for project in policy["gitlab_projects"]}
    require(gitlab_project in allowed, "GitLab project is not part of the reviewed policy")
    require(os.environ.get("GITHUB_RUN_ID") != github_run,
            "A completion workflow cannot accept its own still-running execution")
    gh_run = fetch(f"https://api.github.com/repos/{policy['repository']}/actions/runs/{github_run}", "github")
    require(gh_run.get("head_sha") == commit
            and gh_run.get("status") == "completed" and gh_run.get("conclusion") == "success"
            and str(gh_run.get("path", "")).split("@", 1)[0] == policy["github_workflow_path"],
            "The selected GitHub QA run is not completed successfully for this source and workflow")
    gl_base = f"https://gitlab.com/api/v4/projects/{gitlab_project}"
    gl_run = fetch(f"{gl_base}/pipelines/{gitlab_pipeline}", "gitlab")
    require(gl_run.get("sha") == commit and gl_run.get("status") == "success",
            "The selected GitLab pipeline is not successful for the exact GitHub source")
    jobs = pages(f"{gl_base}/pipelines/{gitlab_pipeline}/jobs?include_retried=false", "gitlab", None, fetch)
    job_name = policy.get("gitlab_proof_job", "native:acceptance-proof")
    matches = [job for job in jobs if job.get("name") == job_name]
    require(len(matches) == 1, "Missing or ambiguous complete GitLab producer job: " + job_name
            + ". Required executed checks and artifact bytes must be produced by the selected pipeline.")
    gl_job = matches[0]
    require(gl_job.get("status") == "success" and not gl_job.get("allow_failure", False)
            and gl_job.get("pipeline", {}).get("id") == int(gitlab_pipeline)
            and gl_job.get("commit", {}).get("id") == commit and str(gl_job.get("id", "")).isdigit(),
            "GitLab proof job belongs to another source, pipeline or failed execution")
    artifact = github_artifact(policy, github_run, commit, policy.get("github_proof_artifact", "dual-platform-proof"), fetch)
    return {"github_run": gh_run, "gitlab_job": gl_job, "github_artifact": artifact}


def prepare_inputs(policy: dict[str, Any], commit: str, github_run: str,
                   gitlab_project: str, gitlab_pipeline: str, output: Path,
                   fetch: Callable[[str, str], Any] = gate.api_get,
                   download: Callable[[str, str, Path], None] = gate.download_archive) -> dict[str, Path]:
    require(not output.exists(), "Release preparation must use a new empty directory")
    selected = inspect_inputs(policy, commit, github_run, gitlab_project, gitlab_pipeline, fetch)
    gh_run, gl_job, artifact = selected["github_run"], selected["gitlab_job"], selected["github_artifact"]
    gl_base = f"https://gitlab.com/api/v4/projects/{gitlab_project}"
    output.mkdir(parents=True)
    gh_archive, gl_archive = output / "github.zip", output / "gitlab.zip"
    download_github_artifact(policy, artifact, gh_archive, download)
    download(f"{gl_base}/jobs/{gl_job['id']}/artifacts", "gitlab", gl_archive)
    extract_archive(gh_archive, output / "github")
    extract_archive(gl_archive, output / "gitlab")
    gh_record = gate.contained_file(output / "github", policy.get("github_proof_record", "provenance.json"))
    gl_record = gate.contained_file(output / "gitlab", policy.get("gitlab_proof_record", "dual-proof/provenance.json"))
    for provider, path, run_id in (("github", gh_record, github_run), ("gitlab", gl_record, gitlab_pipeline)):
        record = gate.read_json(path)
        require(record.get("source", {}).get("commit") == commit
                and record.get("environment", {}).get("provider") == provider
                and str(record.get("environment", {}).get("run_id", "")) == run_id,
                "Downloaded proof identifies another source, run or provider")
    require(str(gate.read_json(gl_record)["environment"].get("job_id")) == str(gl_job["id"]),
            "Downloaded GitLab proof belongs to another job")
    (output / "release-context.json").write_text(json.dumps({
        "repository": policy["repository"], "source_commit": commit, "github_run_id": github_run,
        "github_run_number": gh_run.get("run_number"), "source_branch": gh_run.get("head_branch"),
    }, indent=2) + "\n", encoding="utf-8")
    return {"github": gh_record, "gitlab": gl_record}


def release_apk(record_path: Path) -> Path:
    record = gate.read_json(record_path)
    matches = [item for item in record.get("artifacts", []) if item.get("kind") == "apk"]
    require(len(matches) == 1, "Exactly one already signed APK must be selected for publication")
    return gate.contained_file(record_path.parent, matches[0]["path"])


def verify_native_handoff(root: Path, apk: Path, output: Path, policy: dict[str, Any]) -> dict[str, Any]:
    """Bind the embedded PCK to a separately completed native dual-provider QA."""
    native_source = gate.read_json(root / "config/godot-source.json")
    revision = native_source.get("revision")
    require(isinstance(revision, str) and re.fullmatch(r"[0-9a-f]{40}", revision) is not None,
            "The exact native source revision is missing")
    require(revision not in policy.get("rejected_native_revisions", []),
            "This historical native pin is not the accepted consolidated game")
    handoff = gate.read_json(root / "config/godot-acceptance.json")
    require(handoff.get("schema") == "game.native-handoff/v1" and handoff.get("source_commit") == revision,
            "The committed native acceptance handoff is missing or stale")
    native_policy_path = root / "ci/native-dual-platform-policy.json"
    native_policy = gate.read_json(native_policy_path)
    engine_release = native_source.get("engine", "")
    engine_version = native_policy.get("engine", {}).get("version", "")
    require(native_policy.get("repository") == "Ullmann27/lumo-godot"
            and bool(engine_release) and (engine_version == engine_release
                or engine_version.startswith(engine_release + ".stable.")),
            "The native acceptance policy does not match the packaged runtime")
    records = prepare_inputs(native_policy, revision, str(handoff.get("github_run_id", "")),
                             str(handoff.get("gitlab_project_id", "")), str(handoff.get("gitlab_pipeline_id", "")),
                             output / "native")
    accepted_path = output / "native/acceptance.json"
    completed = subprocess.run([
        sys.executable, str(root / "tools/verify_dual_platform_provenance.py"), "verify",
        "--policy", str(native_policy_path), "--github", str(records["github"]),
        "--gitlab", str(records["gitlab"]), "--output", str(accepted_path),
    ], check=False)
    require(completed.returncode == 0, "The native GitHub/GitLab acceptance did not pass")
    accepted = gate.read_json(accepted_path)
    require(accepted.get("status") == "passed" and accepted.get("provider_status_verified") is True
            and accepted.get("source", {}).get("commit") == revision, "Native acceptance source differs")
    with zipfile.ZipFile(apk) as package:
        names = package.namelist()
        require(names.count("assets/lumo_game.pck") == 1 and names.count("assets/lumo_game_source.json") == 1,
                "The final APK has missing or ambiguous native resources")
        with package.open("assets/lumo_game.pck") as packed:
            pck_digest = hashlib.file_digest(packed, "sha256").hexdigest()
        pck_bytes = package.getinfo("assets/lumo_game.pck").file_size
        with package.open("assets/lumo_game_source.json") as provenance:
            packaged_source = json.load(provenance)
    require(packaged_source.get("revision") == revision
            and packaged_source.get("engine") == native_source.get("engine")
            and packaged_source.get("pck_sha256") == pck_digest and packaged_source.get("bytes") == pck_bytes,
            "The embedded PCK bytes and source provenance differ")
    require(handoff.get("pck_sha256") == pck_digest, "The handoff PCK checksum differs from the final APK")
    artifacts = accepted.get("artifacts", []) + accepted.get("github_artifacts", [])
    require(any(item.get("kind") == "pck" and item.get("source_commit") == revision
                and item.get("sha256") == pck_digest and item.get("bytes") == pck_bytes for item in artifacts),
            "The APK embeds a PCK that was not accepted by the two native QA runs")
    return {"source_commit": revision, "pck_sha256": pck_digest, "bytes": pck_bytes,
            "github_run": accepted["github_run"], "gitlab_pipeline": accepted["gitlab_pipeline"]}


def lumo_release_identity(root: Path, apk: Path, record: Path, policy: dict[str, Any],
                          require_publication: bool = True) -> tuple[str, str]:
    """Preserve the existing host order, source, package, ABI and native-pin gates."""
    require(policy["repository"] == "Ullmann27/lumo-lernen", "This publisher is only authorized for the LUMO host")
    order = gate.read_json(root / "config/intelligence-2-0-apk-request.json")
    require(not require_publication or order.get("publish") is True,
            "The committed host order does not request publication")
    version = order.get("version", "")
    require(re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+\+[1-9][0-9]*", version) is not None,
            "The committed host version is invalid")
    bound_record = gate.read_json(record)
    binding = bound_record.get("host_binding", {})
    provenance_path = gate.contained_file(record.parent, binding.get("path"))
    require(gate.file_sha256(provenance_path) == binding.get("sha256"),
            "Host build provenance differs from its original provider proof")
    provenance = gate.read_json(provenance_path)
    require(provenance.get("sha256") == gate.file_sha256(apk)
            and provenance.get("bytes") == apk.stat().st_size
            and provenance.get("flutter_source_commit") == bound_record["source"]["commit"],
            "The host build provenance does not bind the selected source and APK")
    require(provenance.get("godot", {}).get("revision") == gate.read_json(root / "config/godot-source.json")["revision"],
            "The packaged native revision differs from the committed Godot pin")
    require(provenance.get("package") == "dev.ullmann.lumo.lumo_lernen.coachpreview"
            and provenance.get("abis") == ["arm64-v8a"]
            and provenance.get("signingCertificateSha256") == policy["expected_signing_certificate_sha256"]
            and f"{provenance.get('versionName')}+{provenance.get('versionCode')}" == version,
            "Host package, ABI, original signer or version identity differs")
    executable = os.environ.get("AAPT2") or shutil.which("aapt2")
    require(bool(executable), "aapt2 is required for the actual final APK identity")
    badging = subprocess.check_output([str(executable), "dump", "badging", str(apk)], text=True)
    name, code = version.split("+")
    require(f"package: name='dev.ullmann.lumo.lumo_lernen.coachpreview' versionCode='{code}' versionName='{name}'" in badging
            and "native-code: 'arm64-v8a'" in badging.splitlines(), "Actual APK package/version/ABI differs")
    return version, "Lumo-Lernen-Test-" + version.replace("+", "-") + ".apk"


def publish_lumo(root: Path, apk: Path, record: Path, policy: dict[str, Any], acceptance: dict[str, Any],
                 temporary: Path) -> str:
    version, filename = lumo_release_identity(root, apk, record, policy)
    commit = acceptance["source"]["commit"]
    tag = "lumo-test-" + version.replace("+", "-") + "-" + commit[:12]
    repository = policy["repository"]
    query = "query($owner:String!,$name:String!,$tag:String!){repository(owner:$owner,name:$name){release(tagName:$tag){id}}}"
    owner, name = repository.split("/")
    response = json.loads(subprocess.check_output([
        "gh", "api", "graphql", "-f", "query=" + query, "-f", "owner=" + owner,
        "-f", "name=" + name, "-f", "tag=" + tag,
    ], text=True))
    require(not response.get("errors") and isinstance(response.get("data", {}).get("repository"), dict)
            and response["data"]["repository"].get("release") is None,
            "Release tag exists or its absence could not be verified; no release is overwritten")
    publication = temporary / "publication"
    publication.mkdir()
    target = publication / filename
    shutil.copyfile(apk, target)
    digest = gate.file_sha256(target)
    require(digest == gate.file_sha256(apk), "APK changed while staging publication")
    (publication / "SHA256SUMS.txt").write_text(digest + "  " + filename + "\n", encoding="utf-8")
    (publication / "DUAL-PLATFORM-ACCEPTANCE.json").write_text(json.dumps(acceptance, indent=2) + "\n", encoding="utf-8")
    notes = publication / "release-notes.md"
    notes.write_text(
        f"LUMO Lernen {version}, ARM64.\n\nSource: `{commit}`.\n\n"
        f"GitHub QA: {acceptance['github_run']}\n\nGitLab QA: {acceptance['gitlab_pipeline']}\n\n"
        f"APK SHA-256: `{digest}`. Bytes: {target.stat().st_size}.\n\n"
        "The two completed CI runs and the original downloaded artifacts were checked before publication. "
        "A physical-device test is not implied by this release.\n", encoding="utf-8")
    subprocess.run([
        "gh", "release", "create", tag, str(target), str(publication / "SHA256SUMS.txt"),
        str(publication / "DUAL-PLATFORM-ACCEPTANCE.json"), "--repo", repository, "--target", commit,
        "--title", "Lumo Test-APK " + version, "--notes-file", str(notes), "--prerelease", "--latest=false",
    ], check=True)
    readback = temporary / "readback"
    subprocess.run(["gh", "release", "download", tag, "--repo", repository, "--pattern", filename, "--dir", str(readback)], check=True)
    require(gate.file_sha256(readback / filename) == digest, "Published APK readback differs")
    return f"https://github.com/{repository}/releases/download/{tag}/{filename}"


def preflight_requirements(root: Path, policy: dict[str, Any]) -> None:
    """Name missing producers before expensive archive/toolchain downloads."""
    if policy.get("repository") != "Ullmann27/lumo-lernen":
        return
    require(policy.get("gitlab_projects") == [{"id": 88341389, "path": "continuum-devicce-ai-group1/lumo-lernen"}],
            "The LUMO host completion is restricted to GitLab project 88341389")
    # Imported only after this module has initialized; the collector shares the
    # same exact source/plan validation and does not execute at import time.
    from collect_github_dual_platform_proof import validate_plan
    validate_plan(policy, gate.read_json(root / "ci/github-proof-plan.json"))
    required = ("config/godot-acceptance.json", "ci/native-dual-platform-policy.json")
    missing = [name for name in required if not (root / name).is_file()]
    require(not missing, "Complete native acceptance producer inputs are missing: " + ", ".join(missing)
            + ". No host or native release is approved.")
    native = gate.read_json(root / "config/godot-source.json")
    handoff = gate.read_json(root / required[0])
    require(handoff.get("schema") == "game.native-handoff/v1" and handoff.get("source_commit") == native.get("revision"),
            "Committed native acceptance is missing or bound to an older PCK source")
    gate.validate_policy(gate.read_json(root / required[1]))


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source-commit", required=True)
    parser.add_argument("--github-run-id", required=True)
    parser.add_argument("--gitlab-project-id", required=True)
    parser.add_argument("--gitlab-pipeline-id", required=True)
    parser.add_argument("--output-directory", type=Path, required=True)
    parser.add_argument("--prepare-only", action="store_true")
    parser.add_argument("--preflight-only", action="store_true")
    parser.add_argument("--publish-lumo", action="store_true")
    parser.add_argument("--publish-imperathen", action="store_true")
    args = parser.parse_args(argv)
    try:
        require(sum((args.prepare_only, args.preflight_only, args.publish_lumo, args.publish_imperathen)) <= 1,
                "Choose only one preparation or publication mode")
        if not os.environ.get("GITHUB_TOKEN") and os.environ.get("GH_TOKEN"):
            os.environ["GITHUB_TOKEN"] = os.environ["GH_TOKEN"]
        root = Path(__file__).resolve().parents[1]
        policy_path = root / "ci/dual-platform-policy.json"
        policy = gate.read_json(policy_path)
        commit, _ = current_source(root)
        require(policy.get("release_checkout_mode") == "separate-signer" or args.source_commit == commit,
                "Completion checkout is not the exact tested product commit")
        if not args.prepare_only:
            preflight_requirements(root, policy)
        if args.preflight_only:
            inspect_inputs(policy, args.source_commit, args.github_run_id, args.gitlab_project_id, args.gitlab_pipeline_id)
            print("Completed producer metadata verified. No APK/PCK bytes, dual-platform acceptance or publication verified.")
            return 0
        records = prepare_inputs(policy, args.source_commit, args.github_run_id, args.gitlab_project_id,
                                 args.gitlab_pipeline_id, args.output_directory)
        prepared = {provider: str(path.resolve()) for provider, path in records.items()}
        (args.output_directory / "release-inputs.json").write_text(json.dumps(prepared, indent=2) + "\n", encoding="utf-8")
        if args.prepare_only:
            print("Original proof archives downloaded. No acceptance, signing or publication was performed.")
            return 0
        apk = release_apk(records["github"])
        acceptance = require_release(root, [apk], policy_path, records["github"], records["gitlab"],
                                     args.source_commit, policy["repository"])
        if policy["repository"] == "Ullmann27/lumo-lernen":
            version, filename = lumo_release_identity(root, apk, records["github"], policy, require_publication=False)
            acceptance["host_identity"] = {"version": version, "filename": filename,
                                            "package": "dev.ullmann.lumo.lumo_lernen.coachpreview", "abis": ["arm64-v8a"],
                                            "signing_certificate_sha256": policy["expected_signing_certificate_sha256"]}
            acceptance["native_handoff"] = verify_native_handoff(root, apk, args.output_directory, policy)
        (args.output_directory / "acceptance.json").write_text(json.dumps(acceptance, indent=2) + "\n", encoding="utf-8")
        if args.publish_lumo:
            print(publish_lumo(root, apk, records["github"], policy, acceptance, args.output_directory))
        elif args.publish_imperathen:
            require(policy["repository"] == "Ullmann27/Imperathen", "Wrong repository for the Imperathen publisher")
            context = gate.read_json(args.output_directory / "release-context.json")
            require(isinstance(context.get("github_run_number"), int)
                    and isinstance(context.get("source_branch"), str) and bool(context["source_branch"]),
                    "The completed Imperathen QA run lacks its original publication context")
            environment = dict(os.environ, GITHUB_SHA=args.source_commit, GITHUB_RUN_ID=args.github_run_id,
                               GITHUB_RUN_NUMBER=str(context["github_run_number"]),
                               GITHUB_REF="refs/heads/" + context["source_branch"],
                               GITHUB_REF_NAME=context["source_branch"], GH_REPO=policy["repository"],
                               DUAL_PLATFORM_GITHUB_EVIDENCE=str(records["github"].resolve()),
                               DUAL_PLATFORM_GITLAB_EVIDENCE=str(records["gitlab"].resolve()))
            subprocess.run([sys.executable, str(root / "tools/publish_village_download.py")],
                           cwd=root, env=environment, check=True)
        else:
            print("Both completed QA runs and actual APK bytes are accepted. Existing owner publication rules still apply.")
        return 0
    except (gate.GateError, ValueError, OSError, subprocess.SubprocessError, zipfile.BadZipFile) as error:
        print("RELEASE COMPLETION BLOCKED: " + str(error), file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
