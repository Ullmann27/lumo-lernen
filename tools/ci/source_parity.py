#!/usr/bin/env python3
"""Read-only source identity and materialized-input checks for two CI providers.

Metadata records are deliberately not build, asset, signing or device acceptance.
The expected commit is resolved on the configured public GitHub repository; no
Git push, project setting or credential changes are performed.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import stat
import subprocess
import sys
import urllib.error
import urllib.request

SHA1 = re.compile(r"[0-9a-f]{40}\Z")
SHA256 = re.compile(r"[0-9a-f]{64}\Z")
REPOSITORY = re.compile(r"[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+\Z")
LFS_HEADER = b"version https://git-lfs.github.com/spec/v1\n"


class ProvenanceError(ValueError):
    """A source or input contract is not satisfied."""


def require(condition: bool, message: str) -> None:
    if not condition:
        raise ProvenanceError(message)


def safe_relative(value: str) -> str:
    require(isinstance(value, str) and bool(value), "Empty or non-string path")
    path = PurePosixPath(value)
    require(not path.is_absolute() and "\\" not in value and "\0" not in value,
            "Unsafe relative path")
    require(bool(path.parts) and value == path.as_posix() and all(p not in ("", ".", "..") for p in path.parts),
            "Non-canonical relative path")
    return value


def git(repo: Path, *arguments: str) -> bytes:
    result = subprocess.run(
        ["git", "-C", str(repo), *arguments],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=False,
        env={**os.environ, "GIT_TERMINAL_PROMPT": "0", "GIT_NO_LAZY_FETCH": "1"},
        timeout=120,
    )
    require(result.returncode == 0, "Git operation failed: " + arguments[0])
    return result.stdout


def source_identity(repo: Path, expected_sha: str, expected_tree: str) -> dict:
    require(bool(SHA1.fullmatch(expected_sha)), "Expected commit must be a full SHA-1")
    require(bool(SHA1.fullmatch(expected_tree)), "Expected tree must be a full SHA-1")
    commit = git(repo, "rev-parse", "--verify", "HEAD^{commit}").decode().strip()
    tree = git(repo, "rev-parse", "--verify", "HEAD^{tree}").decode().strip()
    require(commit == expected_sha, "Checkout commit differs from the expected GitHub commit")
    require(tree == expected_tree, "Checkout tree differs from the expected GitHub tree")
    require(not git(repo, "diff", "--name-only", "HEAD", "--"), "Tracked source has local changes")
    raw = git(repo, "ls-tree", "-r", "-z", "--full-tree", "HEAD")
    entries = []
    for item in raw.split(b"\0"):
        if not item:
            continue
        metadata, encoded_path = item.split(b"\t", 1)
        mode, kind, oid = metadata.decode("ascii").split()
        path = safe_relative(encoded_path.decode("utf-8", errors="strict"))
        require(kind in ("blob", "commit") and bool(SHA1.fullmatch(oid)),
                "Unsupported Git tree entry")
        require(mode in ("100644", "100755", "120000", "160000"),
                "Unsupported Git entry mode")
        require((kind == "commit") == (mode == "160000"), "Gitlink type/mode mismatch")
        entries.append({"path": path, "mode": mode, "type": kind, "oid": oid})
    require(bool(entries), "Empty source tree")
    return {"commit": commit, "tree": tree,
            "tree_entries_sha256": hashlib.sha256(raw).hexdigest(),
            "entry_count": len(entries), "entries": entries}


def github_tree(repository: str, expected_sha: str) -> str:
    require(bool(REPOSITORY.fullmatch(repository)), "Invalid GitHub repository identity")
    require(bool(SHA1.fullmatch(expected_sha)), "GitHub lookup requires an exact commit")
    url = f"https://api.github.com/repos/{repository}/git/commits/{expected_sha}"
    request = urllib.request.Request(
        url, headers={"Accept": "application/vnd.github+json",
                      "User-Agent": "dual-platform-source-provenance/1",
                      "X-GitHub-Api-Version": "2022-11-28"},
    )
    try:
        with urllib.request.urlopen(request, timeout=45) as response:
            require(response.status == 200, "GitHub did not return the expected commit")
            data = json.loads(response.read(1_000_001))
    except (OSError, urllib.error.URLError, json.JSONDecodeError) as error:
        raise ProvenanceError("GitHub commit lookup unavailable: " + type(error).__name__) from None
    require(data.get("sha") == expected_sha, "GitHub returned a different commit")
    tree = data.get("tree", {}).get("sha", "")
    require(bool(SHA1.fullmatch(tree)), "GitHub returned an invalid source tree")
    return tree


def file_digest(path: Path) -> tuple[int, str]:
    digest = hashlib.sha256()
    size = 0
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            size += len(chunk)
            digest.update(chunk)
    return size, digest.hexdigest()


def contained_file(repo: Path, relative: str) -> Path:
    path = repo / safe_relative(relative)
    root = repo.resolve()
    require(path.resolve().is_relative_to(root), "Input escapes the source checkout")
    require(path.is_file() and not path.is_symlink(), "Required input is not a regular file: " + relative)
    return path


def inspect_materialized(repo: Path, identity: dict, prefix: str = "") -> dict:
    lfs = []
    submodules = []
    for entry in identity["entries"]:
        relative = entry["path"]
        path = repo / relative
        require(path.parent.resolve().is_relative_to(repo.resolve()),
                "Tracked path escapes the source checkout")
        if entry["type"] == "commit":
            require(path.is_dir() and (path / ".git").exists(),
                    "Submodule is not initialized: " + prefix + relative)
            child_tree = git(path, "rev-parse", "--verify", "HEAD^{tree}").decode().strip()
            child = source_identity(path, entry["oid"], child_tree)
            result = inspect_materialized(path, child, prefix + relative + "/")
            submodules.append({"path": prefix + relative, "commit": child["commit"],
                               "tree": child["tree"], "tree_entries_sha256": child["tree_entries_sha256"]})
            submodules.extend(result["submodules"])
            lfs.extend(result["lfs"])
            continue
        require(path.exists() or path.is_symlink(), "Tracked file is missing: " + prefix + relative)
        if entry["mode"] == "120000":
            require(path.is_symlink(), "Tracked symlink was replaced: " + prefix + relative)
            require(path.exists() and path.resolve().is_relative_to(repo.resolve()),
                    "Tracked symlink is unresolved or escapes the source checkout")
            data = os.fsencode(os.readlink(path))
        else:
            require(path.is_file() and not path.is_symlink(),
                    "Tracked file type changed: " + prefix + relative)
            info = path.stat()
            executable = bool(info.st_mode & stat.S_IXUSR)
            require(executable == (entry["mode"] == "100755"),
                    "Tracked executable mode changed: " + prefix + relative)
            data = None
            size = int(git(repo, "cat-file", "-s", entry["oid"]))
            if size <= 1024:
                blob = git(repo, "cat-file", "blob", entry["oid"])
                if blob.startswith(LFS_HEADER):
                    lines = blob.decode("ascii").splitlines()
                    oids = [line[11:] for line in lines if line.startswith("oid sha256:")]
                    sizes = [line[5:] for line in lines if line.startswith("size ")]
                    require(len(oids) == 1 and bool(SHA256.fullmatch(oids[0]))
                            and len(sizes) == 1 and sizes[0].isdigit(), "Malformed LFS pointer")
                    observed_size, observed_digest = file_digest(path)
                    require(observed_size == int(sizes[0]) and observed_digest == oids[0],
                            "LFS payload is absent or differs: " + prefix + relative)
                    lfs.append({"path": prefix + relative, "bytes": observed_size,
                                "sha256": observed_digest})
                    continue
            # Git hashes are streamed so large game models need no in-memory copy.
            actual = git(repo, "hash-object", "--no-filters", "--", relative).decode().strip()
            require(actual == entry["oid"], "Materialized Git blob differs: " + prefix + relative)
            continue
        actual = hashlib.sha1(b"blob " + str(len(data)).encode() + b"\0" + data).hexdigest()
        require(actual == entry["oid"], "Tracked symlink differs: " + prefix + relative)
    return {"lfs": sorted(lfs, key=lambda item: item["path"]),
            "submodules": sorted(submodules, key=lambda item: item["path"])}


def verify_resources(repo: Path, manifest: dict, identity: dict) -> list[dict]:
    require(manifest.get("schema_version") == 1, "Unsupported resource manifest schema")
    require(manifest.get("source_commit") == identity["commit"]
            and manifest.get("source_tree") == identity["tree"],
            "Resource evidence belongs to a different source revision")
    require(manifest.get("coverage") == "all_build_required_external_inputs",
            "Resource evidence has no complete-input coverage declaration")
    entries = manifest.get("files")
    require(isinstance(entries, list), "Resource manifest requires a files list")
    if not entries:
        require(manifest.get("no_external_inputs") is True,
                "Empty resource manifest needs an explicit no-external-inputs declaration")
    seen = set()
    result = []
    for entry in entries:
        require(isinstance(entry, dict), "Invalid resource entry")
        relative = safe_relative(entry.get("path"))
        require(relative not in seen, "Duplicate resource path")
        seen.add(relative)
        expected_size = entry.get("bytes")
        expected_hash = entry.get("sha256", "")
        require(type(expected_size) is int and expected_size >= 0
                and isinstance(expected_hash, str) and bool(SHA256.fullmatch(expected_hash)),
                "Resource size/hash is invalid")
        actual_size, actual_hash = file_digest(contained_file(repo, relative))
        require((actual_size, actual_hash) == (expected_size, expected_hash),
                "Resource bytes differ: " + relative)
        result.append({"path": relative, "bytes": actual_size, "sha256": actual_hash})
    return sorted(result, key=lambda entry: entry["path"])


def compare_records(left: dict, right: dict, *, require_inputs: bool) -> None:
    require(left.get("schema_version") == right.get("schema_version") == 1,
            "Provenance record schema mismatch")
    require({left.get("provider"), right.get("provider")} == {"github", "gitlab"},
            "Comparison requires one record from each provider")
    for record in (left, right):
        require(record.get("github_checked") is True, "GitHub identity was not independently resolved")
        require(isinstance(record.get("run_id"), str) and record["run_id"].isdigit()
                and int(record["run_id"]) > 0, "CI run provenance is absent")
        for field in ("source_commit", "source_tree"):
            require(isinstance(record.get(field), str) and bool(SHA1.fullmatch(record[field])),
                    "Source identity is absent or invalid")
        require(isinstance(record.get("tree_entries_sha256"), str)
                and bool(SHA256.fullmatch(record["tree_entries_sha256"])), "Source inventory hash is absent")
        require(type(record.get("entry_count")) is int and record["entry_count"] > 0,
                "Source entry count is invalid")
        require(isinstance(record.get("github_repository"), str)
                and bool(REPOSITORY.fullmatch(record["github_repository"])), "Source repository is absent")
        require(type(record.get("gitlab_project_id")) is int and record["gitlab_project_id"] > 0
                and isinstance(record.get("gitlab_project_path"), str)
                and bool(REPOSITORY.fullmatch(record["gitlab_project_path"])), "GitLab identity is absent")
        url = (f"https://github.com/{record['github_repository']}/actions/runs/{record['run_id']}"
               if record["provider"] == "github" else
               f"https://gitlab.com/{record['gitlab_project_path']}/-/pipelines/{record['run_id']}")
        require(record.get("run_url") == url, "CI URL does not match the recorded run")
        require(isinstance(record.get("dependency_inputs"), list), "Dependency records are absent")
    for field in ("github_repository", "gitlab_project_id", "gitlab_project_path", "source_commit", "source_tree",
                  "tree_entries_sha256", "entry_count", "dependency_inputs"):
        require(left.get(field) == right.get(field), "Cross-platform provenance differs: " + field)
    if require_inputs:
        require(left.get("scope") == right.get("scope") == "materialized_build_inputs",
                "Metadata-only records cannot satisfy build-input acceptance")
        for field in ("lfs", "submodules", "resources"):
            require(isinstance(left.get(field), list) and isinstance(right.get(field), list),
                    "Missing materialized input evidence: " + field)
            require(left[field] == right[field], "Cross-platform input bytes differ: " + field)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", type=Path, default=Path("."))
    parser.add_argument("--config", type=Path, default=Path("config/dual-platform.json"))
    parser.add_argument("--expected-sha", required=True)
    parser.add_argument("--expected-tree")
    parser.add_argument("--verify-github", action="store_true")
    parser.add_argument("--metadata-only", action="store_true")
    parser.add_argument("--resources", type=Path)
    parser.add_argument("--provider", choices=("github", "gitlab"), required=True)
    parser.add_argument("--run-id", required=True)
    parser.add_argument("--run-url", required=True)
    parser.add_argument("--compare", type=Path)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    repo = args.repo.resolve()
    config_path = args.config if args.config.is_absolute() else repo / args.config
    config = json.loads(config_path.read_text())
    require(config.get("schema_version") == 1, "Unsupported repository mapping")
    repository = config.get("github_repository", "")
    require(bool(REPOSITORY.fullmatch(repository)), "Invalid canonical repository mapping")
    require(type(config.get("gitlab_project_id")) is int and config["gitlab_project_id"] > 0,
            "Missing GitLab project identity")
    require(isinstance(config.get("gitlab_project_path"), str)
            and bool(REPOSITORY.fullmatch(config["gitlab_project_path"])), "Invalid GitLab project path")
    require(args.run_id.isdigit() and int(args.run_id) > 0, "CI run ID must be a positive integer")
    if args.provider == "github":
        require(os.environ.get("GITHUB_REPOSITORY", repository) == repository,
                "CI is running on a different GitHub repository")
        require(args.run_url == f"https://github.com/{repository}/actions/runs/{args.run_id}",
                "Unexpected GitHub run URL")
    else:
        require(os.environ.get("CI_PROJECT_ID", str(config["gitlab_project_id"]))
                == str(config["gitlab_project_id"]), "CI is running on a different GitLab project")
        require(args.run_url == "https://gitlab.com/" + config["gitlab_project_path"] + "/-/pipelines/" + args.run_id,
                "Unexpected GitLab run URL")
    expected_tree = args.expected_tree
    if args.verify_github:
        observed = github_tree(repository, args.expected_sha)
        require(expected_tree is None or expected_tree == observed,
                "Supplied tree differs from independent GitHub lookup")
        expected_tree = observed
    require(expected_tree is not None, "Supply --expected-tree or --verify-github")
    identity = source_identity(repo, args.expected_sha, expected_tree)
    tracked = {entry["path"]: entry for entry in identity["entries"]}
    dependency_inputs = []
    dependency_paths = config.get("tracked_dependency_inputs")
    require(isinstance(dependency_paths, list) and len(dependency_paths) == len(set(dependency_paths)),
            "Repository mapping needs a unique dependency-input list")
    for relative in dependency_paths:
        relative = safe_relative(relative)
        require(relative in tracked and tracked[relative]["type"] == "blob",
                "Required dependency input is not tracked: " + relative)
        blob = git(repo, "cat-file", "blob", tracked[relative]["oid"])
        dependency_inputs.append({"path": relative, "git_blob": tracked[relative]["oid"],
                                  "bytes": len(blob), "sha256": hashlib.sha256(blob).hexdigest()})
    record = {
        "schema_version": 1,
        "scope": "git_source_metadata" if args.metadata_only else "materialized_build_inputs",
        "provider": args.provider, "run_id": args.run_id, "run_url": args.run_url,
        "github_repository": repository, "gitlab_project_id": config["gitlab_project_id"],
        "gitlab_project_path": config["gitlab_project_path"],
        "github_checked": args.verify_github,
        "source_commit": identity["commit"], "source_tree": identity["tree"],
        "tree_entries_sha256": identity["tree_entries_sha256"],
        "entry_count": identity["entry_count"],
        "dependency_inputs": sorted(dependency_inputs, key=lambda item: item["path"]),
        "game_tests_accepted": False, "apk_accepted": False,
    }
    if not args.metadata_only:
        require(args.resources is not None, "Full input verification requires --resources")
        record.update(inspect_materialized(repo, identity))
        record["resources"] = verify_resources(repo, json.loads(args.resources.read_text()), identity)
    if args.compare:
        compare_records(json.loads(args.compare.read_text()), record, require_inputs=not args.metadata_only)
        record["cross_platform_inputs_equal"] = not args.metadata_only
        record["cross_platform_source_equal"] = True
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(record, indent=2, sort_keys=True) + "\n")
    print("SOURCE_PROVENANCE_PASS", record["scope"], identity["commit"], identity["tree"])
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (ProvenanceError, OSError, UnicodeError, json.JSONDecodeError, subprocess.TimeoutExpired) as error:
        print("SOURCE_PROVENANCE_FAIL", str(error), file=sys.stderr)
        raise SystemExit(1)

