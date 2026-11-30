#!/usr/bin/env python3
"""Fail-closed release gate for identical game sources tested on GitHub and GitLab.

The verifier does not execute tests or turn an imported repository into a passed
build. It checks complete, independently produced evidence and artifact bytes,
then re-reads both providers' actual completed runs. No offline release mode is
provided. Unit tests call the pure validators with explicit fixtures.
"""

from __future__ import annotations

import argparse
from datetime import datetime, timezone
import fnmatch
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import shutil
import subprocess
import sys
import tempfile
from typing import Any, Callable
import urllib.error
import urllib.parse
import urllib.request
import zipfile


POLICY_SCHEMA = "game.dual-ci-policy/v1"
PROVENANCE_SCHEMA = "game.dual-ci-provenance/v1"
ACCEPTANCE_SCHEMA = "game.dual-ci-acceptance/v1"
HEX40 = re.compile(r"[0-9a-f]{40}\Z")
HEX64 = re.compile(r"[0-9a-f]{64}\Z")
CHECK_ID = re.compile(r"[A-Za-z0-9][A-Za-z0-9_.-]{0,127}\Z")


class GateError(ValueError):
    """An absent, contradictory, incomplete, or failed acceptance requirement."""


def canonical_bytes(value: Any) -> bytes:
    return json.dumps(value, ensure_ascii=False, sort_keys=True, separators=(",", ":")).encode("utf-8")


def object_sha256(value: Any) -> str:
    return hashlib.sha256(canonical_bytes(value)).hexdigest()


def file_sha256(path: Path) -> str:
    with path.open("rb") as source:
        return hashlib.file_digest(source, "sha256").hexdigest()


def require(condition: bool, message: str) -> None:
    if not condition:
        raise GateError(message)


def read_json(path: Path) -> dict[str, Any]:
    value = json.loads(path.read_text(encoding="utf-8"))
    require(isinstance(value, dict), f"Expected an object: {path}")
    return value


def timestamp(value: Any, label: str) -> datetime:
    require(isinstance(value, str), f"Missing timestamp: {label}")
    try:
        result = datetime.fromisoformat(value.replace("Z", "+00:00"))
    except ValueError as error:
        raise GateError(f"Invalid timestamp: {label}") from error
    require(result.tzinfo is not None, f"Timestamp needs a timezone: {label}")
    return result


def validate_policy(policy: dict[str, Any]) -> None:
    require(policy.get("schema") == POLICY_SCHEMA, "Unsupported policy schema")
    require(policy.get("primary_provider") == "github", "GitHub must remain the source of record")
    require(policy.get("independent_provider") == "gitlab", "GitLab must be the independent provider")
    require(re.fullmatch(r"[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+", str(policy.get("repository", ""))) is not None,
            "The canonical GitHub repository is missing")
    projects = policy.get("gitlab_projects")
    require(isinstance(projects, list) and bool(projects), "No independently verified GitLab project is configured")
    for project in projects:
        require(isinstance(project, dict) and str(project.get("id", "")).isdigit(), "Invalid GitLab project ID")
        require(re.fullmatch(r"[A-Za-z0-9_.-]+(?:/[A-Za-z0-9_.-]+)+", str(project.get("path", ""))) is not None,
                "Invalid GitLab project path")
    checks = policy.get("required_checks")
    require(isinstance(checks, list) and bool(checks), "The mandatory check roster is empty")
    names = []
    for check in checks:
        require(isinstance(check, dict) and CHECK_ID.fullmatch(str(check.get("id", ""))) is not None,
                "Invalid mandatory check ID")
        require(bool(str(check.get("scope", "")).strip()), "A check needs an explicit scope")
        names.append(check["id"])
    require(len(names) == len(set(names)), "Duplicate mandatory check IDs")
    require(policy.get("require_fresh_import") is True, "A fresh independent import is mandatory")
    required_kinds = policy.get("required_artifact_kinds")
    require(isinstance(required_kinds, list) and bool(required_kinds), "No required deliverable is configured")
    require(all(kind in {"pck", "apk", "apk-unsigned"} for kind in required_kinds), "Unsupported artifact kind")
    require(len(required_kinds) == len(set(required_kinds)), "Duplicate artifact kind")
    if "apk" in required_kinds or policy.get("final_signed_apk_required") is True:
        require(HEX64.fullmatch(str(policy.get("expected_signing_certificate_sha256", ""))) is not None,
                "APK acceptance needs the independently established signing-certificate SHA256")
    engine = policy.get("engine")
    require(isinstance(engine, dict) and bool(engine.get("version")), "The actual engine/toolchain version is missing")
    require(HEX64.fullmatch(str(engine.get("binary_sha256", ""))) is not None,
            "The engine/toolchain binary SHA256 is missing")
    for key in ("resources_prefixes", "dependency_globs"):
        require(isinstance(policy.get(key), list) and bool(policy[key]), f"Missing source coverage: {key}")
    workflow = policy.get("github_workflow_path", "")
    require(isinstance(workflow, str) and workflow.startswith(".github/workflows/") and workflow.endswith((".yml", ".yaml")),
            "A dedicated GitHub acceptance workflow is required")


def git(root: Path, *args: str) -> bytes:
    return subprocess.check_output(["git", "-C", str(root), *args], stderr=subprocess.PIPE)


def collect_source(root: Path, policy: dict[str, Any]) -> tuple[dict[str, str], list[dict[str, Any]]]:
    """Hash actual checked-out bytes, including LFS resources; reject dirty sources."""
    validate_policy(policy)
    root = root.resolve()
    import_cache = root / ".godot"
    require(not import_cache.exists() or (import_cache.is_dir() and not any(import_cache.iterdir())),
            "Source snapshot must precede the fresh Godot import; an existing import cache is not independent evidence")
    commit = git(root, "rev-parse", "HEAD").decode().strip()
    tree = git(root, "rev-parse", "HEAD^{tree}").decode().strip()
    require(HEX40.fullmatch(commit) is not None and HEX40.fullmatch(tree) is not None, "Invalid source revision")
    require(not git(root, "diff", "HEAD", "--no-ext-diff", "--name-only", "-z"), "Tracked source differs from HEAD")
    require(not git(root, "ls-files", "--others", "--exclude-standard", "-z"), "Untracked source exists in the checkout")
    entries = []
    raw_entries = git(root, "ls-files", "--stage", "-z").split(b"\0")
    for raw in raw_entries:
        if not raw:
            continue
        header, raw_name = raw.split(b"\t", 1)
        mode, blob, stage = header.decode("ascii").split()
        name = raw_name.decode("utf-8")
        require(stage == "0", f"Unresolved index entry: {name}")
        require(mode in {"100644", "100755", "120000"}, f"Submodule or unsupported source mode requires explicit provenance: {name}")
        path = root / name
        if mode == "120000":
            require(path.is_symlink(), f"Missing tracked symlink: {name}")
            target = path.resolve(strict=True)
            require(target.is_relative_to(root), f"Symlink leaves the source checkout: {name}")
            payload = os.readlink(path).encode("utf-8")
            digest, size = hashlib.sha256(payload).hexdigest(), len(payload)
        else:
            require(path.is_file() and not path.is_symlink(), f"Missing tracked file: {name}")
            with path.open("rb") as source:
                beginning = source.read(128)
            require(not beginning.startswith(b"version https://git-lfs.github.com/spec/v1"), f"Unmaterialized Git LFS resource: {name}")
            digest, size = file_sha256(path), path.stat().st_size
        entries.append({"path": name, "mode": mode, "git_blob": blob, "bytes": size, "sha256": digest})
    entries.sort(key=lambda item: item["path"])
    resources = [entry for entry in entries if any(entry["path"].startswith(prefix) for prefix in policy["resources_prefixes"])]
    dependencies = [entry for entry in entries if any(fnmatch.fnmatchcase(entry["path"], pattern) for pattern in policy["dependency_globs"])]
    require(bool(entries) and bool(resources) and bool(dependencies), "Source/resource/dependency inventory is incomplete")
    source = {"repository": policy["repository"], "commit": commit, "tree": tree,
              "files_sha256": object_sha256(entries), "resources_sha256": object_sha256(resources),
              "dependencies_sha256": object_sha256(dependencies)}
    return source, entries


def contained_file(root: Path, value: Any) -> Path:
    require(isinstance(value, str) and bool(value), "Missing evidence path")
    relative = PurePosixPath(value)
    require(not relative.is_absolute() and ".." not in relative.parts and "\\" not in value,
            "Evidence path must stay inside its downloaded artifact")
    candidate = root / relative
    require(not candidate.is_symlink(), "Symlink evidence is not accepted")
    resolved = candidate.resolve(strict=True)
    require(resolved.is_relative_to(root.resolve()) and resolved.is_file(), "Evidence leaves its artifact directory")
    return resolved


def verify_apk_signature(path: Path, expected: str) -> str:
    executable = os.environ.get("APKSIGNER") or shutil.which("apksigner")
    require(bool(executable), "apksigner is required to independently verify the APK signature")
    completed = subprocess.run([str(executable), "verify", "--verbose", "--print-certs", str(path)],
                               text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, check=False)
    require(completed.returncode == 0, "apksigner rejected the actual APK")
    certificates = re.findall(r"Signer #\d+ certificate SHA-256 digest:\s*([0-9a-fA-F]{64})", completed.stdout)
    require(len(certificates) == 1 and certificates[0].lower() == expected, "The APK signing certificate changed or is ambiguous")
    return certificates[0].lower()


def validate_record(record: dict[str, Any], root: Path, policy: dict[str, Any], provider: str,
                    signature_verifier: Callable[[Path, str], str] = verify_apk_signature) -> dict[str, Any]:
    validate_policy(policy)
    require(record.get("schema") == PROVENANCE_SCHEMA, "Unsupported provenance schema")
    source = record.get("source", {})
    require(source.get("repository") == policy["repository"], "Evidence belongs to a different repository")
    for key in ("commit", "tree"):
        require(HEX40.fullmatch(str(source.get(key, ""))) is not None, f"Missing exact source {key}")
    for key in ("files_sha256", "resources_sha256", "dependencies_sha256"):
        require(HEX64.fullmatch(str(source.get(key, ""))) is not None, f"Missing source inventory: {key}")
    inventory_path = contained_file(root, record.get("source_manifest"))
    inventory = json.loads(inventory_path.read_text(encoding="utf-8"))
    require(isinstance(inventory, list) and bool(inventory), "The source-file manifest is empty")
    require(object_sha256(inventory) == source["files_sha256"], "Source-file manifest checksum mismatch")
    paths = []
    for entry in inventory:
        require(isinstance(entry, dict), "Malformed source-file entry")
        path = entry.get("path", "")
        require(isinstance(path, str) and bool(path) and not PurePosixPath(path).is_absolute() and ".." not in PurePosixPath(path).parts,
                "Invalid source-file path")
        require(HEX64.fullmatch(str(entry.get("sha256", ""))) is not None and isinstance(entry.get("bytes"), int) and entry["bytes"] >= 0,
                "Invalid source-file digest or size")
        require(HEX40.fullmatch(str(entry.get("git_blob", ""))) is not None and entry.get("mode") in {"100644", "100755", "120000"},
                "Invalid source Git blob or mode")
        paths.append(path)
    require(paths == sorted(set(paths)), "Source-file manifest has duplicate or unordered paths")
    resources = [entry for entry in inventory if any(entry["path"].startswith(prefix) for prefix in policy["resources_prefixes"])]
    dependencies = [entry for entry in inventory if any(fnmatch.fnmatchcase(entry["path"], pattern) for pattern in policy["dependency_globs"])]
    require(bool(resources) and object_sha256(resources) == source["resources_sha256"], "Resource manifest checksum mismatch")
    require(bool(dependencies) and object_sha256(dependencies) == source["dependencies_sha256"], "Dependency manifest checksum mismatch")
    environment = record.get("environment", {})
    require(environment.get("provider") == provider, "Evidence has the wrong execution provider")
    require(environment.get("fresh_checkout") is True and environment.get("fresh_import") is True,
            "Reused checkouts or import caches cannot establish independent acceptance")
    require(str(environment.get("run_id", "")).isdigit() and bool(environment.get("job_id")), "CI execution IDs are missing")
    require(environment.get("engine_version") == policy["engine"]["version"], "Engine/toolchain version differs")
    require(environment.get("engine_binary_sha256") == policy["engine"]["binary_sha256"], "Engine/toolchain binary differs")
    started = timestamp(environment.get("started_at"), "CI start")
    finished = timestamp(environment.get("finished_at"), "CI finish")
    require(finished >= started, "CI end precedes start")
    if provider == "github":
        expected_url = f"https://github.com/{policy['repository']}/actions/runs/{environment['run_id']}"
        require(environment.get("url") == expected_url, "GitHub run URL differs from its repository/run ID")
    else:
        allowed = {str(project["id"]): project["path"] for project in policy["gitlab_projects"]}
        project_id = str(environment.get("project_id", ""))
        require(project_id in allowed, "GitLab evidence belongs to an unconfigured project")
        expected_url = f"https://gitlab.com/{allowed[project_id]}/-/pipelines/{environment['run_id']}"
        require(environment.get("url") == expected_url, "GitLab pipeline URL differs from its project/run ID")
        if policy.get("gitlab_source_transport") == "fresh-canonical-checkout":
            require(environment.get("source_transport") == "fresh-canonical-checkout", "GitLab did not freshly fetch the exact canonical product")
            require(HEX40.fullmatch(str(environment.get("execution_commit", ""))) is not None, "GitLab execution commit is missing")
            require(HEX40.fullmatch(str(environment.get("execution_tree", ""))) is not None, "GitLab execution tree is missing")
            require(str(environment.get("github_acceptance_run", "")).isdigit(), "First-provider run binding is missing")
    if policy.get("require_build_dependency_manifest") is True:
        dependency_file = contained_file(root, environment.get("dependency_manifest"))
        require(file_sha256(dependency_file) == environment.get("dependency_manifest_sha256"), "Installed dependency manifest differs")
        installed = read_json(dependency_file)
        require(set(installed) == {check["id"] for check in policy["required_checks"]}, "Installed dependencies do not cover every mandatory check")
        require(all(isinstance(item, dict) and item.get("platform_packages") and item.get("python_packages") for item in installed.values()), "Installed build dependencies are incomplete")
    validation = record.get("validation", {})
    require(validation.get("status") == "passed", "Failed, blocked, skipped or incomplete QA is not acceptance")
    require(validation.get("plan_sha256") == object_sha256(policy), "The required test policy changed")
    checks = validation.get("checks")
    require(isinstance(checks, list) and bool(checks), "No executed test evidence")
    names = []
    for check in checks:
        require(isinstance(check, dict) and CHECK_ID.fullmatch(str(check.get("id", ""))) is not None, "Invalid executed check")
        names.append(check["id"])
        require(check.get("status") == "passed" and check.get("executed") is True and check.get("return_code") == 0,
                f"Check did not execute successfully: {check['id']}")
        path = contained_file(root, check.get("evidence"))
        require(path.stat().st_size > 0 and file_sha256(path) == check.get("evidence_sha256"),
                f"Missing or changed check evidence: {check['id']}")
    require(len(names) == len(set(names)), "Duplicate executed check IDs")
    required = {check["id"] for check in policy["required_checks"]}
    require(required.issubset(names), "Required checks are absent: " + ", ".join(sorted(required - set(names))))
    artifacts = record.get("artifacts")
    require(isinstance(artifacts, list) and bool(artifacts), "No verified deliverable exists")
    kinds = []
    artifact_paths = set()
    for artifact in artifacts:
        require(isinstance(artifact, dict) and artifact.get("kind") in {"apk", "pck", "apk-unsigned"}, "Unsupported deliverable")
        path = contained_file(root, artifact.get("path"))
        require(path not in artifact_paths, "Duplicate artifact path")
        artifact_paths.add(path)
        kinds.append(artifact["kind"])
        require(artifact.get("source_commit") == source["commit"], "Deliverable contains an old or unknown source pin")
        require(path.stat().st_size > 0 and path.stat().st_size == artifact.get("bytes"), "Deliverable size differs")
        require(file_sha256(path) == artifact.get("sha256"), "Deliverable checksum differs")
        if artifact["kind"] == "pck":
            with path.open("rb") as package:
                require(package.read(4) == b"GDPC", "The PCK artifact is not an actual Godot pack")
        if artifact["kind"] == "apk":
            expected = policy.get("expected_signing_certificate_sha256", "")
            require(HEX64.fullmatch(expected) is not None, "An APK needs a pinned signing certificate")
            require(artifact.get("signing_certificate_sha256") == expected, "Recorded APK signing certificate differs")
            require(signature_verifier(path, expected) == expected, "Actual APK signature differs")
        if artifact["kind"] == "apk-unsigned":
            require(not artifact.get("signing_certificate_sha256"), "Unsigned QA artifacts must not claim original signing")
            with zipfile.ZipFile(path) as package:
                require("AndroidManifest.xml" in package.namelist(), "Unsigned QA artifact is not an APK")
    require(set(policy["required_artifact_kinds"]).issubset(kinds), "A required artifact kind is absent")
    return record


def validate_pair(github: dict[str, Any], gitlab: dict[str, Any], policy: dict[str, Any]) -> dict[str, Any]:
    if policy.get("gitlab_source_transport") == "fresh-canonical-checkout":
        require(str(gitlab["environment"].get("github_acceptance_run")) == str(github["environment"]["run_id"]), "GitLab was started for a different first-provider acceptance run")
    require(github["source"] == gitlab["source"], "GitHub and GitLab did not test identical source, resources and dependencies")
    if policy.get("require_build_dependency_manifest") is True:
        require(github["environment"].get("dependency_manifest_sha256") == gitlab["environment"].get("dependency_manifest_sha256"), "Installed build dependencies differ between providers")
    require(github["validation"]["plan_sha256"] == gitlab["validation"]["plan_sha256"] == object_sha256(policy),
            "The two providers did not execute the same mandatory policy")
    require(timestamp(github["environment"]["finished_at"], "GitHub finish") <= timestamp(gitlab["environment"]["started_at"], "GitLab start"),
            "The independent GitLab acceptance must start after the GitHub acceptance completed")
    return {"schema": ACCEPTANCE_SCHEMA, "status": "passed", "source": github["source"],
            "policy_sha256": object_sha256(policy),
            "github_run": github["environment"]["url"], "gitlab_pipeline": gitlab["environment"]["url"],
            "artifacts": gitlab["artifacts"], "github_artifacts": github["artifacts"],
            "verified_at": datetime.now(timezone.utc).isoformat()}


def api_headers(provider: str) -> dict[str, str]:
    headers = {"Accept": "application/json", "User-Agent": "game-dual-platform-gate/1"}
    if provider == "github" and os.environ.get("GITHUB_TOKEN"):
        headers["Authorization"] = "Bearer " + os.environ["GITHUB_TOKEN"]
    elif provider == "gitlab":
        if os.environ.get("GITLAB_TOKEN"):
            headers["PRIVATE-TOKEN"] = os.environ["GITLAB_TOKEN"]
        elif os.environ.get("CI_JOB_TOKEN"):
            headers["JOB-TOKEN"] = os.environ["CI_JOB_TOKEN"]
    return headers


class SafeRedirect(urllib.request.HTTPRedirectHandler):
    """Provider artifact redirects must never forward credentials to another host."""
    def redirect_request(self, request: urllib.request.Request, response: Any, code: int,
                         message: str, headers: Any, new_url: str) -> urllib.request.Request | None:
        require(urllib.parse.urlparse(new_url).scheme == "https", "Artifact redirect is not HTTPS")
        redirected = super().redirect_request(request, response, code, message, headers, new_url)
        if redirected is not None and urllib.parse.urlparse(new_url).netloc != urllib.parse.urlparse(request.full_url).netloc:
            for name in ("Authorization", "Private-token", "Job-token"):
                redirected.remove_header(name)
        return redirected


def api_get(url: str, provider: str) -> Any:
    try:
        opener = urllib.request.build_opener(SafeRedirect())
        with opener.open(urllib.request.Request(url, headers=api_headers(provider)), timeout=45) as response:
            return json.load(response)
    except (urllib.error.URLError, json.JSONDecodeError) as error:
        # Do not print headers, token values or response bodies on authorization errors.
        raise GateError(f"Cannot verify the {provider} run with its provider API; acceptance remains blocked") from error


def verify_remote_runs(github: dict[str, Any], gitlab: dict[str, Any], policy: dict[str, Any],
                       fetch: Callable[[str, str], Any] = api_get) -> dict[str, Any]:
    gh_run_id = github["environment"]["run_id"]
    gh_url = f"https://api.github.com/repos/{policy['repository']}/actions/runs/{gh_run_id}"
    gh_run = fetch(gh_url, "github")
    require(gh_run.get("head_sha") == github["source"]["commit"], "GitHub API reports a different source commit")
    require(gh_run.get("status") == "completed" and gh_run.get("conclusion") == "success", "GitHub did not complete successfully")
    require(str(gh_run.get("path", "")).split("@", 1)[0] == policy["github_workflow_path"], "GitHub evidence uses a different acceptance workflow")
    gh_jobs = []
    for page in range(1, 101):
        batch = fetch(f"{gh_url}/jobs?filter=latest&per_page=100&page={page}", "github").get("jobs", [])
        gh_jobs.extend(batch)
        if len(batch) < 100:
            break
    else:
        raise GateError("GitHub job pagination did not terminate")
    require(bool(gh_jobs), "GitHub has no executed jobs")
    for job in gh_jobs:
        require(job.get("status") == "completed" and job.get("conclusion") == "success" and bool(job.get("steps")),
                "A GitHub job was blocked, skipped, incomplete or unsuccessful")
    gh_finished = max(timestamp(job.get("completed_at"), "GitHub job finish") for job in gh_jobs)
    gl_env = gitlab["environment"]
    gl_url = f"https://gitlab.com/api/v4/projects/{gl_env['project_id']}/pipelines/{gl_env['run_id']}"
    gl_run = fetch(gl_url, "gitlab")
    execution_commit = gl_env.get("execution_commit") if policy.get("gitlab_source_transport") == "fresh-canonical-checkout" else gitlab["source"]["commit"]
    require(gl_run.get("sha") == execution_commit, "GitLab API reports a different execution commit")
    if policy.get("gitlab_source_transport") == "fresh-canonical-checkout":
        variables = fetch(gl_url + "/variables", "gitlab")
        require(isinstance(variables, list) and all(isinstance(item, dict) and isinstance(item.get("key"), str) and isinstance(item.get("value"), str) for item in variables), "GitLab source-transport parameters cannot be verified")
        require(len({item["key"] for item in variables}) == len(variables), "GitLab source-transport parameters contain duplicate keys")
        values = {item["key"]: item["value"] for item in variables}
        require(values.get("LUMO_PRODUCT_COMMIT") == gitlab["source"]["commit"], "GitLab requested another canonical product commit")
        require(values.get("LUMO_GITHUB_ACCEPTANCE_RUN") == str(gh_run_id), "GitLab requested another completed GitHub run")
    require(gl_run.get("status") == "success", "GitLab did not complete successfully")
    require(timestamp(gl_run.get("started_at"), "GitLab provider start") >= gh_finished,
            "Provider timestamps do not prove GitHub-first independent acceptance")
    gl_jobs = []
    for page in range(1, 101):
        batch = fetch(f"{gl_url}/jobs?include_retried=false&per_page=100&page={page}", "gitlab")
        require(isinstance(batch, list), "Invalid GitLab job response")
        gl_jobs.extend(batch)
        if len(batch) < 100:
            break
    else:
        raise GateError("GitLab job pagination did not terminate")
    require(bool(gl_jobs), "GitLab has no executed jobs")
    for job in gl_jobs:
        require(job.get("status") == "success" and job.get("started_at") and job.get("finished_at") and not job.get("allow_failure", False),
                "A required GitLab job is absent, allowed to fail, skipped or unsuccessful")
    return {"github_run": gh_run, "github_jobs": gh_jobs, "gitlab_pipeline": gl_run, "gitlab_jobs": gl_jobs}


def verify_source_tree(record: dict[str, Any], proof_root: Path, policy: dict[str, Any],
                       fetch: Callable[[str, str], Any] = api_get) -> None:
    source = record["source"]
    prefix = f"https://api.github.com/repos/{policy['repository']}/git"
    commit = fetch(f"{prefix}/commits/{source['commit']}", "github")
    require(commit.get("sha") == source["commit"] and commit.get("tree", {}).get("sha") == source["tree"],
            "Canonical GitHub commit/tree differs from the provenance")
    tree = fetch(f"{prefix}/trees/{source['tree']}?recursive=1", "github")
    require(tree.get("sha") == source["tree"] and not tree.get("truncated", True), "Canonical source tree is incomplete")
    require(not any(entry.get("type") == "commit" for entry in tree.get("tree", [])), "Submodule provenance has not been established")
    canonical = sorted((entry["path"], entry["mode"], entry["sha"]) for entry in tree["tree"] if entry["type"] == "blob")
    inventory = json.loads(contained_file(proof_root, record["source_manifest"]).read_text(encoding="utf-8"))
    reported = sorted((entry["path"], entry["mode"], entry["git_blob"]) for entry in inventory)
    require(bool(canonical) and canonical == reported, "Provenance does not enumerate the actual complete GitHub tree")


def download_archive(url: str, provider: str, target: Path) -> None:
    require(url.startswith("https://api.github.com/repos/") if provider == "github" else url.startswith("https://gitlab.com/api/v4/projects/"),
            "Untrusted provider artifact endpoint")
    opener = urllib.request.build_opener(SafeRedirect())
    try:
        with opener.open(urllib.request.Request(url, headers=api_headers(provider)), timeout=45) as response, target.open("wb") as output:
            count = 0
            while chunk := response.read(1024 * 1024):
                count += len(chunk)
                require(count <= 2_000_000_000, "Provider proof archive exceeds the reviewed two-gigabyte limit")
                output.write(chunk)
        require(count > 0, "Provider returned an empty proof archive")
    except urllib.error.URLError as error:
        raise GateError(f"Cannot download original {provider} proof; acceptance remains blocked") from error


def verify_archive_binding(archive: Path, local_record: Path, record: dict[str, Any], member: str) -> None:
    """Compare downloaded local evidence against its original CI ZIP without extracting."""
    member_path = PurePosixPath(member)
    require(not member_path.is_absolute() and ".." not in member_path.parts, "Invalid provider proof record path")
    with zipfile.ZipFile(archive) as original:
        names = original.namelist()
        require(len(names) == len(set(names)), "Provider archive has duplicate members")
        require(member in names, "The original provider artifact lacks the claimed provenance record")
        prefix = member_path.parent
        mappings = {member: local_record}
        references = [record["source_manifest"]] + [check["evidence"] for check in record["validation"]["checks"]] + [item["path"] for item in record["artifacts"]]
        if record.get("environment", {}).get("dependency_manifest"):
            references.append(record["environment"]["dependency_manifest"])
        for relative in references:
            local_file = contained_file(local_record.parent, relative)
            archive_name = (prefix / PurePosixPath(relative)).as_posix()
            require(archive_name in names, "Original provider artifact omits required evidence: " + relative)
            mappings[archive_name] = local_file
        for name, local_file in mappings.items():
            info = original.getinfo(name)
            require(info.file_size == local_file.stat().st_size, "Local evidence size differs from its original provider artifact: " + name)
            with original.open(info) as stored:
                digest = hashlib.file_digest(stored, "sha256").hexdigest()
            require(digest == file_sha256(local_file), "Local evidence was not produced by the claimed provider run: " + name)


def apk_payload(path: Path) -> dict[str, str]:
    """Signing blocks/ZIP alignment may change, but application bytes may not."""
    with zipfile.ZipFile(path) as package:
        names = package.namelist()
        require(len(names) == len(set(names)), "APK contains duplicate ZIP entries")
        result = {}
        for info in package.infolist():
            if info.is_dir():
                continue
            upper = info.filename.upper()
            signature_entry = upper == "META-INF/MANIFEST.MF" or re.fullmatch(r"META-INF/[^/]+\.(SF|RSA|DSA|EC)", upper) is not None
            if not signature_entry:
                with package.open(info) as member:
                    result[info.filename] = hashlib.file_digest(member, "sha256").hexdigest()
        require("AndroidManifest.xml" in result, "APK manifest is missing")
        return result


def verify_final_apk(path: Path | None, records: dict[str, dict[str, Any]], roots: dict[str, Path],
                     policy: dict[str, Any], signature_verifier: Callable[[Path, str], str] = verify_apk_signature) -> dict[str, Any] | None:
    required = policy.get("final_signed_apk_required") is True
    if path is None:
        require(not required, "The final owner-signed APK is still missing")
        return None
    require(required, "A final signed APK needs an explicit source/signing policy")
    provider = policy.get("final_apk_input_provider", "github")
    require(provider in records, "Unknown final APK input provider")
    matches = [artifact for artifact in records[provider]["artifacts"] if artifact["kind"] == "apk-unsigned"]
    require(len(matches) == 1, "Exactly one reviewed unsigned APK must feed final signing")
    unsigned = contained_file(roots[provider], matches[0]["path"])
    require(apk_payload(path) == apk_payload(unsigned), "Owner signing changed the actually tested APK application bytes")
    certificate = policy["expected_signing_certificate_sha256"]
    require(signature_verifier(path, certificate) == certificate, "Final APK does not use the owner signing identity")
    return {"kind": "apk", "path": path.name, "bytes": path.stat().st_size, "sha256": file_sha256(path),
            "source_commit": records[provider]["source"]["commit"], "signing_certificate_sha256": certificate,
            "unsigned_input_provider": provider, "unsigned_input_sha256": matches[0]["sha256"]}


def verify_provider_artifacts(github: dict[str, Any], gitlab: dict[str, Any], policy: dict[str, Any],
                              github_record: Path, gitlab_record: Path, receipts: dict[str, Any],
                              fetch: Callable[[str, str], Any] = api_get,
                              download: Callable[[str, str, Path], None] = download_archive) -> dict[str, Any]:
    run_id = github["environment"]["run_id"]
    artifact_name = policy.get("github_proof_artifact", "dual-platform-proof")
    artifacts = []
    for page in range(1, 101):
        response = fetch(f"https://api.github.com/repos/{policy['repository']}/actions/runs/{run_id}/artifacts?per_page=100&page={page}", "github")
        batch = response.get("artifacts", [])
        artifacts.extend(batch)
        if len(batch) < 100:
            break
    else:
        raise GateError("GitHub artifact pagination did not terminate")
    matches = [artifact for artifact in artifacts if artifact.get("name") == artifact_name and artifact.get("expired") is False]
    require(len(matches) == 1, "Exactly one unexpired original GitHub proof artifact is required")
    gh_artifact = matches[0]
    require(str(gh_artifact.get("id", "")).isdigit(), "Invalid original GitHub artifact ID")
    require(gh_artifact.get("workflow_run", {}).get("id") == int(run_id) and gh_artifact.get("workflow_run", {}).get("head_sha") == github["source"]["commit"],
            "GitHub proof artifact belongs to a different run or source")
    digest = gh_artifact.get("digest", "")
    require(isinstance(digest, str) and digest.startswith("sha256:") and HEX64.fullmatch(digest[7:]) is not None,
            "GitHub did not supply the proof archive digest")
    proof_job_name = policy.get("gitlab_proof_job", "native:acceptance-proof")
    gl_jobs = [job for job in receipts["gitlab_jobs"] if job.get("name") == proof_job_name]
    require(len(gl_jobs) == 1, "Exactly one independent GitLab acceptance-proof job is required")
    gl_job = gl_jobs[0]
    require(str(gl_job.get("id", "")) == str(gitlab["environment"]["job_id"]), "GitLab proof job ID differs from the provenance")
    require(gl_job.get("pipeline", {}).get("id") == int(gitlab["environment"]["run_id"]) and gl_job.get("commit", {}).get("id") == (gitlab["environment"].get("execution_commit") if policy.get("gitlab_source_transport") == "fresh-canonical-checkout" else gitlab["source"]["commit"]),
            "GitLab proof artifact belongs to a different pipeline or commit")
    with tempfile.TemporaryDirectory(prefix="game-dual-proof-") as temporary:
        root = Path(temporary)
        gh_archive = root / "github.zip"
        gl_archive = root / "gitlab.zip"
        download(f"https://api.github.com/repos/{policy['repository']}/actions/artifacts/{gh_artifact['id']}/zip", "github", gh_archive)
        require(file_sha256(gh_archive) == digest[7:], "Original GitHub proof ZIP differs from its provider digest")
        download(f"https://gitlab.com/api/v4/projects/{gitlab['environment']['project_id']}/jobs/{gl_job['id']}/artifacts", "gitlab", gl_archive)
        verify_archive_binding(gh_archive, github_record, github, policy.get("github_proof_record", "provenance.json"))
        verify_archive_binding(gl_archive, gitlab_record, gitlab, policy.get("gitlab_proof_record", "dual-proof/provenance.json"))
        return {"github": {"id": gh_artifact["id"], "sha256": file_sha256(gh_archive)},
                "gitlab": {"job_id": gl_job["id"], "sha256": file_sha256(gl_archive)}}


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    snapshot = commands.add_parser("snapshot", help="Hash a clean complete source checkout before any import")
    snapshot.add_argument("--policy", type=Path, required=True)
    snapshot.add_argument("--repository-root", type=Path, default=Path.cwd())
    snapshot.add_argument("--output-directory", type=Path, required=True)
    verify = commands.add_parser("verify", help="Verify both complete evidence bundles and their live provider runs")
    verify.add_argument("--policy", type=Path, required=True)
    verify.add_argument("--github", type=Path, required=True)
    verify.add_argument("--gitlab", type=Path, required=True)
    verify.add_argument("--output", type=Path, required=True)
    verify.add_argument("--final-apk", type=Path, help="Owner-signed APK; signing identity never needs to leave the protected signing provider")
    check = commands.add_parser("check-policy", help="Validate policy structure; this never grants release acceptance")
    check.add_argument("--policy", type=Path, required=True)
    args = parser.parse_args(argv)
    try:
        if args.command == "verify":
            # A failed repeated verification must not leave an old green output.
            args.output.parent.mkdir(parents=True, exist_ok=True)
            args.output.write_text(json.dumps({"schema": ACCEPTANCE_SCHEMA, "status": "blocked", "reason": "verification_not_completed"}, indent=2) + "\n", encoding="utf-8")
        policy = read_json(args.policy)
        validate_policy(policy)
        if args.command == "check-policy":
            print("Policy structure valid; no runtime or release acceptance was granted.")
            return 0
        if args.command == "snapshot":
            source, entries = collect_source(args.repository_root, policy)
            args.output_directory.mkdir(parents=True, exist_ok=True)
            (args.output_directory / "source.json").write_text(json.dumps(source, indent=2) + "\n", encoding="utf-8")
            (args.output_directory / "source-files.json").write_text(json.dumps(entries, indent=2) + "\n", encoding="utf-8")
            print(json.dumps(source))
            return 0
        github = validate_record(read_json(args.github), args.github.parent, policy, "github")
        gitlab = validate_record(read_json(args.gitlab), args.gitlab.parent, policy, "gitlab")
        result = validate_pair(github, gitlab, policy)
        receipts = verify_remote_runs(github, gitlab, policy)
        verify_source_tree(github, args.github.parent, policy)
        result["provider_artifacts"] = verify_provider_artifacts(github, gitlab, policy, args.github, args.gitlab, receipts)
        final_apk = verify_final_apk(args.final_apk, {"github": github, "gitlab": gitlab},
                                     {"github": args.github.parent, "gitlab": args.gitlab.parent}, policy)
        if final_apk is not None:
            result["final_apk"] = final_apk
            result["artifacts"] = [*result["artifacts"], final_apk]
        result["provider_status_verified"] = True
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_text(json.dumps(result, indent=2) + "\n", encoding="utf-8")
        print("Dual-platform acceptance passed for " + result["source"]["commit"])
        return 0
    except (GateError, OSError, subprocess.SubprocessError, json.JSONDecodeError, zipfile.BadZipFile, KeyError, TypeError) as error:
        print("DUAL-PLATFORM ACCEPTANCE BLOCKED: " + str(error), file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
