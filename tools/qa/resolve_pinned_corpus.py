#!/usr/bin/env python3
"""Find which exact text-source blobs of remote pin exist locally."""
import argparse
import json
import subprocess
from collections import Counter
from pathlib import Path


def source(kind, name):
    suffix = Path(name).suffix.lower()
    if kind == "flutter":
        return (name == "pubspec.yaml" or name.startswith("lib/") and suffix == ".dart"
                or name.startswith("assets/") and suffix == ".json")
    return (name in {"project.godot", "export_presets.cfg"}
            or name.startswith(("scenes/", "assets/", "scripts/")) and
            not name.startswith("scripts/tests/") and
            suffix in {".gd", ".tscn", ".tres", ".gdshader", ".gdshaderinc", ".json", ".import"})


def main():
    arg = argparse.ArgumentParser()
    arg.add_argument("kind", choices=("flutter", "godot"))
    arg.add_argument("tree", type=Path)
    arg.add_argument("checkout", type=Path)
    arg.add_argument("overlay", type=Path)
    arg.add_argument("output", type=Path)
    args = arg.parse_args()
    pairs = [(r[1], r[2]) for line in args.tree.read_text().splitlines()
             if (r := json.loads(line))[0] == "blob" and source(args.kind, r[1])]
    result = subprocess.run(
        ["git","-C", str(args.checkout),"cat-file","--batch-check=%(objectname) %(objecttype) %(objectsize)"],
        input="".join(sha+"\n" for _,sha in pairs),capture_output=True,encoding="utf-8",check=True)
    stats = Counter()
    missing = []
    for (name, sha), row in zip(pairs, result.stdout.splitlines(), strict=True):
        if row.split()[1] == "blob":
            stats["local_git_blob"] += 1
        elif (p := args.overlay / name).is_file() and git_id(p.read_bytes()) == sha:
            stats["verified_overlay"] += 1
        elif (p := args.checkout / name).is_file() and git_id(p.read_bytes()) == sha:
            stats["matching_workspace_file"] += 1
        else:
            stats["missing"] += 1
            missing.append({"path":name,"id":sha})
    args.output.write_text(json.dumps({"stats":stats,"missing":missing},indent=2)+"\n")
    print(args.kind, dict(stats))


def git_id(b):
    import hashlib
    return hashlib.sha1(f"blob {len(b)}\0".encode()+b).hexdigest()


if __name__ == "__main__":
    main()
