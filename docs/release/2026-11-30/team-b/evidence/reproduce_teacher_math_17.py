#!/usr/bin/env python3
"""Run the identical original 17-case probe against isolated before/after trees.

Uses only Python's standard library, Git and the supplied Dart SDK executable.
No checkout/reset, Flutter, package resolution or product-file edit is performed.
The output directory must be new, so earlier evidence cannot be overwritten.
"""

import argparse
import hashlib
import json
from datetime import datetime, timezone
from pathlib import Path
import subprocess
import tempfile


BASELINE = "6ca8a0182dd932994e0e6cdadb49e6eb3df894e3"
BRAIN = "lib/core/lumo_brain.dart"
PROBE = "test/learning/local_teacher_math_17_probe.dart"
CURRENT_FILES = (
    BRAIN,
    "lib/domain/learning/local_teacher_math.dart",
    "lib/domain/learning/whole_arithmetic.dart",
)
HISTORICAL = ("teacher_math_before.log", "teacher_math_after.log")


def sha256(data):
    return hashlib.sha256(data).hexdigest()


def git(repo, *args):
    return subprocess.check_output(["git", "-C", str(repo), *args])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--dart", required=True, type=Path,
                        help="Path to the installed Dart SDK executable")
    parser.add_argument("--output-dir", required=True, type=Path,
                        help="New directory for logs and the source receipt")
    args = parser.parse_args()
    script = Path(__file__).resolve()
    repo = Path(git(script.parent, "rev-parse", "--show-toplevel").decode().strip())
    dart = args.dart.resolve(strict=True)
    output = args.output_dir.resolve()

    probe = (repo / PROBE).read_bytes()
    before = {BRAIN: git(repo, "show", f"{BASELINE}:{BRAIN}")}
    after = {path: (repo / path).read_bytes() for path in CURRENT_FILES}
    history = {name: sha256((script.parent / name).read_bytes())
               for name in HISTORICAL}
    version = subprocess.run([str(dart), "--version"], capture_output=True,
                             text=True, encoding="utf-8", check=True, timeout=30)
    receipt = {
        "created_utc": datetime.now(timezone.utc).isoformat(),
        "baseline_commit": BASELINE,
        "current_git_head": git(repo, "rev-parse", "HEAD").decode().strip(),
        "current_source_kind": "working-tree byte snapshot, not an assumed HEAD match",
        "dart_executable": str(dart),
        "dart_version": (version.stdout + version.stderr).strip(),
        "wrapper_sha256": sha256(script.read_bytes()),
        "probe": {"path": PROBE, "sha256": sha256(probe)},
        "historical_logs_sha256": history,
        "runs": {},
    }
    output.mkdir(parents=True, exist_ok=False)
    with tempfile.TemporaryDirectory(prefix="lumo-teacher-math-17-") as temp:
        for label, sources in (("before", before), ("after", after)):
            tree = Path(temp) / label
            for path, data in {**sources, PROBE: probe}.items():
                target = tree / path
                target.parent.mkdir(parents=True, exist_ok=True)
                target.write_bytes(data)
            run = subprocess.run([str(dart), str(tree / PROBE)], cwd=tree,
                                 capture_output=True, text=True, encoding="utf-8",
                                 timeout=30, check=False)
            (output / f"teacher_math_17_{label}.log").write_text(
                f"--- stdout ---\n{run.stdout}"
                f"--- stderr ---\n{run.stderr}\nexit_code={run.returncode}\n",
                encoding="utf-8")
            receipt["runs"][label] = {
                "source_sha256": {path: sha256(data) for path, data in sources.items()},
                "executed_probe_sha256": sha256((tree / PROBE).read_bytes()),
                "exit_code": run.returncode,
                "stdout": run.stdout,
                "stderr": run.stderr,
            }

    unchanged = all(sha256((script.parent / name).read_bytes()) == digest
                    for name, digest in history.items())
    receipt["historical_logs_unchanged"] = unchanged
    old, new = receipt["runs"]["before"], receipt["runs"]["after"]
    expected = (
        old["exit_code"] == 1
        and "17 checks, 12 failures." in old["stdout"]
        and new["exit_code"] == 0
        and "17 checks, 0 failures." in new["stdout"]
        and old["executed_probe_sha256"] == new["executed_probe_sha256"] == sha256(probe)
        and unchanged
    )
    receipt["expected_before_after_reproduced"] = expected
    (output / "receipt.json").write_text(
        json.dumps(receipt, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    lines = [f"{sha256(probe)}  probe/{PROBE}"]
    for label, sources in (("before", before), ("after", after)):
        lines.extend(f"{sha256(data)}  {label}/{path}" for path, data in sources.items())
    (output / "sources.sha256").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"Before: exit {old['exit_code']}; {old['stdout'].strip()}")
    print(f"After: exit {new['exit_code']}; {new['stdout'].strip()}")
    print(f"Identical probe SHA-256: {sha256(probe)}")
    print(f"Historical logs unchanged: {unchanged}")
    print(f"Receipt: {output / 'receipt.json'}")
    return 0 if expected else 1


if __name__ == "__main__":
    raise SystemExit(main())
