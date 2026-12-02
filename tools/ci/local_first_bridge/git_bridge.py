#!/usr/bin/env python3
"""Local-first Git checkpoint transfer, with explicit non-force replication.
No external Python dependencies. Git 2.31+; one repository and branch per invocation.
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


class BridgeError(RuntimeError):
    pass


def require(condition: bool, message: str) -> None:
    if not condition:
        raise BridgeError(message)


def git(repo: Path, *args: str, ok: tuple[int, ...] = (0,)) -> str:
    env = dict(os.environ, GIT_TERMINAL_PROMPT="0")
    # Do not echo remote URLs, credentials or arbitrary stderr into receipts.
    result = subprocess.run(["git", "-C", str(repo), *args], env=env,
                            stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                            text=True, encoding="utf-8", errors="replace")
    if result.returncode not in ok:
        raise BridgeError(f"Git {args[0]} failed (exit {result.returncode}); inspect locally.")
    return result.stdout.strip()


def digest(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            h.update(block)
    return h.hexdigest()


def branch_ref(repo: Path, branch: str) -> str:
    require(bool(re.fullmatch(r"(?:integration|candidate|feature|fix|handoff|transfer)/[A-Za-z0-9][A-Za-z0-9._/-]*", branch)),
            "Use an explicit non-main development branch (integration/, candidate/, feature/, fix/, handoff/ or transfer/).")
    ref = "refs/heads/" + branch
    git(repo, "check-ref-format", ref)
    return ref


def sha_ok(value: object, fmt: str) -> bool:
    return isinstance(value, str) and fmt in ("sha1", "sha256") and bool(re.fullmatch(r"[0-9a-f]{%d}" % (40 if fmt == "sha1" else 64), value))


def snapshot(repo: Path, branch: str) -> tuple[str, str, str, str]:
    ref = branch_ref(repo, branch)
    require(git(repo, "rev-parse", "--is-shallow-repository") == "false", "Shallow checkout: fetch history first.")
    require(git(repo, "symbolic-ref", "HEAD") == ref, "Checkout the specified branch first in a dedicated worktree.")
    require(not git(repo, "status", "--porcelain", "--untracked-files=normal"), "Commit or separately safeguard all changes first; working tree must be clean.")
    tip = git(repo, "rev-parse", "--verify", ref + "^{commit}")
    tree = git(repo, "rev-parse", tip + "^{tree}")
    fmt = git(repo, "rev-parse", "--show-object-format")
    require(sha_ok(tip, fmt) and sha_ok(tree, fmt), "Unsupported object format.")
    return ref, tip, tree, fmt


def is_ancestor(repo: Path, older: str, newer: str) -> bool:
    result = subprocess.run(["git", "-C", str(repo), "merge-base", "--is-ancestor", older, newer],
                            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    require(result.returncode in (0, 1), "Cannot verify ancestry; obtain complete history.")
    return result.returncode == 0


def export(repo: Path, branch: str, out: Path, base: str | None) -> dict:
    ref, tip, tree, fmt = snapshot(repo, branch)
    if base is not None:
        require(sha_ok(base, fmt) and base != tip, "Incremental base must be an exact, different commit hash.")
        require(is_ancestor(repo, base, tip), "Incremental base must be an ancestor.")
    root = Path(git(repo, "rev-parse", "--show-toplevel")).resolve()
    require(not out.resolve().is_relative_to(root), "Export outside the checkout; keep source and handoff separate.")
    # Use a new directory so prior good checkpoints cannot be overwritten.
    out.mkdir(parents=True, exist_ok=False)
    bundle = out / "source.bundle"
    revisions = [ref] if base is None else [ref, "^" + base]
    git(repo, "bundle", "create", str(bundle), *revisions)
    require(git(repo, "bundle", "list-heads", str(bundle)) == f"{tip} {ref}", "Bundle head changed or unexpected refs included.")
    git(repo, "bundle", "verify", str(bundle))
    require(snapshot(repo, branch) == (ref, tip, tree, fmt), "Source changed during export.")
    m = {"schema": "local-first-git/v1", "ref": ref, "commit": tip, "tree": tree,
         "object_format": fmt, "base": base, "bundle": "source.bundle", "bytes": bundle.stat().st_size,
         "sha256": digest(bundle), "scope": "Git objects only; not LFS payloads, untracked assets, toolchains, or APK evidence"}
    (out / "manifest.json").write_text(json.dumps(m, indent=2) + "\n", encoding="utf-8")
    return m


def checked_manifest(repo: Path, folder: Path) -> dict:
    m = json.loads((folder / "manifest.json").read_text(encoding="utf-8"))
    require(isinstance(m, dict) and m.get("schema") == "local-first-git/v1", "Unsupported manifest.")
    fmt = git(repo, "rev-parse", "--show-object-format")
    require(m.get("object_format") == fmt and sha_ok(m.get("commit"), fmt) and sha_ok(m.get("tree"), fmt), "Invalid source identity or object format.")
    require(m.get("base") is None or sha_ok(m.get("base"), fmt), "Invalid base identity.")
    ref = m.get("ref")
    require(isinstance(ref, str) and ref.startswith("refs/heads/"), "Invalid bundle ref.")
    require(branch_ref(repo, ref.removeprefix("refs/heads/")) == ref, "Invalid source branch.")
    require(m.get("bundle") == "source.bundle", "Unexpected bundle path.")
    bundle = folder / "source.bundle"
    require(bundle.is_file() and not bundle.is_symlink() and bundle.stat().st_size == m.get("bytes") and digest(bundle) == m.get("sha256"), "Bundle size/hash mismatch.")
    require(git(repo, "bundle", "list-heads", str(bundle)) == f"{m['commit']} {ref}", "Bundle head does not match manifest.")
    git(repo, "bundle", "verify", str(bundle))
    return m


def import_bundle(repo: Path, folder: Path, target: str) -> dict:
    ref = branch_ref(repo, target)
    require(target.startswith("transfer/"), "Import to a new transfer/ branch, then review and merge explicitly.")
    m = checked_manifest(repo, folder)
    require(not git(repo, "for-each-ref", "--format=%(refname)", ref), "Target already exists; choose a fresh transfer branch.")
    git(repo, "fetch", "--no-tags", "--no-write-fetch-head", str(folder / "source.bundle"), m["ref"])
    require(git(repo, "rev-parse", m["commit"] + "^{tree}") == m["tree"], "Fetched tree differs from manifest.")
    git(repo, "update-ref", ref, m["commit"], "0" * len(m["commit"]))
    require(git(repo, "rev-parse", ref) == m["commit"], "Imported branch verification failed.")
    return {"status": "imported_for_review", "branch": target, "commit": m["commit"], "tree": m["tree"]}


def remote_tip(repo: Path, remote: str, ref: str, fmt: str) -> str | None:
    value = git(repo, "ls-remote", "--refs", remote, ref)
    if not value:
        return None
    parts = value.split()
    require(len(parts) == 2 and parts[1] == ref and sha_ok(parts[0], fmt), "Unexpected remote ref response.")
    return parts[0]


def sync(repo: Path, branch: str, remotes: list[str], apply: bool) -> dict:
    ref, tip, tree, fmt = snapshot(repo, branch)
    require(branch.startswith("integration/"), "Only explicit integration/ branches can be replicated by this helper.")
    available = git(repo, "remote").splitlines()
    require(len(remotes) == 2 and len(set(remotes)) == 2 and all(r in available and not r.startswith("-") for r in remotes), "Specify two distinct configured remote names, not URLs.")
    urls = []
    for r in remotes:
        require(bool(re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._-]*", r)), "Unsafe remote name.")
        fetch_urls = git(repo, "remote", "get-url", "--all", r).splitlines()
        push_urls = git(repo, "remote", "get-url", "--push", "--all", r).splitlines()
        require(len(fetch_urls) == 1 and fetch_urls == push_urls, f"{r}: ambiguous or different push destination; configure one matching URL.")
        urls.append(fetch_urls[0])
    require(len(set(urls)) == 2, "Remote destinations must be distinct.")
    before = {}
    for r in remotes:
        old = remote_tip(repo, r, ref, fmt)
        before[r] = old
        if old is not None and old != tip:
            git(repo, "fetch", "--no-tags", "--no-write-fetch-head", r, ref)
            require(remote_tip(repo, r, ref, fmt) == old, f"{r}: remote changed during preflight; retry.")
            require(is_ancestor(repo, old, tip), f"{r}: divergent/newer history; reconcile, never force-push.")
    if not apply:
        return {"status": "preflight_only", "commit": tip, "tree": tree, "remote_before": before}
    # There is no cross-provider atomic push. Record partial outcomes honestly.
    failure = None
    for r in remotes:
        try:
            require(snapshot(repo, branch) == (ref, tip, tree, fmt), "Local source changed; stop.")
            require(remote_tip(repo, r, ref, fmt) == before[r], f"{r}: ref changed; stop.")
            if before[r] != tip:
                git(repo, "-c", f"remote.{r}.mirror=false", "-c", "push.followTags=false", "-c", "push.recurseSubmodules=no", "push", "--no-follow-tags", "--recurse-submodules=no", "--porcelain", r, tip + ":" + ref)
        except BridgeError as exc:
            failure = str(exc)
            break
    after = {}
    for r in remotes:
        try:
            after[r] = remote_tip(repo, r, ref, fmt)
        except BridgeError:
            after[r] = "unverified"
    same = all(v == tip for v in after.values()) and snapshot(repo, branch) == (ref, tip, tree, fmt)
    return {"status": "identical" if same else "partial_or_blocked", "commit": tip, "tree": tree,
            "remote_before": before, "remote_after": after, "failure": failure}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", required=True, type=Path)
    sub = parser.add_subparsers(dest="action", required=True)
    exp = sub.add_parser("export"); exp.add_argument("--branch", required=True); exp.add_argument("--out", required=True, type=Path); exp.add_argument("--base")
    imp = sub.add_parser("import"); imp.add_argument("--folder", required=True, type=Path); imp.add_argument("--target", required=True)
    syn = sub.add_parser("sync"); syn.add_argument("--branch", required=True); syn.add_argument("--remotes", nargs=2, required=True); syn.add_argument("--apply", action="store_true")
    a = parser.parse_args()
    repo = a.repo.resolve()
    try:
        if a.action == "export":
            out = export(repo, a.branch, a.out.resolve(), a.base)
        elif a.action == "import":
            out = import_bundle(repo, a.folder.resolve(), a.target)
        else:
            out = sync(repo, a.branch, a.remotes, a.apply)
        print(json.dumps(out, indent=2))
        return 2 if out.get("status") == "partial_or_blocked" else 0
    except (BridgeError, OSError, ValueError, KeyError) as exc:
        print(f"BLOCKED: {exc}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
