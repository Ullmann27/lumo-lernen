"""Reject local Git interpretation overrides before claiming LUMO source identity.

Authentication configuration remains inherited. Alternate object stores are
allowed; a complete exported bundle still needs verification in an empty repo.
This module never changes refs, the index, configuration or working files.
"""
from __future__ import annotations

import os
from pathlib import Path
import re
import shlex
import subprocess
from typing import Mapping


class GitIdentityError(ValueError):
    pass


IDENTITY_ENVIRONMENT = frozenset({
    "GIT_DIR", "GIT_WORK_TREE", "GIT_COMMON_DIR", "GIT_INDEX_FILE",
    "GIT_OBJECT_DIRECTORY", "GIT_ALTERNATE_OBJECT_DIRECTORIES",
    "GIT_REPLACE_REF_BASE", "GIT_GRAFT_FILE", "GIT_SHALLOW_FILE",
    "GIT_NAMESPACE", "GIT_QUARANTINE_PATH", "GIT_PREFIX",
    "GIT_ATTR_SOURCE", "GIT_DEFAULT_HASH",
})
_AUTH_CONFIG = re.compile(
    r"(?:credential(?:\..+)?\.[^\s.]+|"
    r"http(?:\..+)?\.(?:extraheader|cookiefile|savecookies|proxy|proxyauthmethod|"
    r"sslcert|sslkey|sslcertpasswordprotected|sslverify|sslcainfo|sslcapath|"
    r"emptyauth|useragent)|core\.(?:askpass|sshcommand))\Z", re.IGNORECASE)


def check_environment(environment: Mapping[str, str] | None = None) -> None:
    """Do not silently redirect repository/index/object or history interpretation."""
    env = os.environ if environment is None else environment
    blocked = sorted(name for name in env
                     if name in IDENTITY_ENVIRONMENT or name.startswith("GIT_TEST_"))
    if blocked:
        # Names are sufficient; values may contain paths or credentials.
        raise GitIdentityError("Git identity environment overrides are forbidden: " + ", ".join(blocked))
    if "GIT_CONFIG_COUNT" in env:
        raw_count = env["GIT_CONFIG_COUNT"]
        if not re.fullmatch(r"[0-9]{1,4}", raw_count):
            raise GitIdentityError("Invalid GIT_CONFIG_COUNT; identity cannot be established.")
        for index in range(int(raw_count)):
            key_name = f"GIT_CONFIG_KEY_{index}"
            if not _AUTH_CONFIG.fullmatch(env.get(key_name, "")) or f"GIT_CONFIG_VALUE_{index}" not in env:
                raise GitIdentityError("Only authentication configuration may be injected through " + key_name)
    if "GIT_CONFIG_PARAMETERS" in env:
        try:
            entries = shlex.split(env["GIT_CONFIG_PARAMETERS"])
        except ValueError as error:
            raise GitIdentityError("Unparseable GIT_CONFIG_PARAMETERS; identity cannot be established.") from error
        if any("=" not in entry or not _AUTH_CONFIG.fullmatch(entry.split("=", 1)[0]) for entry in entries):
            raise GitIdentityError("Only authentication configuration may be injected through GIT_CONFIG_PARAMETERS.")


def _read(repo: Path, *args: str) -> str:
    check_environment()
    result = subprocess.run(["git", "-C", str(repo), *args],
                            env={**os.environ, "GIT_TERMINAL_PROMPT": "0"},
                            stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                            text=True, encoding="utf-8", timeout=30)
    if result.returncode:
        raise GitIdentityError("Cannot inspect Git identity metadata: " + args[0])
    return result.stdout.strip()


def check_repository(repo: Path) -> None:
    """Reject replace refs and grafts even when a Git option currently disables them."""
    check_environment()
    if _read(repo, "rev-parse", "--is-bare-repository") == "false":
        actual_root = Path(_read(repo, "rev-parse", "--show-toplevel")).resolve()
        if actual_root != repo.resolve():
            raise GitIdentityError("Git working-tree root differs from the explicitly selected repository.")
    if _read(repo, "for-each-ref", "--format=%(refname)", "refs/replace/"):
        raise GitIdentityError("Local refs/replace are forbidden for exact source identity.")
    grafts = Path(_read(repo, "rev-parse", "--git-path", "info/grafts"))
    if not grafts.is_absolute():
        grafts = repo / grafts
    if grafts.exists() or grafts.is_symlink():
        raise GitIdentityError("Local info/grafts is forbidden for complete source identity.")


def check_visible_index(repo: Path) -> None:
    """Reject assume-unchanged, skip-worktree and unresolved tracked entries."""
    check_environment()
    result = subprocess.run(["git", "-C", str(repo), "ls-files", "-v", "-z"],
                            env={**os.environ, "GIT_TERMINAL_PROMPT": "0"},
                            stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=30)
    if result.returncode or any(item and item[:1] != b"H" for item in result.stdout.split(b"\0")):
        raise GitIdentityError("Local index has hidden/skip-worktree entries; preserve actual work before exporting.")
