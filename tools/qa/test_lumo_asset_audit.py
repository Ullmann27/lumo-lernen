import json
from pathlib import Path
import tempfile
import unittest

from lumo_asset_audit import Corpus, audit_checkout, gate_issues, main, run_audit


class LumoAuditMutationTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)

    def put(self, path, text="x"):
        f = self.root / path
        f.parent.mkdir(parents=True, exist_ok=True)
        f.write_text(text)
        return f

    def audit(self, kind):
        return audit_checkout(self.root, kind)

    def test_flutter_delete_mutation_and_wrong_case(self):
        self.put("pubspec.yaml", "flutter:\n  assets:\n    - assets/images/\n")
        target = self.put("assets/images/fox.png")
        self.put("lib/main.dart", """Widget build() => Image.asset('assets/images/fox.png');
          // Image.asset('assets/images/comment.png');
          final example = "https://example.com";  // path comment
          String track(String name) => 'assets/images/$name.png';
          String other(String name) => 'assets/images/' + name;
        """)
        before = self.audit("flutter")
        self.assertEqual(before["summary"]["missing"], 0)
        self.assertGreaterEqual(before["summary"]["dynamic"], 2)
        target.rename(target.with_name("Fox.png"))
        changed = self.audit("flutter")
        self.assertEqual(changed["summary"]["case_mismatch"], 1)
        self.assertEqual(changed["summary"]["missing"], 0)
        target.with_name("Fox.png").unlink()
        deleted = self.audit("flutter")
        self.assertEqual(deleted["summary"]["missing"], 1)

    def test_flutter_direct_child_and_music_conventions(self):
        self.put("pubspec.yaml", "flutter:\n  assets:\n    - assets/audio/\n")
        self.put("assets/audio/music/music.ogg")
        self.put("lib/main.dart", "final m = AssetSource('audio/music/music.ogg');")
        result = self.audit("flutter")
        self.assertEqual(result["summary"]["unbundled"], 1)
        self.put("pubspec.yaml", "flutter:\n  assets:\n    - assets/audio/music/\n")
        self.assertEqual(self.audit("flutter")["summary"]["unbundled"], 0)

    def test_godot_import_references_and_route_matrix(self):
        self.put("project.godot", 'run/main_scene="res://scenes/start.tscn"')
        self.put("scenes/start.tscn", '''[gd_scene load_steps=2 format=3]
[ext_resource type="Texture2D" path="res://assets/Fox.png" id="1"]
''')
        self.put("assets/Fox.png")
        self.put("assets/Fox.png.import", '''[remap]
path="res://.godot/imported/Fox.png-aaa.ctex"
[deps]
source_file="res://assets/Fox.png"
dest_files=["res://.godot/imported/Fox.png-aaa.ctex"]
''')
        self.put("scripts/app/scene_router.gd", """
const SCENES = {"home": "res://scenes/start.tscn", "gone": "res://scenes/gone.tscn"}
var scratch = "res://assets/%s.png" % name
# var comment = "res://not/checked.png"
""")
        result = self.audit("godot")
        self.assertEqual(result["summary"]["missing"], 1)
        self.assertEqual(result["summary"]["dynamic"], 1)
        self.assertEqual(result["summary"]["generated_cache"], 1)
        self.assertEqual(result["summary"]["import_files_checked"], 1)
        rows = {r["id"]:r for r in result["feature_matrix"] if r["kind"] == "godot_scene"}
        self.assertEqual(rows["home"]["source_present"], "yes")
        self.assertEqual(rows["gone"]["source_present"], "no")
        self.assertEqual(rows["home"]["restart"], "not_run")
        self.put("assets/Fox.png.import", '[deps]\nsource_file="res://assets/fox.png"')
        self.assertEqual(self.audit("godot")["summary"]["import_source_mismatch"], 1)

    def test_host_allowlist_does_not_infer_expedition_from_scene_file(self):
        self.put("scenes/learning/space_expedition.tscn")
        bridge = '''
if options["scene"] == "settlement":
    pass
elif (
    options["scene"]
    not in ["kart", "expedition"]
):
    options["scene"] = "kart"
'''
        self.put("scripts/systems/host_bridge.gd", bridge)
        def enabled():
            return {r["id"]:r["gate"] for r in self.audit("godot")["feature_matrix"]
                    if r["kind"] == "native_host_scene"}
        self.assertEqual(enabled(), {"settlement":"opt_in", "kart":"allowlist", "expedition":"allowlist"})
        self.put("scripts/systems/host_bridge.gd", bridge.replace(', "expedition"', ""))
        self.assertNotIn("expedition", enabled())

    def test_declared_asset_directory_case_and_missing_entry(self):
        self.put("pubspec.yaml", """flutter:
  assets:
    - assets/Images/
    - assets/no_directory/
    - assets/empty/
""")
        self.put("assets/images/fox.png")
        self.put("assets/empty/albums/item.txt")
        summary = self.audit("flutter")["summary"]
        self.assertEqual(summary["case_mismatch_declared_directory"], 1)
        self.assertEqual(summary["missing_declared_directory"], 1)
        self.assertEqual(summary["empty_declared_directory"], 1)

    def test_explicit_asset_root_is_labelled_mixed_and_no_default_traversal(self):
        self.put("pubspec.yaml", "flutter:\n  assets:\n    - assets/images/fox.png\n")
        separate = self.put("borrowed/images/fox.png").parent.parent
        (self.root / "assets").symlink_to(separate, target_is_directory=True)
        self.assertEqual(self.audit("flutter")["summary"]["missing"], 1)
        mixed = run_audit(Corpus(self.root, "flutter", assets_root=separate))
        self.assertEqual(mixed["summary"]["missing"], 0)
        self.assertEqual(mixed["scope"], "local_mixed_asset_root_not_release_proof")

    def test_baseline_does_not_hide_new_file_referencing_old_missing_path(self):
        self.put("pubspec.yaml", "flutter: {}\n")
        self.put("lib/first.dart", "final f = 'assets/missing.png';")
        known = gate_issues(self.audit("flutter"))
        self.put("lib/second.dart", "final f = 'assets/missing.png';")
        new = gate_issues(self.audit("flutter")) - known
        self.assertEqual(new, {("missing", "assets/missing.png", "resource_literal", "lib/second.dart")})

    def test_cli_writes_reports_and_returns_one_for_failed_strict_gate(self):
        source = self.put("lib/start.dart", "final f = 'assets/lost.mp3';")
        self.put("pubspec.yaml", "flutter: {}\n")
        report = self.root / "report.json"
        opts = ["--kind", "flutter", "--root", str(self.root), "--json", str(report)]
        self.assertEqual(main([*opts, "--mutation-strict"]), 1)
        baseline = self.put("baseline.json", report.read_text())
        self.assertEqual(main([*opts, "--baseline", str(baseline)]), 0)
        source.write_text("final f = 'assets/new.mp3';")
        self.assertEqual(main([*opts, "--baseline", str(baseline)]), 1)
        self.assertEqual(json.loads(report.read_text())["gate_new_issue_sites"][0][1], "assets/new.mp3")

    def test_materialization_is_explicit_and_distinguishes_pointer_zero_and_bytes(self):
        self.put("pubspec.yaml", "flutter:\n  assets:\n    - assets/\n")
        self.put("assets/media.glb", "version https://git-lfs.github.com/spec/v1\noid sha256:abcd\nsize 100\n")
        self.put("assets/broken.ogg", "")
        self.put("assets/real.png", "some bytes; decoder is not part of this test")
        result = run_audit(Corpus(self.root, "flutter", check_materialization=True))
        self.assertEqual(result["summary"]["local_materialization_checked"], 3)
        self.assertEqual(result["summary"]["lfs_pointer_only"], 1)
        self.assertEqual(result["summary"]["empty_asset"], 1)
        self.assertNotIn("lfs_pointer_only", self.audit("flutter")["summary"])

    def test_invalid_yaml_is_an_issue_not_a_traceback(self):
        self.put("pubspec.yaml", "flutter: [[broken\n")
        self.assertEqual(self.audit("flutter")["summary"]["invalid_config"], 1)

    def test_parent_escape_does_not_read(self):
        self.put("pubspec.yaml", "flutter:\n  assets: []\n")
        self.put("lib/main.dart", "final p = 'assets/../skin.png';")
        self.assertEqual(self.audit("flutter")["summary"]["unsafe"], 1)

    def test_comments_do_not_mark_false_missing(self):
        self.put("project.godot", '; icon="res://missing.svg"\n')
        self.put("scripts/app/a.gd", '# preload("res://missing.tscn")\n')
        self.assertEqual(self.audit("godot")["summary"]["missing"], 0)


if __name__ == "__main__":
    unittest.main()
