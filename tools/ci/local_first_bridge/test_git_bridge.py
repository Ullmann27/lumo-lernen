import json
from pathlib import Path
import tempfile
import unittest
from git_bridge import BridgeError, export, import_bundle, sync, git


class BridgeTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.src = self.root / "source"
        self.src.mkdir()
        self.branch = "integration/test"
        git(self.src, "init", "-b", self.branch)
        self.config(self.src)
        self.commit(self.src, "initial")
        self.base = git(self.src, "rev-parse", "HEAD")

    def config(self, repo):
        git(repo, "config", "user.email", "test@example.invalid")
        git(repo, "config", "user.name", "Bridge Test")

    def commit(self, repo, text):
        (repo / "file.txt").write_text(text)
        git(repo, "add", "file.txt")
        git(repo, "commit", "-m", text)

    def newrepo(self, name):
        path = self.root / name
        path.mkdir()
        git(path, "init", "-b", "main")
        return path

    def test_full_transfer(self):
        pack = self.root / "checkpoint"
        m = export(self.src, self.branch, pack, None)
        dest = self.newrepo("dest")
        out = import_bundle(dest, pack, "transfer/review")
        self.assertEqual(out["commit"], self.base)
        self.assertEqual(out["tree"], m["tree"])
        with self.assertRaises(BridgeError):
            import_bundle(dest, pack, "transfer/review")

    def test_incremental_transfer(self):
        dest = self.newrepo("dest")
        pack = self.root / "base"
        export(self.src, self.branch, pack, None)
        import_bundle(dest, pack, "transfer/base")
        self.commit(self.src, "next")
        delta = self.root / "delta"
        m = export(self.src, self.branch, delta, self.base)
        out = import_bundle(dest, delta, "transfer/next")
        self.assertEqual(out["commit"], m["commit"])
        with self.assertRaises(BridgeError):
            import_bundle(self.newrepo("empty"), delta, "transfer/missingbase")

    def test_tamper(self):
        pack = self.root / "checkpoint"
        export(self.src, self.branch, pack, None)
        with (pack / "source.bundle").open("ab") as f:
            f.write(b"tamper")
        with self.assertRaises(BridgeError):
            import_bundle(self.newrepo("dest"), pack, "transfer/tampered")

    def test_dirty_and_main_rejected(self):
        (self.src / "untracked").write_text("not committed")
        with self.assertRaises(BridgeError):
            export(self.src, self.branch, self.root / "dirty", None)
        with self.assertRaises(BridgeError):
            export(self.src, "main", self.root / "main", None)

    def remote_setup(self):
        for name in ("github", "gitlab"):
            p = self.root / name
            p.mkdir()
            git(p, "init", "--bare")
            git(self.src, "remote", "add", name, str(p))

    def test_two_remote_sync(self):
        self.remote_setup()
        self.assertEqual(sync(self.src, self.branch, ["github", "gitlab"], False)["status"], "preflight_only")
        self.assertEqual(sync(self.src, self.branch, ["github", "gitlab"], True)["status"], "identical")
        self.commit(self.src, "new")
        out = sync(self.src, self.branch, ["github", "gitlab"], True)
        self.assertEqual(out["status"], "identical")
        self.assertEqual(out["remote_after"]["github"], out["remote_after"]["gitlab"])

    def test_divergence_no_push(self):
        self.remote_setup()
        sync(self.src, self.branch, ["github", "gitlab"], True)
        other = self.root / "other"
        git(self.root, "clone", "-b", self.branch, str(self.root / "gitlab"), str(other))
        self.config(other)
        self.commit(other, "different")
        git(other, "push", "origin", self.branch)
        self.commit(self.src, "local")
        with self.assertRaises(BridgeError):
            sync(self.src, self.branch, ["github", "gitlab"], True)
        self.assertEqual(git(self.root / "github", "rev-parse", "refs/heads/" + self.branch), self.base)

    def test_ambiguous_push_destination(self):
        self.remote_setup()
        git(self.src, "remote", "set-url", "--push", "github", str(self.root / "gitlab"))
        with self.assertRaises(BridgeError):
            sync(self.src, self.branch, ["github", "gitlab"], True)

    def test_export_inside_checkout_rejected(self):
        with self.assertRaises(BridgeError):
            export(self.src, self.branch, self.src / "export", None)
        self.assertFalse((self.src / "export").exists())

    def test_partial_sync_report(self):
        self.remote_setup()
        hook = self.root / "gitlab" / "hooks" / "pre-receive"
        hook.write_text("#!/bin/sh\nexit 1\n")
        hook.chmod(0o755)
        out = sync(self.src, self.branch, ["github", "gitlab"], True)
        self.assertEqual(out["status"], "partial_or_blocked")
        self.assertEqual(out["remote_after"]["github"], self.base)
        self.assertIsNone(out["remote_after"]["gitlab"])

if __name__ == "__main__":
    unittest.main()
