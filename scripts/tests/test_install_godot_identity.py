"""Verify actual engine bytes and reject broken download/extraction identities.

The optional LUMO_GODOT_TEST_BINARY and LUMO_GODOT_TEST_ARCHIVE inputs name
already available official files. Tests never download or extract a real SDK.
"""
from __future__ import annotations

import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[2]
SCRIPT = ROOT / "scripts/install_godot_for_build.sh"
ENGINE = json.loads((ROOT / "ci/dual-platform-policy.json").read_text())["engine"]


def executable(path: Path, body: str) -> None:
    path.write_text("#!/bin/sh\nset -eu\n" + body, encoding="utf-8")
    path.chmod(0o755)


class InstallGodotIdentityTests(unittest.TestCase):
    def setUp(self) -> None:
        temporary = tempfile.TemporaryDirectory(prefix="lumo-godot-identity-")
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
        self.bin = self.root / "bin"
        self.bin.mkdir()
        self.environment = dict(os.environ, PATH=str(self.bin),
                                RUNNER_TEMP=str(self.root / "runner"),
                                GITHUB_PATH=str(self.root / "github-path"))
        # Only these known tools are visible; a system Godot cannot select the
        # existing-engine branch during a simulated download test.
        for name in ("mkdir", "sha256sum", "rm", "ln", "chmod"):
            tool = shutil.which(name)
            self.assertIsNotNone(tool, "Required test utility is missing: " + name)
            (self.bin / name).symlink_to(tool)
        executable(self.bin / "curl", "echo UNEXPECTED_DOWNLOAD >&2\nexit 99\n")

    def run_installer(self) -> subprocess.CompletedProcess[str]:
        return subprocess.run(["/bin/bash", str(SCRIPT)], env=self.environment,
                              capture_output=True, text=True, timeout=20, check=False)

    def assert_not_advertised(self) -> None:
        self.assertFalse((self.root / "github-path").exists())

    def test_existing_official_binary_is_reused_without_installing(self) -> None:
        selected = os.environ.get("LUMO_GODOT_TEST_BINARY")
        if not selected:
            self.skipTest("Set LUMO_GODOT_TEST_BINARY to an existing official engine")
        binary = Path(selected).resolve(strict=True)
        with binary.open("rb") as incoming:
            before = hashlib.file_digest(incoming, "sha256").hexdigest()
        self.assertEqual(before, ENGINE["binary_sha256"], "The supplied engine is not the policy binary")
        original = binary.stat()
        (self.bin / "godot").symlink_to(binary)
        result = self.run_installer()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout.strip(), ENGINE["version"])
        self.assertNotIn("UNEXPECTED_DOWNLOAD", result.stderr)
        self.assertFalse((self.root / "runner").exists())
        self.assert_not_advertised()
        self.assertEqual(binary.stat().st_size, original.st_size)
        self.assertEqual(binary.stat().st_mtime_ns, original.st_mtime_ns)
        with binary.open("rb") as incoming:
            self.assertEqual(hashlib.file_digest(incoming, "sha256").hexdigest(), before)

    def test_checksum_command_failure_cannot_authorize_an_engine(self) -> None:
        executable(self.bin / "godot", "printf '%s\\n' '" + ENGINE["version"] + "'\n")
        (self.bin / "sha256sum").unlink()
        executable(self.bin / "sha256sum", "echo CHECKSUM_TOOL_FAILED >&2\nexit 23\n")
        result = self.run_installer()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("CHECKSUM_TOOL_FAILED", result.stderr)
        self.assertIn("binary SHA-256", result.stderr)
        self.assertNotIn("UNEXPECTED_DOWNLOAD", result.stderr)
        self.assert_not_advertised()

    def test_wrong_archive_is_rejected_before_extraction(self) -> None:
        executable(self.bin / "curl", """while [ "$#" -gt 0 ]; do
  if [ "$1" = -o ]; then
    shift
    printf '%s' 'different archive bytes' > "$1"
    exit 0
  fi
  shift
done
exit 98
""")
        executable(self.bin / "unzip", "echo UNEXPECTED_EXTRACTION >&2\nexit 99\n")
        result = self.run_installer()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("download does not match the pinned SHA-256", result.stderr)
        self.assertNotIn("UNEXPECTED_EXTRACTION", result.stderr)
        self.assertFalse((self.root / "runner/lumo-godot-engine-4.6.3/engine.zip").exists())
        self.assert_not_advertised()

    def test_valid_archive_does_not_authorize_different_extracted_binary(self) -> None:
        selected = os.environ.get("LUMO_GODOT_TEST_ARCHIVE")
        if not selected:
            self.skipTest("Set LUMO_GODOT_TEST_ARCHIVE to an existing official ZIP")
        archive = Path(selected).resolve(strict=True)
        self.assertTrue(archive.is_file())
        self.environment["LUMO_GODOT_TEST_ARCHIVE"] = str(archive)
        executable(self.bin / "curl", """while [ "$#" -gt 0 ]; do
  if [ "$1" = -o ]; then
    shift
    ln -s "$LUMO_GODOT_TEST_ARCHIVE" "$1"
    exit 0
  fi
  shift
done
exit 98
""")
        # The genuine archive is checked by the genuine sha256sum utility.
        # Simulate an extraction error without copying its large binary.
        executable(self.bin / "unzip", """while [ "$#" -gt 0 ]; do
  if [ "$1" = -d ]; then
    shift
    target="$1/Godot_v4.6.3-stable_linux.x86_64"
    printf '%s\\n' '#!/bin/sh' "printf '%s\\\\n' '""" + ENGINE["version"] + """'" > "$target"
    chmod 755 "$target"
    exit 0
  fi
  shift
done
exit 98
""")
        result = self.run_installer()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("binary SHA-256", result.stderr)
        self.assert_not_advertised()
        self.assertFalse((self.root / "runner/lumo-godot-engine-4.6.3/godot").exists())


if __name__ == "__main__":
    unittest.main()
