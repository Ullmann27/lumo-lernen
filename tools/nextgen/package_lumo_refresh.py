#!/usr/bin/env python3
"""Package exact repository deltas, editable art, evidence and the complete dossier."""
from __future__ import annotations
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import stat
import subprocess
import tempfile
import zipfile

BASES = {"lumo-lernen":"15dd5623ff1ed1152a87f2575af5b612df6fe53f",
         "lumo-godot":"76e9da9c572ddfdb050a7e5f7da3479cf8086515"}
EVIDENCE_ARCHIVES = {
    "material.zip": "ec99ea682d97304227c24a1ab62d089c557ab9ec6a95ae7520135b713a0b3f6d",
    "garage.zip": "3f201074f0b7d2ff468e33d00742d4be88bb4624d63015d63f7be3fbd9187cac",
    "sternenretter.zip": "f6d24030a7da6943e3ee83bd7b645f67d68c6a03364efa7e7d852adc965da53c",
    "sternenretter-final.zip": "76dec6049943f27cb072cc5b173873659a0c4111e9bdbb16bd60fbe104c155b3",
    "garage-final.zip": "51897e74d76cb8f2cc82be1fa16abc75e8a700afaed839388555cb80dc971d77",
    "native-2104.zip": "164929fdc2896bee34d15b1ec35c9b5385d8c4b30fdb851fbeda76202db4f352",
    "fleet-before.zip": "d5699abf18d49190e0814e88468e4354f3d385b2f12d7a984f0c24185a48779d",
}
PDF_EVIDENCE_IMAGES = {
    "material": {"captures/comet_before.png", "captures/comet_factory_finish.png"},
    "garage-final": {"after/garage-kart-1280x720.png", "after/werkstatt-412x915.png"},
    "sternenretter-final": {"captures/sternenretter_lod0.png", "captures/sternenretter_lod2.png"},
    "fleet-before": {"captures/boru_rally_lod0_front_three_quarter.png",
                     "captures/boru_rally_lod1_front_three_quarter.png"},
}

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
    apk = remote["apk"]
    if apk.get("status") not in ("released", "blocked", "pending"):
        raise RuntimeError("Build state must explicitly identify the APK outcome")
    required = ("version", "versionCode", "package", "flutter_source_commit",
                "godot_revision", "signingCertificateSha256", "sha256", "bytes",
                "download_url", "release_url", "run_url", "abi")
    if apk["status"] == "released":
        if any(not apk.get(key) for key in required):
            raise RuntimeError("Released APK has incomplete identity/provenance")
    elif not apk.get("reason") or not apk.get("run_url"):
        raise RuntimeError("Unreleased APK needs its actual reason and workflow URL")
    with tempfile.TemporaryDirectory(prefix="lumo-delivery-") as temp:
        payload = Path(temp)
        meta = {"repositories":{}, "scope":"Exact deltas; not full clones.",
                "apk":apk,
                "excluded":"No credentials, keys, SDK caches, .godot cache or unrelated workspace data."}
        patches = payload/"patches"
        patches.mkdir()
        for name, base in BASES.items():
            root = workspace/name
            dirty = run(root,"status","--porcelain").decode().strip()
            if dirty:
                raise RuntimeError(f"Uncommitted data: {name}\n{dirty}")
            head = run(root,"rev-parse","HEAD").decode().strip()
            tree = run(root,"rev-parse",f"{head}^{{tree}}").decode().strip()
            if run(root,"rev-parse","--show-object-format").decode().strip() != "sha1":
                raise RuntimeError("This delivery uses SHA-1 Git repository identities")
            if tree != remote[name]["tree"]:
                raise RuntimeError(f"Remote/local tree mismatch: {name}")
            paths = run(root,"diff","--name-only","--diff-filter=ACMR",base,head).decode().splitlines()
            deleted = run(root,"diff","--name-only","--diff-filter=D",base,head).decode().splitlines()
            for relative in paths:
                dest = payload/name/relative
                dest.parent.mkdir(parents=True, exist_ok=True)
                data = run(root,"show",f"{head}:{relative}")
                entry = run(root,"ls-tree",head,"--",relative).decode().split(None,3)
                identity = hashlib.sha1(b"blob " + str(len(data)).encode() + b"\0" + data).hexdigest()
                if entry[1] != "blob" or identity != entry[2]:
                    raise RuntimeError("Copied bytes differ from the pinned Git blob: " + relative)
                dest.write_bytes(data)
                mode = entry[0]
                dest.chmod(0o755 if mode=="100755" else 0o644)
            patch = patches/(name+".patch")
            patch.write_bytes(run(root,"diff","--binary","--full-index","--no-ext-diff",base,head))
            index = payload/(name+".verification-index")
            env = dict(os.environ)
            env["GIT_INDEX_FILE"] = str(index)
            subprocess.run(["git","-C",str(root),"read-tree",base],env=env,check=True,capture_output=True)
            subprocess.run(["git","-C",str(root),"apply","--cached","--binary",str(patch)],env=env,check=True,capture_output=True)
            # All changed blobs were read and verified above and the real patch
            # was applied. A partial clone can omit huge unchanged base blobs;
            # their immutable IDs still participate in the complete tree hash.
            applied = run(root,"write-tree","--missing-ok",env=env).decode().strip()
            if applied != tree:
                raise RuntimeError(f"Patch does not reconstruct exact tree: {name}")
            index.unlink()
            if (run(root,"rev-parse","HEAD").decode().strip() != head
                    or run(root,"status","--porcelain").decode().strip()):
                raise RuntimeError(f"Repository changed during packaging: {name}")
            meta["repositories"][name] = {
                "base":base, "local_head":head, "remote_head":remote[name]["remote"],
                "expected_tree":tree, "changed_files":len(paths), "deleted_files":deleted,
                "patch":str(patch.relative_to(payload)), "patch_sha256":sha256(patch),
                "all_copied_blob_bytes_verified":True,
                "patch_applied_to_separate_index":True}
        report = payload/"reports"
        report.mkdir()
        shutil.copy2(args.pdf,report/args.pdf.name)
        shutil.copy2(args.remote_manifest, report/"delivery-build-state.json")
        static_checks = workspace/"deliverables/static-source-checks.json"
        if json.loads(static_checks.read_text()).get("result") != "PASS":
            raise RuntimeError("Missing successful static source check")
        shutil.copy2(static_checks,report/static_checks.name)
        evidence = payload/"renderer_evidence"
        evidence.mkdir()
        for filename, digest in EVIDENCE_ARCHIVES.items():
            source = workspace/"deliverables/renderer_evidence"/filename
            if source.is_symlink() or sha256(source) != digest:
                raise RuntimeError("Unverified evidence archive: " + filename)
            shutil.copy2(source,evidence/filename)
            with zipfile.ZipFile(source) as archive:
                for member in archive.infolist():
                    relative = Path(member.filename)
                    if (relative.is_absolute() or ".." in relative.parts
                            or stat.S_ISLNK(member.external_attr >> 16)):
                        raise RuntimeError("Unsafe evidence member: " + member.filename)
                    if member.is_dir():
                        continue
                    # Keep every original capture in the immutable archive;
                    # expose only the PDF inputs and small reports a second time.
                    if (relative.suffix.lower() not in (".json", ".log", ".txt")
                            and member.filename not in PDF_EVIDENCE_IMAGES.get(source.stem,set())):
                        continue
                    target = evidence/source.stem/relative
                    target.parent.mkdir(parents=True, exist_ok=True)
                    with archive.open(member) as src, target.open("wb") as dest:
                        shutil.copyfileobj(src,dest)
        tools = payload/"delivery_tools"
        tools.mkdir()
        for name in ("build_lumo_dossier.py","validate_refresh_contracts.py","package_lumo_refresh.py"):
            shutil.copy2(payload/"lumo-lernen/tools/nextgen"/name,tools/name)
        shutil.copy2(payload/"lumo-godot/docs/nextgen_refresh_20261129/evidence/sternenretter-source-preview.png",report/"sternenretter_preview.png")
        readme = """# LUMO NextGen – Quellen, Produktion und Nachweise

## Inhalt

- lumo-lernen/ und lumo-godot/: geänderte Dateien in exakter Repositorystruktur.
- patches/: vollständige Git-Binärpatches von den ausdrücklich vorgegebenen Baselines.
- reports/: vollständiges PDF und Prüf-/Quellenmetadaten.
- renderer_evidence/: unveränderte CI-Original-ZIPs mit sämtlichen Aufnahmen;
  zusätzlich direkt zugängliche PDF-Bilder, Manifeste und Logs. Vollständige
  Einzelbildserien bleiben ohne doppelte Ablage im jeweiligen Original-ZIP.
- delivery_tools/: reproduzierbare Paketierung und begrenzter statischer Vorcheck.
- Editierbare Blender-Quelle: lumo-godot/art/prototypes/sternenretter/.
  Die .gdignore-Datei schützt diesen Quellordner vor Godot-Import.

## Dossier erneut erzeugen

Die mitgelieferten Berichtstexte und Originalbilder reichen zum erneuten PDF-Satz.
Benötigt werden Python 3, ReportLab und die Open-Sans-TTFs unter
/usr/share/fonts/truetype/open-sans/. Vom entpackten Paketverzeichnis aus:

~~~sh
python3 delivery_tools/build_lumo_dossier.py --workspace . --output LUMO_Dossier.pdf
~~~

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

Bei einem partiellen Clone muss die Paketprüfung unveränderte große Basisblobs
nicht nachladen: git write-tree --missing-ok verwendet weiterhin deren exakte
Objekt-IDs im vollständigen Tree. Alle geänderten Dateibytes werden zusätzlich
gegen ihren festgehaltenen Git-Blob-Hash geprüft; der echte Patch muss auf den
exakten Ziel-Tree führen. Das ersetzt keine vollständige Installation der
unveränderten Basisassets für einen späteren App-Build. Git-Referenz:
https://git-scm.com/docs/git-write-tree

Alle Dateien lassen sich mit SHA256SUMS.txt prüfen:

~~~sh
sha256sum --check SHA256SUMS.txt
~~~

Aktueller Build, APK-Status, Signatur, Version und Grenzen stehen im Prüfbericht
und delivery-build-state.json. Nur der Status released bestätigt die Freigabe
und den dort angegebenen verifizierten direkten APK-Download. Bei pending oder
blocked gilt ausdrücklich noch keine APK-Freigabe; Grund und Prüflauf sind genannt.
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
                  "apk_status":apk["status"],
                  "repositories":meta["repositories"],"result":"PASS"}
        args.output.with_suffix(".validation.json").write_text(json.dumps(result,indent=2,ensure_ascii=False)+"\n")
        print(json.dumps(result,ensure_ascii=False))

if __name__ == "__main__":
    main()
