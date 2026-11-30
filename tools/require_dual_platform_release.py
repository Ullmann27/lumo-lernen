#!/usr/bin/env python3
"""Block APK publication until both provider proofs and the actual bytes agree.

This is a publication precondition, not a build or signing service. Existing
owner approval, version, signing, Android-tour and release gates still apply.
Evidence directories must be supplied by the reviewed release preparation.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
from typing import Any, Callable


class ReleaseBlocked(ValueError):
    """Publication has no complete evidence bound to the current source."""


def require(condition: bool, message: str) -> None:
    if not condition:
        raise ReleaseBlocked(message)


def digest(path: Path) -> str:
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def regular_file(path: Path, label: str) -> Path:
    require(not path.is_symlink() and path.is_file(), f"Missing regular {label}: {path}")
    return path.resolve(strict=True)


def read_object(path: Path, label: str) -> dict[str, Any]:
    value = json.loads(regular_file(path, label).read_text(encoding="utf-8"))
    require(isinstance(value, dict), f"Invalid {label}: expected an object")
    return value


def current_source(root: Path) -> tuple[str, str]:
    def git(*arguments: str) -> str:
        return subprocess.check_output(
            ["git", "--no-replace-objects", "-C", str(root), *arguments],
            text=True, stderr=subprocess.PIPE,
        ).strip()

    commit, tree = git("rev-parse", "HEAD"), git("rev-parse", "HEAD^{tree}")
    required_paths = {
        "ci/dual-platform-policy.json", "tools/verify_dual_platform_provenance.py",
        "tools/require_dual_platform_release.py",
    }
    tracked = set(git("ls-files", "--error-unmatch", "--", *sorted(required_paths)).splitlines())
    require(tracked == required_paths, "Release policy and both verifiers must be committed source")
    require(not git("diff", "HEAD", "--name-only", "--no-ext-diff"),
            "Tracked release source differs from HEAD")
    return commit, tree


def require_release(
    root: Path,
    artifacts: list[Path],
    policy_path: Path,
    github_path: Path,
    gitlab_path: Path,
    source_commit: str | None = None,
    repository: str | None = None,
    runner: Callable[..., subprocess.CompletedProcess] = subprocess.run,
    source_reader: Callable[[Path], tuple[str, str]] = current_source,
) -> dict[str, Any]:
    """Run the live dual-provider verifier, then bind every supplied APK/PCK."""
    root = root.resolve(strict=True)
    gate = regular_file(root / "tools/verify_dual_platform_provenance.py", "dual-platform verifier")
    policy_path = regular_file(policy_path, "reviewed release policy")
    require(policy_path.is_relative_to(root), "Release policy must belong to this source checkout")
    require(policy_path == (root / "ci/dual-platform-policy.json").resolve(),
            "Release policy must use the committed canonical path")
    policy = read_object(policy_path, "release policy")
    expected_repository = repository or os.environ.get("GITHUB_REPOSITORY") or policy.get("repository")
    require(isinstance(expected_repository, str) and bool(expected_repository)
            and policy.get("repository") == expected_repository, "Release repository differs from the policy")
    github_path = regular_file(github_path, "GitHub evidence")
    gitlab_path = regular_file(gitlab_path, "GitLab evidence")
    commit, tree = source_reader(root)
    require(re.fullmatch(r"[0-9a-f]{40}", commit) is not None
            and re.fullmatch(r"[0-9a-f]{40}", tree) is not None, "Invalid checkout commit/tree")
    separate_signer = policy.get("release_checkout_mode") == "separate-signer"
    if separate_signer:
        require(isinstance(source_commit, str)
                and re.fullmatch(r"[0-9a-f]{40}", source_commit) is not None,
                "A separate signer needs the exact independently tested source commit")
    elif source_commit is not None:
        require(source_commit == commit, "Publication source does not equal the checked-out commit")
    expected_commit = source_commit or commit
    require(bool(artifacts), "At least one actual APK or PCK must be checked before publication")
    paths = [regular_file(path, "publication artifact") for path in artifacts]
    require(len(paths) == len(set(paths)), "A publication artifact was supplied twice")
    require(all(path.suffix.lower() in {".apk", ".pck"} for path in paths),
            "Only actual APK/PCK deliverables are accepted")
    require(all(path.stat().st_size > 0 for path in paths), "An empty artifact cannot be published")
    before = {path: (path.stat().st_size, digest(path)) for path in paths}
    # A fresh output directory makes it impossible to reuse a stale PASS file.
    with tempfile.TemporaryDirectory(prefix="dual-platform-release-") as temporary:
        output = Path(temporary) / "acceptance.json"
        command = [
            sys.executable, str(gate), "verify", "--policy", str(policy_path),
            "--github", str(github_path), "--gitlab", str(gitlab_path),
            "--output", str(output),
        ]
        if policy.get("final_signed_apk_required") is True:
            final_apks = [path for path in paths if path.suffix.lower() == ".apk"]
            require(len(final_apks) == 1, "Exactly one final signed APK must be bound to unsigned QA")
            command.extend(["--final-apk", str(final_apks[0])])
        completed = runner(command, cwd=root, check=False)
        require(completed.returncode == 0, "Independent GitHub/GitLab verification did not pass")
        acceptance = read_object(output, "fresh dual-platform acceptance")
    require(acceptance.get("schema") == "game.dual-ci-acceptance/v1"
            and acceptance.get("status") == "passed"
            and acceptance.get("provider_status_verified") is True,
            "The dual-platform verifier did not confirm live provider results")
    source = acceptance.get("source", {})
    require(isinstance(source, dict) and source.get("commit") == expected_commit
            and re.fullmatch(r"[0-9a-f]{40}", str(source.get("tree", ""))) is not None
            and (separate_signer or source.get("tree") == tree)
            and source.get("repository") == expected_repository,
            "Acceptance belongs to different source, tree or repository")
    rows = acceptance.get("artifacts", []) + acceptance.get("github_artifacts", [])
    require(isinstance(rows, list) and bool(rows), "Acceptance contains no bound artifact bytes")
    for path in paths:
        size, sha256 = before[path]
        require((path.stat().st_size, digest(path)) == (size, sha256),
                "Publication artifact changed during verification")
        kind = path.suffix.lower().removeprefix(".")
        matches = [row for row in rows if isinstance(row, dict)
                   and row.get("kind") == kind and row.get("source_commit") == expected_commit
                   and row.get("bytes") == size and row.get("sha256") == sha256]
        require(bool(matches), "Publication bytes are absent from the accepted provider artifacts: " + path.name)
        if kind == "apk":
            expected_signer = policy.get("expected_signing_certificate_sha256")
            require(isinstance(expected_signer, str)
                    and re.fullmatch(r"[0-9a-f]{64}", expected_signer) is not None
                    and all(row.get("signing_certificate_sha256") == expected_signer for row in matches),
                    "Publication APK lacks the accepted original signing identity")
    require(source_reader(root) == (commit, tree), "Source checkout changed during release verification")
    return acceptance


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--artifact", action="append", type=Path, required=True)
    parser.add_argument("--source-commit")
    parser.add_argument("--repository")
    arguments = parser.parse_args(argv)
    try:
        if not os.environ.get("GITHUB_TOKEN") and os.environ.get("GH_TOKEN"):
            os.environ["GITHUB_TOKEN"] = os.environ["GH_TOKEN"]
        root = Path(__file__).resolve().parents[1]
        github = os.environ.get("DUAL_PLATFORM_GITHUB_EVIDENCE")
        gitlab = os.environ.get("DUAL_PLATFORM_GITLAB_EVIDENCE")
        require(bool(github) and bool(gitlab),
                "Both DUAL_PLATFORM_GITHUB_EVIDENCE and DUAL_PLATFORM_GITLAB_EVIDENCE are required; no release was authorized")
        acceptance = require_release(root, arguments.artifact,
                                     root / "ci/dual-platform-policy.json",
                                     Path(github), Path(gitlab),
                                     arguments.source_commit, arguments.repository)
        print("Publication precondition passed for " + acceptance["source"]["commit"]
              + "; existing owner and delivery gates still apply.")
        return 0
    except (ReleaseBlocked, OSError, subprocess.SubprocessError, json.JSONDecodeError, TypeError) as error:
        print("PUBLICATION BLOCKED: " + str(error), file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
