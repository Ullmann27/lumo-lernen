#!/usr/bin/env python3
"""Read-only asset and source-route audit for Flutter and Godot LUMO."""
from __future__ import annotations

import argparse
from collections import Counter, defaultdict
from contextlib import contextmanager
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import subprocess
from typing import Iterator

from lumo_asset_corpus import source

try:
    import yaml
except ImportError:
    yaml = None


GATE_STATUSES = frozenset({"missing", "case_mismatch", "unsafe", "unbundled", "invalid_manifest",
                           "missing_declared_directory", "case_mismatch_declared_directory",
                           "empty_declared_directory", "import_source_mismatch",
                           "import_source_unverified", "missing_config", "invalid_config",
                           "lfs_pointer_only", "empty_asset", "unread_local_asset"})

ASSET_EXT = {".png", ".jpg", ".jpeg", ".gif", ".webp", ".svg", ".ktx2", ".dds",
             ".exr", ".wav", ".ogg", ".mp3", ".m4a", ".webm", ".mp4", ".ogv",
             ".gltf", ".glb", ".obj", ".fbx", ".blend", ".ttf", ".otf", ".woff",
             ".woff2", ".tres", ".res", ".tscn", ".gdshader", ".gdshaderinc",
             ".json", ".atlas", ".xml", ".csv", ".dat", ".bin", ".onnx"}
EXCLUDE_DIR = {".git", ".godot", ".dart_tool", "node_modules", ".idea", "build", ".venv", "__pycache__"}
CAP = 12_000_000


def posix(value):
    return PurePosixPath(value.removeprefix("./")).as_posix()


def git_blob(data):
    h = hashlib.sha1(f"blob {len(data)}\0".encode())
    h.update(data)
    return h.hexdigest()


class Corpus:
    def __init__(self, path, kind, tree=None, overlay=None, ref=None, assets_root=None, check_materialization=False):
        self.path = Path(path).resolve()
        self.kind = kind
        self.tree_file = tree
        self.overlay = Path(overlay).resolve() if overlay else None
        self.ref = ref
        self.assets_root = Path(assets_root).resolve() if assets_root else None
        self.check_materialization = check_materialization
        self.files = dict()
        self.dirs = set()
        self.evidence = Counter()
        self.unread = []
        self._process = None
        if tree:
            for line in Path(tree).read_text().splitlines():
                mode, path, sha = json.loads(line)
                if mode == "blob" and safe(path):
                    self.files[path] = sha
                elif mode == "tree" and safe(path):
                    self.dirs.add(path)
        else:
            self._index_workspace(self.path, skip_assets=self.assets_root is not None)
            if self.assets_root is not None:
                self.dirs.add("assets")
                self._index_workspace(self.assets_root, prefix="assets/")

    def _index_workspace(self, base, *, prefix="", skip_assets=False):
        for wd, dirs, filenames in os.walk(base):
            here = Path(wd)
            rel = here.relative_to(base).as_posix()
            dirs[:] = [x for x in dirs if x not in EXCLUDE_DIR and
                       not (skip_assets and rel == "." and x == "assets") and
                       not (here / x).is_symlink()]
            current = "" if rel == "." else rel + "/"
            self.dirs.update(prefix + current + d for d in dirs)
            for name in filenames:
                f = here / name
                if f.is_file() and not f.is_symlink():
                    self.files[prefix + current + name] = None

    def _local_path(self, rel):
        if self.assets_root is not None and rel.startswith("assets/"):
            return self.assets_root, rel.removeprefix("assets/")
        return self.path, rel

    def _read_checkout(self, rel):
        return self._read_disk(*self._local_path(rel))

    def local_asset_materialization(self, rel):
        base, local = self._local_path(rel)
        p = base / local
        if not p.resolve().is_relative_to(base):
            return "unread_local_asset"
        try:
            with p.open("rb") as fp:
                header = fp.read(128)
        except OSError:
            return "unread_local_asset"
        if header.startswith(b"version https://git-lfs.github.com/spec/v1\n"):
            return "lfs_pointer_only"
        if not header:
            return "empty_asset"
        return "has_bytes"


    @contextmanager
    def open(self):
        if self.tree_file:
            env = dict(os.environ, GIT_NO_LAZY_FETCH="1", GIT_TERMINAL_PROMPT="0")
            self._process = subprocess.Popen(
                ["git", "-C", str(self.path), "cat-file", "--batch"],
                stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                stderr=subprocess.DEVNULL, env=env)
        try:
            yield self
        finally:
            if self._process:
                self._process.stdin.close()
                self._process.stdout.close()
                self._process.wait(timeout=10)
                self._process = None

    def _read_disk(self, base, rel):
        if not base:
            return None
        p = base / rel
        if not p.is_file() or not p.resolve().is_relative_to(base):
            return None
        if p.stat().st_size > CAP:
            return None
        return p.read_bytes()

    def read(self, rel):
        if rel not in self.files:
            return None
        sha = self.files[rel]
        p = self._process
        data = None
        origin = None
        if sha and self.overlay:
            b = self._read_disk(self.overlay, rel)
            if b is not None and git_blob(b) == sha:
                data, origin = b, "verified_overlay"
        if data is None and p:
            if not re.fullmatch(r"[a-f0-9]{40}|[a-f0-9]{64}", sha):
                raise ValueError(f"Bad blob ID for {rel}")
            p.stdin.write(sha.encode()+b"\n")
            p.stdin.flush()
            info = p.stdout.readline().decode().strip().split()
            if len(info) == 3 and info[1] == "blob":
                n = int(info[2])
                if n <= CAP:
                    data, origin = p.stdout.read(n), "exact_git_blob"
                else:
                    while n:
                        chunk = p.stdout.read(min(n, 2**18))
                        if not chunk:
                            raise ValueError("Unexpected EOF")
                        n -= len(chunk)
                if p.stdout.read(1) != b"\n":
                    raise ValueError("Git blob stream misaligned")
        if data is None:
            b = self._read_checkout(rel)
            if b is not None and (not sha or git_blob(b) == sha):
                data, origin = b, "matching_checkout" if sha else "workspace"
        if data is None:
            self.unread.append({"path": rel, "reason": "exact_source_unavailable_or_size_limit"})
        elif data.startswith(b"version https://git-lfs.github.com/spec/"):
            self.unread.append({"path": rel, "reason": "source_file_is_lfs_pointer"})
            data = None
        else:
            self.evidence[origin] += 1
        return data.decode("utf-8-sig", errors="replace") if data is not None else None


def safe(name):
    p = PurePosixPath(name)
    return bool(name) and not p.is_absolute() and ".." not in p.parts and "\\" not in name


STRING = re.compile(r'''(?:"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*')''')
DART_EVENTS = re.compile(r'''//[^\n]*|/\*[\s\S]*?\*/|"""[\s\S]*?"""|\x27\x27\x27[\s\S]*?\x27\x27\x27|(?:"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*')''')
GD_EVENTS = re.compile(r'''#[^\n]*|"""[\s\S]*?"""|(?:"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*')''')
CFG_EVENTS = re.compile(r'''(?m:^[ \t]*;[^\n]*)|(?:"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*')''')


def masked_code(text, events):
    """Strip comments while retaining offsets/newlines for evidence."""
    def drop(m):
        return "".join("\n" if c == "\n" else " " for c in m[0])
    return events.sub(lambda m: m[0] if m[0][0] in "'\"" else drop(m), text)


def lines_for(pattern, text):
    for m in pattern.finditer(text):
        yield m, text.count("\n", 0, m.start())+1


def refs_for(name, text, kind):
    suffix = Path(name).suffix
    events = DART_EVENTS if suffix == ".dart" else GD_EVENTS if suffix in {".gd", ".gdshader", ".gdshaderinc"} else CFG_EVENTS
    code = masked_code(text, events)
    for m,line in lines_for(STRING, code):
        quoted = m[0][1:-1]
        if kind == "flutter":
            if quoted.startswith("audio/") and re.search(r"AssetSource\(\s*$",code[max(0,m.start()-60):m.start()]):
                quoted = "assets/"+quoted
            if not quoted.startswith("assets/"):
                continue
            path = quoted
        else:
            if not quoted.startswith(("res://", "*res://", "uid://")):
                continue
            if quoted.startswith("uid://"):
                # UIDs paired with a file path in a scene are not unique missing paths;
                # a separate UID-resolution check requires the Godot cache/importer.
                continue
            path = quoted.removeprefix("*").removeprefix("res://")
        if not path:
            continue
        trail = code[m.end():m.end()+45]
        dynamic = "$" in path or "%s" in path or "%d" in path or bool(re.match(r"\s*(?:\+|%\s)",trail)) or path.endswith("/")
        if not dynamic and not Path(path).suffix:
            # Directory catalog paths are grouped as dynamic, not as missing files.
            dynamic = True
        origin = ("scene_ext_resource" if suffix in {".tscn", ".tres"}
                  and re.search(r"(?m)^\[ext_resource[^\n]*\bpath=\s*$",code[code.rfind("\n",0,m.start())+1:m.start()])
                  else "catalog_literal" if suffix == ".json" else "resource_literal")
        yield path, line, origin, dynamic


def _flutter_declarations(config):
    if not config:
        return [], []
    if yaml is None:
        raise RuntimeError("PyYAML is required to parse Flutter pubspec manifests")
    tree = yaml.safe_load(config) or {}
    manifest = tree.get("flutter") or {}
    declared = []
    for item in (manifest.get("assets") or []):
        if isinstance(item, str):
            declared.append(item)
        elif isinstance(item, dict) and isinstance(item.get("path"), str):
            declared.append(item["path"])
    fonts = []
    for family in manifest.get("fonts") or []:
        for font in family.get("fonts") or []:
            if isinstance(font.get("asset"), str):
                fonts.append(font["asset"])
    return declared, fonts


def _bundled(path, decls):
    if path in decls:
        return True
    p = PurePosixPath(path)
    if p.parent.as_posix()+"/" in decls:
        return True
    # Flutter automatically adds same-name resolution variants for included assets.
    if re.fullmatch(r"[0-9]+(?:\.[0-9]+)?x",p.parent.name):
        return (p.parent.parent / p.name).as_posix() in decls or p.parent.parent.as_posix()+"/" in decls
    return False


def _row(kind, id, label, owner, **evidence):
    row = {key:"not_run" for key in ("reachable","operable","functional","audio","animation","persistence","restart","screen_sizes","bug_found","bug_fixed","fix_verified")}
    row.update(kind=kind, id=id, label=label, owner_source=owner,
               source_present="yes", statically_registered="yes")
    row.update(evidence)
    return row


def route_matrix(kind, texts, corpus):
    rows = []
    if kind == "flutter":
        enum_owner = "lib/app/app_state.dart"
        enum_match = re.search(r"\benum\s+LumoSection\s*\{([^}]+)\}",texts.get(enum_owner,""))
        sections = re.findall(r"\b\w+\b",enum_match[1]) if enum_match else []
        for id in sections:
            row = _row("flutter_section",id,id,enum_owner,statically_registered="enum_only")
            for owner in ("lib/app/app_shell.dart","lib/features/sections/section_content.dart"):
                code = texts.get(owner,"")
                match = re.search(rf"case\s+LumoSection\.{re.escape(id)}\s*:", code)
                if match:
                    row.update(owner_source=owner, statically_registered="yes",
                               static_line=code.count("\n",0,match.start())+1)
                    break
            rows.append(row)
        owner = "lib/features/home/home_content.dart"
        for m in re.finditer(r"LumoRegisterEntry\(\s*id:\s*'([^']+)'\s*,\s*title:\s*'([^']+)'",texts.get(owner,"")):
            rows.append(_row("home_register_entry",m[1],m[2],owner))
        owner = "lib/features/learning_modules/learning_module_registry.dart"
        for m in re.finditer(r"case\s+'([\w]+)'\s*:\s*return\s+([\w]+)\(",texts.get(owner,"")):
            rows.append(_row("learning_module",m[1],m[2],owner,destination=m[2]))
        owner = "lib/features/games/spielwelt/spielwelt_routes.dart"
        for m in re.finditer(r"SpielweltRoute\(\s*identity:\s*'([^']+)'\s*,\s*title:\s*'([^']+)'([\s\S]*?)\n    \),",texts.get(owner,"")):
            t = re.search(r"target:\s*'([^']+)'",m[3])
            c = re.search(r"coverAsset:\s*'([^']+)'",m[3])
            rows.append(_row("game_portal",m[1],m[2],owner,destination=t[1] if t else "",
                             cover_in_tree=("yes" if c[1] in corpus.files else "no") if c else "unknown"))
        for owner in ("lib/features/home/home_content.dart", "lib/features/home/widgets/lumo_home_hero.dart",
                      "lib/features/settings/settings_content.dart", "lib/features/tutoring/lumo_call_screen.dart",
                      "lib/features/tutoring/lumo_call_parent_sheet.dart"):
            for m in re.finditer(r"(?m)\b(?:label|tooltip|title|semanticLabel)\s*:\s*(?:Text\(\s*)?'([^'\n]{3,88})'",texts.get(owner,"")):
                if "$" not in m[1]:
                    rows.append(_row("literal_control_label",m[1],m[1],owner,statically_registered="literal_only"))
        owner = "lib/domain/games/game_world.dart"
        m = re.search(r"\benum\s+GameId\s*\{([^}]+)\}",texts.get(owner,""))
        if m:
            for id in re.findall(r"\b\w+\b",m[1]):
                rows.append(_row("legacy_game_id",id,id,owner))
    else:
        owner = "scripts/app/scene_router.gd"
        text = texts.get(owner,"")
        match = re.search(r"const\s+SCENES[^=]*=\s*\{([^}]*)\}",text,re.S)
        if match:
            for m in re.finditer(r'"([^"]+)"\s*:\s*"res://([^"]+)"',match[1]):
                rows.append(_row("godot_scene",m[1],m[1],owner,destination=m[2],
                                 source_present="yes" if m[2] in corpus.files else "no"))
        owner = "project.godot"
        text = texts.get(owner,"")
        m = re.search(r"(?ms)^\[autoload\]\s*(.*?)(?:^\[|\Z)",text)
        if m:
            for e in re.finditer(r'(?m)^([\w]+)\s*=\s*"\*?res://([^"]+)"',m[1]):
                rows.append(_row("godot_autoload",e[1],e[1],owner,destination=e[2],
                                 source_present="yes" if e[2] in corpus.files else "no"))
        owner = "scripts/systems/host_bridge.gd"
        text = texts.get(owner,"")
        bridge = re.search(r'options\["scene"\]\s+not in\s*\[([^\]]+)\]',text,re.S)
        if bridge:
            for id in re.findall(r'"([^"]+)"',bridge[1]):
                rows.append(_row("native_host_scene",id,id,owner,gate="allowlist"))
        if re.search(r'options\["scene"\] == "settlement"',text):
            rows.append(_row("native_host_scene","settlement","settlement",owner,gate="opt_in"))
        owner = "scripts/games/kart_catalog.gd"
        text = texts.get(owner,"")
        dictionary = re.compile(r'"id"\s*:\s*"([^"]+)"\s*,\s*"name"\s*:\s*"([^"]+)"')
        for field, role in (("MODES","kart_mode"),("DRIVERS","kart_driver"),("DIFFICULTIES","kart_difficulty")):
            block = re.search(rf"const\s+{field}[^=]*=\s*\[(.*?)^\]",text,re.M|re.S)
            if block:
                for m in dictionary.finditer(block[1]):
                    rows.append(_row(role,m[1],m[2],owner))
        for owner,text in sorted(texts.items()):
            if owner == "scripts/games/kart_fleet.gd":
                for m in dictionary.finditer(text):
                    rows.append(_row("kart_vehicle",m[1],m[2],owner))
            if owner in ("scripts/games/kart_catalog.gd","scripts/games/kart_expansion_tracks.gd"):
                if owner == "scripts/games/kart_catalog.gd":
                    text = text.partition("const MODES:")[0]
                else:
                    block = re.search(r"const\s+CATALOG[^=]*=\s*\[(.*?)^\]",text,re.M|re.S)
                    text = block[1] if block else ""
                for m in dictionary.finditer(text):
                    rows.append(_row("kart_track",m[1],m[2],owner))
        owner = "scripts/games/kart_reference_courses.gd"
        text = texts.get(owner,"")
        ids = re.search(r"const\s+IDS[^=]*=\s*\[([^\]]+)\]",text)
        if ids:
            ids = re.findall(r'"([^"]+)"',ids[1])
            for m in re.finditer(r'"id"\s*:\s*IDS\[(\d+)\]\s*,\s*"name"\s*:\s*"([^"]+)"',text):
                if int(m[1]) < len(ids):
                    rows.append(_row("kart_track",ids[int(m[1])],m[2],owner))
        owner = "scripts/games/dino/kart_dino_course.gd"
        text = texts.get(owner,"")
        if "kart_dino_course.gd" in texts.get("scripts/games/kart_catalog.gd",""):
            dino = re.search(r'const\s+ID\s*:=\s*"([^"]+)"',text)
            menu = re.search(r'const\s+MENU\s*:=\s*\{\s*"id"\s*:\s*ID\s*,\s*"name"\s*:\s*"([^"]+)"',text)
            if dino and menu:
                rows.append(_row("kart_track",dino[1],menu[1],owner))
        signature = texts.get("scripts/games/kart_signature/kart_signature_tracks.gd","")
        ids = re.search(r"const\s+IDS[^=]*=\s*\[([^\]]+)\]",signature)
        if ids:
            for alias in re.findall(r"([A-Z]+)\.ID",ids[1]):
                import_match = re.search(rf'const\s+{alias}\s*=\s*preload\("res://([^"]+)"\)',signature)
                if import_match:
                    owner = import_match[1]
                    course = texts.get(owner,"")
                    id = re.search(r'const\s+ID\s*:\s*String\s*=\s*"([^"]+)"',course)
                    label = re.search(r'const\s+NAME\s*:\s*String\s*=\s*"([^"]+)"',course)
                    if id and label and "const CATALOG_ENTRY" in course:
                        rows.append(_row("kart_track",id[1],label[1],owner))
        owner = "assets/kart/items/kart_items.json"
        if owner in texts:
            try:
                items = json.loads(texts[owner]).get("items",[])
            except (ValueError, AttributeError):
                items = []
            for item in items:
                if isinstance(item,dict) and isinstance(item.get("id"),str):
                    rows.append(_row("kart_item",item["id"],item.get("name",item["id"]),owner))
        for owner in ("scripts/games/kart_neon_hub.gd","scripts/app/home_controller.gd"):
            for m in re.finditer(r'''\b(?:text|tooltip_text)\s*=\s*"([^"\n]{3,88})"''',texts.get(owner,"")):
                if "$" not in m[1]:
                    rows.append(_row("literal_control_label",m[1],m[1],owner,statically_registered="literal_only"))
    return list({(r["kind"],r["id"],r["owner_source"]):r for r in rows}.values())


def run_audit(corpus):
    kind = corpus.kind
    exact = bool(corpus.tree_file)
    case = defaultdict(list)
    for p in corpus.files:
        case[p.casefold()].append(p)
    references = dict()
    targets = set()
    imports = 0

    with corpus.open():
        texts = {name:text for name in sorted(corpus.files)
                 if source(kind,name) and (text := corpus.read(name)) is not None}
    config_error = None
    decl, fonts = [], []
    if kind == "flutter":
        try:
            decl, fonts = _flutter_declarations(texts.get("pubspec.yaml"))
        except (ValueError, AttributeError, TypeError) as err:
            config_error = type(err).__name__
        except Exception as err:
            if yaml is None or not isinstance(err,yaml.YAMLError):
                raise
            config_error = type(err).__name__
    declared = set(decl+fonts)

    def add(status, path, origin, name, line, **extra):
        record = references.setdefault((status,path),
                   {"status":status,"path":path,"sites":[],"count":0,**extra})
        record["count"] += 1
        if len(record["sites"]) < 40:
            record["sites"].append({"file":name,"line":line,"kind":origin})

    def check(path, origin, name, line, dynamic=False):
        if not safe(path):
            add("unsafe",path,origin,name,line)
        elif path.startswith(".godot/"):
            add("generated_cache",path,origin,name,line)
        elif dynamic:
            add("dynamic",path,origin,name,line)
        elif path in corpus.files:
            targets.add(path)
            if kind == "flutter" and path.startswith("assets/") and not _bundled(path,declared):
                add("unbundled",path,origin,name,line)
            else:
                add("present",path,origin,name,line)
        else:
            matches = case.get(path.casefold(),[])
            if matches:
                add("case_mismatch",path,origin,name,line,matching=matches)
            else:
                add("missing",path,origin,name,line)

    config_required = "pubspec.yaml" if kind == "flutter" else "project.godot"
    if config_required not in texts:
        add("missing_config",config_required,"project_config",config_required,None)
    elif config_error:
        add("invalid_config",config_required,"project_config",config_required,None,reason=config_error)
    if kind == "flutter":
        folded_dirs = defaultdict(list)
        for directory in corpus.dirs:
            folded_dirs[directory.casefold()].append(directory)
        nonempty = {PurePosixPath(file).parent.as_posix() for file in corpus.files}
        for path in decl+fonts:
            if not safe(path):
                add("unsafe",path,"pubspec","pubspec.yaml",None)
            elif path.endswith("/"):
                directory = path.rstrip("/")
                if directory not in corpus.dirs:
                    matching = sorted(folded_dirs.get(directory.casefold(),[]))
                    add("case_mismatch_declared_directory" if matching else "missing_declared_directory",
                        path,"pubspec","pubspec.yaml",None,matching=matching)
                elif directory not in nonempty:
                    # Only direct entries are automatically bundled for Flutter asset directories.
                    add("empty_declared_directory",path,"pubspec","pubspec.yaml",None)
            else:
                check(path,"pubspec","pubspec.yaml",None)

    for name,text in texts.items():
        suffix = Path(name).suffix
        if suffix == ".yaml":
            continue
        if suffix == ".import":
            imports += 1
            if re.search(r'(?m)^importer\s*=\s*"keep"',text):
                continue
            m = re.search(r'(?m)^source_file\s*=\s*"res://([^"]+)"',text)
            if m and m[1] != name.removesuffix(".import"):
                add("import_source_mismatch",name,"import_source",name,text.count("\n",0,m.start())+1,
                    found_source=m[1],expected_source=name.removesuffix(".import"))
            elif not m:
                add("import_source_unverified",name,"import_source",name,None)
        for target,line,origin,dynamic in refs_for(name,text,kind):
            check(target,origin,name,line,dynamic)
        if kind == "flutter" and name.startswith("assets/audio/voice/") and suffix == ".json":
            try:
                payload = json.loads(text)
                clips = payload.get("clips",{}) if isinstance(payload,dict) else {}
            except json.JSONDecodeError:
                add("invalid_manifest",name,"voice_catalog",name,None)
                clips = {}
            iterable = clips.values() if isinstance(clips,dict) else clips if isinstance(clips,list) else ()
            for record in iterable:
                if not isinstance(record,dict):
                    continue
                clip = record.get("id")
                if isinstance(clip,str) and re.fullmatch(r"[-a-zA-Z0-9_]+",clip):
                    check(str(PurePosixPath(name).parent/f"{clip}.m4a"),"voice_catalog",name,None)
    checked_materialization = 0
    if corpus.check_materialization:
        material = targets | {f for f in corpus.files if f.startswith("assets/") and
                              (kind != "flutter" or _bundled(f,declared))}
        for path in sorted(material):
            if Path(path).suffix not in ASSET_EXT:
                continue
            checked_materialization += 1
            state = corpus.local_asset_materialization(path)
            if state != "has_bytes":
                add(state,path,"local_asset_materialization",path,None)
    summary = Counter(k for k,_ in references)
    summary.update(source_files_scanned=len(texts), import_files_checked=imports,
                   source_files_unread=len(corpus.unread), tree_files=len(corpus.files),
                   local_materialization_checked=checked_materialization)
    eligible = {x for x in corpus.files if x.startswith(("assets/","scenes/")) and Path(x).suffix in ASSET_EXT}
    no_literal_ref = sorted(eligible-targets)
    result = {
        "kind":kind,
        "scope":("exact_gitlab_tree_source" if exact else
                 "local_mixed_asset_root_not_release_proof" if corpus.assets_root else
                 "local_workspace_not_release_proof"),
        "ref": corpus.ref,
        "summary": summary,
        "text_source_provenance": corpus.evidence,
        "unread_text_files": corpus.unread,
        "not_directly_referenced_sample": no_literal_ref[:100],
        "not_directly_referenced_count":len(no_literal_ref),
        "not_directly_referenced_meaning":"No exact static match in this scan. Dynamic references, generated imports, asset bundles and native export targets are not proof of unused assets.",
        "references": [v for k,v in sorted(references.items()) if k[0]!="present"],
        "flutter_declarations": {"assets":decl, "fonts":fonts} if kind=="flutter" else None,
        "feature_matrix": route_matrix(kind,texts,corpus),
    }
    return result


def audit_checkout(root, kind):
    return run_audit(Corpus(root,kind))


def gate_issues(report):
    """Keys not safely conflated across severities, call sites or repositories."""
    return {(r["status"],r["path"],site["kind"],site["file"])
            for r in report["references"] if r["status"] in GATE_STATUSES
            for site in r["sites"]}


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--kind", choices=("flutter","godot"),required=True)
    p.add_argument("--root", type=Path,required=True,help="Local checkout source or Git blob cache")
    p.add_argument("--tree", type=Path,help="GitLab recursive tree NDJSON, each record [type,path,blob]")
    p.add_argument("--overlay", type=Path,help="Optional same-pin source blobs downloaded read-only")
    p.add_argument("--ref", help="Exact audited commit id, mandatory with --tree")
    p.add_argument("--json", type=Path, required=True)
    p.add_argument("--assets-root", type=Path, help="Explicit separate local assets directory, e.g. a minimal fixture; never treated as exact release proof")
    p.add_argument("--check-materialization", action="store_true", help="Local only: reject zero bytes and Git LFS pointers in selected assets; does not decode content")
    policy = p.add_mutually_exclusive_group()
    policy.add_argument("--mutation-strict", action="store_true", help="Fail on every static gate issue or unread scanner source")
    policy.add_argument("--baseline", type=Path, help="Fail on new static issue sites relative to a same-kind JSON report or unread scanner sources")
    opt = p.parse_args(argv)
    if opt.tree and not opt.ref:
        p.error("--ref required with --tree")
    if opt.assets_root and (opt.tree or not opt.assets_root.is_dir()):
        p.error("--assets-root requires an existing explicit local directory, without --tree")
    if opt.tree and opt.check_materialization:
        p.error("--check-materialization applies only to actual local files")
    result = run_audit(Corpus(opt.root,opt.kind,opt.tree,opt.overlay,opt.ref,opt.assets_root,opt.check_materialization))
    failed = False
    if opt.mutation_strict or opt.baseline:
        known = set()
        if opt.baseline:
            baseline = json.loads(opt.baseline.read_text())
            if baseline.get("kind") != opt.kind:
                p.error("baseline report must belong to the same project kind")
            known = gate_issues(baseline)
        result["gate_new_issue_sites"] = sorted(gate_issues(result) - known)
        failed = bool(result["gate_new_issue_sites"] or result["unread_text_files"])
    opt.json.write_text(json.dumps(result,ensure_ascii=False,indent=2)+"\n")
    print(opt.kind,opt.ref or "workspace",dict(result["summary"]))
    return int(failed)


if __name__ == "__main__":
    raise SystemExit(main())
