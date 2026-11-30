"""Run only the isolated pure-Dart catalog check, with exact source receipts."""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
import resource
import subprocess
import time


def digest(path: Path) -> dict:
    data = path.read_bytes()
    return {
        "bytes": len(data),
        "sha256": hashlib.sha256(data).hexdigest(),
        "git_blob": hashlib.sha1(
            b"blob " + str(len(data)).encode("ascii") + b"\0" + data
        ).hexdigest(),
    }


def verified_inputs(root: Path, manifest: dict) -> list[dict]:
    result = []
    for row in manifest["files"]:
        for side in ("base", "candidate"):
            path = root / side / row["path"]
            expected = row[side]
            actual = digest(path)
            if any(actual[key] != expected[key]
                   for key in ("bytes", "sha256", "git_blob")):
                raise ValueError(f"Changed {side} input: {row['path']}")
            result.append({"side": side, "path": row["path"], **actual})
    for row in manifest.get("candidate_only_files", []):
        path = root / "candidate" / row["path"]
        actual = digest(path)
        if any(actual[key] != row[key]
               for key in ("bytes", "sha256", "git_blob")):
            raise ValueError(f"Changed added candidate input: {row['path']}")
        result.append({"side": "candidate", "path": row["path"], **actual})
    return result


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--dart", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    source = Path(__file__).resolve().parent
    if not args.output.is_absolute() or args.output.exists():
        parser.error("--output must name a fresh absolute directory")
    args.output.mkdir(parents=True, exist_ok=False)
    output = args.output.resolve()
    manifest = json.loads((source / "SOURCE_BINDINGS.json").read_text())
    report = {
        "schema": "lumo.workshop-pure-dart-execution/v1",
        "base_commit": manifest["base_commit"],
        "candidate_commit": manifest["candidate_commit"],
        "candidate_tree": manifest["candidate_tree"],
        "status": "failed",
        "widget_runtime_checked": False,
        "apk_runtime_checked": False,
        "checker": digest(source / "check_workshop_continuity.dart"),
        "source_bindings": digest(source / "SOURCE_BINDINGS.json"),
        "authored_oracle": digest(source / "authored-math-oracle.json"),
    }
    started = time.monotonic()
    try:
        before = verified_inputs(source, manifest)
        report["dart_executable"] = {
            "path": str(args.dart.resolve()),
            **digest(args.dart.resolve()),
        }
        version = subprocess.run(
            [str(args.dart), "--version"], check=True, capture_output=True,
            text=True, timeout=10,
        )
        report["dart_version"] = (version.stdout + version.stderr).strip()
        command = [str(args.dart), str(source / "check_workshop_continuity.dart"),
                   str(output / "result.json")]
        report["command"] = command
        with (output / "dart.log").open("w") as log:
            completed = subprocess.run(
                command, cwd=source, stdout=log, stderr=subprocess.STDOUT,
                timeout=60, check=False,
            )
        report["returncode"] = completed.returncode
        after = verified_inputs(source, manifest)
        if before != after:
            raise ValueError("Source identities changed during the Dart run")
        if digest(source / "check_workshop_continuity.dart") != report["checker"]:
            raise ValueError("The checker changed during its execution")
        if digest(source / "SOURCE_BINDINGS.json") != report["source_bindings"]:
            raise ValueError("The source binding manifest changed during execution")
        if digest(source / "authored-math-oracle.json") != report["authored_oracle"]:
            raise ValueError("The authored data changed during execution")
        report["input_files"] = after
        result = json.loads((output / "result.json").read_text())
        report["result"] = digest(output / "result.json")
        report["check_count"] = len(result["checks"])
        report["failure_count"] = result["failure_count"]
        report["status"] = "passed" if (
            completed.returncode == 0
            and result["status"] == "passed"
            and result["failure_count"] == 0
            and result["checks"]
            and all(row["passed"] is True for row in result["checks"])
        ) else "failed"
    except Exception as exc:
        report["error"] = f"{type(exc).__name__}: {exc}"
    finally:
        report["elapsed_seconds"] = time.monotonic() - started
        report["children_max_rss_kib"] = resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss
        if (output / "dart.log").is_file():
            report["log"] = digest(output / "dart.log")
        (output / "execution.json").write_text(
            json.dumps(report, ensure_ascii=False, indent=2) + "\n"
        )
    print(json.dumps({key: report[key] for key in (
        "status", "base_commit", "candidate_commit", "elapsed_seconds",
        "children_max_rss_kib",
    )}, ensure_ascii=False))
    return 0 if report["status"] == "passed" else 1


if __name__ == "__main__":
    raise SystemExit(main())
