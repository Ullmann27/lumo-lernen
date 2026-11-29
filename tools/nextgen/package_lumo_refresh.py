#!/usr/bin/env python3
"""Package exact repository deltas, editable art, evidence and the complete dossier."""
from __future__ import annotations
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import zipfile

BASES = {"lumo-lernen":"15dd5623ff1ed1152a87f2575af5b612df6fe53f",
         "lumo-godot":"76e9da9c572ddfdb050a7e5f7da3479cf8086515"}

def run(root: Path, *args: str, env: dict | None = None) -> bytes:
    return subprocess.check_output(["git", "-C", str(root), *args], env=env)

def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda:stream.read(1024*1024), b""):
            h.update(chunk)
    return h.hexdigest()

def main() -> None:
    p = argparse.ArgumentParser()
    p.add_argument("--workspace", required=True, type=Path)
    p.add_argument("--output", required=True, type=Path)
    p.add_argument("--pdf", required=True, type=Path)
    p.add_argument("--remote-manifest", required=True, type=Path)
    args = p.parse_args()
    workspace = args.workspace.resolve()
    remote = json.loads(args.remote_manifest.read_text())
    with tempfile.TemporaryDirectory(prefix="lumo-delivery-") as temp:
        payload = Path(temp)
        meta = {"repositories":{}, "scope":"Exact deltas; not full clones.",
                "apk":remote.get("apk",{}),
                "excluded":"No credentials, keys, SDK caches, .godot cache or unrelated workspace data."}
        patches = payload/"patches"
        patches.mkdir()
        for name, base in BASES.items():
            root = workspace/name
            dirty = run(root,"status","--porcelain").decode().strip()
            if dirty:
                raise RuntimeError(f"Uncommitted data: {name}\n{dirty}")
            head = run(root,"rev-parse","HEAD").decode().strip()
            tree = run(root,"rev-parse","HEAD^{tree}").decode().strip()
            if tree != remote[name]["tree"]:
                raise RuntimeError(f"Remote/local tree mismatch: {name}")
            paths = run(root,"diff","--name-only","--diff-filter=ACMR",base,"HEAD").decode().splitlines()
            deleted = run(root,"diff","--name-only","--diff-filter=D",base,"HEAD").decode().splitlines()
            for relative in paths:
                dest = payload/name/relative
                dest.parent.mkdir(parents=True, exist_ok=True)
                dest.write_bytes(run(root,"show",f"HEAD:{relative}"))
                mode = run(root,"ls-tree","HEAD","--",relative).decode().split()[0]
                dest.chmod(0o755 if mode=="100755" else 0o644)
            patch = patches/(name+".patch")
            patch.write_bytes(run(root,"diff","--binary","--full-index","--no-ext-diff",base,"HEAD"))
            index = payload/(name+".verification-index")
            env = dict(os.environ)
            env["GIT_INDEX_FILE"] = str(index)
            subprocess.run(["git","-C",str(root),"read-tree",base],env=env,check=True,capture_output=True)
            subprocess.run(["git","-C",str(root),"apply","--cached","--binary",str(patch)],env=env,check=True,capture_output=True)
            applied = run(root,"write-tree",env=env).decode().strip()
            if applied != tree:
                raise RuntimeError(f"Patch does not reconstruct exact tree: {name}")
            index.unlink()
            meta["repositories"][name] = {
                "base":base, "local_head":head, "remote_head":remote[name]["remote"],
                "expected_tree":tree, "changed_files":len(paths), "deleted_files":deleted,
                "patch":str(patch.relative_to(payload)), "patch_sha256":sha256(patch),
                "patch_applied_to_separate_index":True}
        report = payload/"reports"
        report.mkdir()
        shutil.copy2(args.pdf,report/args.pdf.name)
        for name in ("static-source-checks.json","delivery-build-state.json"):
            source = workspace/"deliverables"/name
            if source.exists():
                shutil.copy2(source,report/name)
        shutil.copytree(workspace/"deliverables/renderer_evidence",payload/"renderer_evidence")
        tools = payload/"delivery_tools"
        tools.mkdir()
        for name in ("build_lumo_dossier.py","validate_refresh_contracts.py","package_lumo_refresh.py"):
            shutil.copy2(workspace/"tools"/name,tools/name)
        shutil.copy2(workspace/"deliverables/sternenretter/sternenretter_preview.png",report/"sternenretter_preview.png")
        readme = """# LUMO NextGen – Quellen, Produktion und Nachweise

## Inhalt

- lumo-lernen/ und lumo-godot/: geänderte Dateien in exakter Repositorystruktur.
- patches/: vollständige Git-Binärpatches von den ausdrücklich vorgegebenen Baselines.
- reports/: vollständiges PDF und Prüf-/Quellenmetadaten.
- renderer_evidence/: unveränderte CI-Artefakte und extrahierte Originalbilder/Logs.
- delivery_tools/: reproduzierbare Paketierung und begrenzter statischer Vorcheck.
- Editierbare Blender-Quelle: lumo-godot/art/prototypes/sternenretter/.
  Die .gdignore-Datei schützt diesen Quellordner vor Godot-Import.

Dies ist ein Deltapaket. Für einen vollständigen Build werden die beiden vorhandenen
Repositories einschließlich ihrer unveränderten Basisassets benötigt. Die weiteren
Kartkonzepte und Serienproduktionen sind präzise beauftragte nächste Schritte.
Der Sternenretter-Pilot ist kein freigeschaltetes 25. Rennfahrzeug.

## Exakt übernehmen

Je Repository einen neuen isolierten Branch vom zugehörigen Basiscommit aus
DELIVERY_MANIFEST.json anlegen. Den passenden Patch prüfen und auf Index und
Arbeitsbaum anwenden:

~~~sh
git apply --check /absoluter/pfad/patches/lumo-lernen.patch
git apply --index /absoluter/pfad/patches/lumo-lernen.patch
git write-tree
~~~

Für Godot lumo-godot.patch verwenden. Der Tree muss mit expected_tree aus
DELIVERY_MANIFEST.json übereinstimmen. Die Paketierung hat jeden Patch schon mit
einem getrennten temporären Index auf exakt diesen Tree geprüft. Eigene Änderungen
in anderen Branches bleiben erhalten.

Alle Dateien lassen sich mit SHA256SUMS.txt prüfen:

~~~sh
sha256sum --check SHA256SUMS.txt
~~~

Aktueller Build, APK-Link, Signatur, Version und Grenzen stehen im Prüfbericht
und delivery-build-state.json. Die signierte Test-APK wird über ihren verifizierten
direkten Release-Link geliefert; das ZIP ersetzt diese APK nicht.
"""
        (payload/"README.md").write_text(readme)
        (payload/"DELIVERY_MANIFEST.json").write_text(json.dumps(meta,indent=2,ensure_ascii=False)+"\n")
        files = sorted(path for path in payload.rglob("*") if path.is_file())
        hashes = "\n".join(f"{sha256(path)}  {path.relative_to(payload).as_posix()}" for path in files)+"\n"
        (payload/"SHA256SUMS.txt").write_text(hashes)
        args.output.parent.mkdir(parents=True,exist_ok=True)
        with zipfile.ZipFile(args.output,"w",compression=zipfile.ZIP_DEFLATED,compresslevel=8) as archive:
            for path in sorted(payload.rglob("*")):
                if path.is_file():
                    archive.write(path,path.relative_to(payload))
        with zipfile.ZipFile(args.output) as archive:
            if archive.testzip() is not None:
                raise RuntimeError("ZIP CRC failure")
            for line in hashes.splitlines():
                digest, relative = line.split("  ",1)
                if hashlib.sha256(archive.read(relative)).hexdigest()!=digest:
                    raise RuntimeError("ZIP SHA mismatch: "+relative)
        result = {"file":str(args.output),"bytes":args.output.stat().st_size,
                  "sha256":sha256(args.output),"files":len(files)+1,
                  "repositories":meta["repositories"],"result":"PASS"}
        args.output.with_suffix(".validation.json").write_text(json.dumps(result,indent=2,ensure_ascii=False)+"\n")
        print(json.dumps(result,ensure_ascii=False))

if __name__ == "__main__":
    main()
