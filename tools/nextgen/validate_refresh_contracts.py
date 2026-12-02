#!/usr/bin/env python3
"""Validate the new LUMO refresh sources and actual pilot artifacts.

This is a bounded static preflight, not a substitute for Godot/Flutter execution.
No foreign-project signal or node contract is assumed.
"""
from __future__ import annotations
import argparse
import ast
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys

BASE = "76e9da9c572ddfdb050a7e5f7da3479cf8086515"

def git(root: Path, *args: str) -> str:
    return subprocess.check_output(["git", "-C", str(root), *args], text=True)

def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--godot-repo", required=True, type=Path)
    parser.add_argument("--report", required=True, type=Path)
    args = parser.parse_args()
    root = args.godot_repo.resolve()
    tracked = set(git(root, "ls-tree", "-r", "--name-only", "HEAD").splitlines())
    new = git(root, "diff", "--name-only", "--diff-filter=A", BASE, "HEAD").splitlines()
    errors: list[str] = []
    inspected: list[dict] = []
    for relative in new:
        if not relative.endswith((".gd", ".tscn", ".py")):
            continue
        path = root/relative
        text = path.read_text()
        errors_before = len(errors)
        if re.search(r"(?m)^\s*(?:#|//)\s*TODO\b|^\s*pass\s*(?:#.*)?$", text):
            errors.append(f"{relative}: unfinished code marker or empty pass")
        if path.suffix == ".gd":
            if re.search(r"\b(?:Spatial|KinematicBody|PoolStringArray|PoolVector3Array|yield)\b", text):
                errors.append(f"{relative}: legacy Godot 3 token")
            for signature in re.finditer(r"(?m)^(?:static\s+)?func\s+\w+\s*\((.*?)\)\s*([^\n]*):", text, re.S):
                params, result = signature.group(1), signature.group(2)
                if not re.search(r"->\s*[\w\[\]]+", result):
                    errors.append(f"{relative}: function has no return type")
                for parameter in params.split(","):
                    if parameter.strip() and ":" not in parameter:
                        errors.append(f"{relative}: untyped function parameter {parameter.strip()}")
            for declaration in re.findall(r"(?m)^\s*(?:@export\s+)?var\s+(\w+)([^\n]*)", text):
                if not declaration[1].lstrip().startswith(":"):
                    errors.append(f"{relative}: variable {declaration[0]} lacks explicit/inferred type")
        if path.suffix == ".py":
            parsed = ast.parse(text, filename=relative)
            if any(isinstance(node, ast.Pass) for node in ast.walk(parsed)):
                errors.append(f"{relative}: empty Python pass")
        references = []
        for resource in re.findall(r'["\']res://([^"\'\n]+)["\']', text):
            if "%" in resource:
                continue
            references.append(resource)
            if resource not in tracked:
                errors.append(f"{relative}: missing exact tracked resource {resource}")
        inspected.append({"path":relative, "sha256":hashlib.sha256(path.read_bytes()).hexdigest(),
                          "static_resource_paths":references, "passed":len(errors)==errors_before})
    asset_dir = root/"assets/kart/prototypes/sternenretter"
    manifest = json.loads((asset_dir/"sternenretter_manifest.json").read_text())
    lods = []
    for row in manifest["lods"]:
        path = asset_dir/row["file"]
        valid = path.stat().st_size == row["bytes"] and hashlib.sha256(path.read_bytes()).hexdigest() == row["sha256"]
        if not valid:
            errors.append("Pilot manifest differs: "+row["file"])
        lods.append({"file":row["file"], "bytes":row["bytes"], "sha256":row["sha256"], "matches":valid})
    report = {
        "source_commit":git(root, "rev-parse", "HEAD").strip(),
        "scope":"New .gd/.tscn/.py files, real tracked resource paths and actual pilot hashes. Inferred := typing is accepted as GDScript 2.0.",
        "foreign_contracts":"Imperathen CharacterCore/EquipmentComponent/melee_core are not in this LUMO scope; no compatibility is claimed.",
        "runtime_gate":"Exact Godot 4.6.3 import, signal use, GLB/anchor checks and actual renderer captures are separate recorded executions.",
        "new_sources":inspected, "pilot_artifacts":lods, "errors":errors,
        "result":"PASS" if not errors else "FAIL",
    }
    args.report.parent.mkdir(parents=True, exist_ok=True)
    args.report.write_text(json.dumps(report, indent=2, ensure_ascii=False)+"\n")
    print(json.dumps({"sources":len(inspected),"pilot_lods":len(lods),"errors":errors,"result":report["result"]},ensure_ascii=False))
    return 1 if errors else 0

if __name__ == "__main__":
    sys.exit(main())
