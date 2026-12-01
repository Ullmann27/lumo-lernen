#!/usr/bin/env python3
"""Reproduce the separately tested visual-tutor variant, without modifying canonical V7."""
import argparse
import hashlib
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent

def sha(data):
    return hashlib.sha256(data).hexdigest()

def restore(base, output):
    spec = json.loads((HERE / "visual-tutor.delta.json").read_text(encoding="utf-8"))
    raw = base.read_bytes()
    if sha(raw) != spec["base_sha256"]:
        raise ValueError("Wrong original V6 bytes")
    if base.resolve() == output.resolve():
        raise ValueError("Refusing to overwrite original V6")
    lines = raw.decode("utf-8").split("\n")
    for ins in reversed(spec["insertions"]):
        pos = ins["before_line"]
        if not isinstance(pos, int) or not 0 <= pos <= len(lines):
            raise ValueError("Invalid insertion location")
        lines[pos:pos] = ins["lines"]
    result = "\n".join(lines).encode("utf-8")
    if len(result) != spec["target_bytes"] or sha(result) != spec["target_sha256"]:
        raise ValueError("Visual-tutor variant checksum mismatch")
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_bytes(result)
    print(f"{output}: {len(result)} bytes, SHA256 {sha(result)}")

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("base", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    restore(args.base, args.output)
