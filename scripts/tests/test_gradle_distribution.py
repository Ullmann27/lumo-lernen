"""Exercise the generated original wrapper without claiming a Gradle/APK run."""
import importlib.util
from pathlib import Path
import stat
import tempfile
import unittest
from unittest.mock import patch

SOURCE = Path(__file__).resolve().parents[1] / "prepare_android.py"
SPEC = importlib.util.spec_from_file_location("gradle_host_preparation", SOURCE)
PREPARE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(PREPARE)

ALL_SHA = "b84e04fa845fecba48551f425957641074fcc00a88a84d2aae5808743b35fc85"
BIN_SHA = "a17ddd85a26b6a7f5ddb71ff8b05fc5104c0202c6e64782429790c933686c806"
BASE = "https\\://services.gradle.org/distributions/gradle-9.1.0-"
TEMPLATE = (
    "# Original generated Flutter wrapper\n"
    "distributionBase=GRADLE_USER_HOME\n"
    "distributionPath=wrapper/dists\n"
    "zipStoreBase=GRADLE_USER_HOME\n"
    "zipStorePath=wrapper/dists\n"
    "distributionUrl=" + BASE + "all.zip\n"
)


class GradleBinaryDistributionTest(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.directory = Path(temporary.name)
        self.root = self.directory / "host"
        self.wrapper = self.root / "android/gradle/wrapper"
        self.wrapper.mkdir(parents=True)
        self.properties = self.wrapper / "gradle-wrapper.properties"
        self.properties.write_text(TEMPLATE)
        self.jar = self.wrapper / "gradle-wrapper.jar"
        self.jar.write_bytes(b"fixture-original-wrapper-not-executable")
        self.launcher = self.root / "android/gradlew"
        self.launcher.write_bytes(b"fixture-original-shell-script")
        self.launcher.chmod(0o755)
        self.original_runtime = {
            self.jar: self.jar.read_bytes(),
            self.launcher: self.launcher.read_bytes(),
        }

    def assert_original_wrapper_retained(self):
        for path, data in self.original_runtime.items():
            self.assertEqual(path.read_bytes(), data)
        self.assertEqual(stat.S_IMODE(self.launcher.stat().st_mode), 0o755)
        self.assertEqual(list(self.root.rglob("*.ok")), [])
        self.assertEqual(list(self.root.rglob("*.lck")), [])

    def rejected_unchanged(self, content, message):
        self.properties.write_text(content)
        before = self.properties.read_bytes()
        with self.assertRaisesRegex(ValueError, message):
            PREPARE.pin_gradle_distribution(self.root)
        self.assertEqual(self.properties.read_bytes(), before)
        self.assert_original_wrapper_retained()

    def test_generated_all_becomes_exact_official_bin_without_replacing_wrapper(self):
        PREPARE.pin_gradle_distribution(self.root)
        actual = self.properties.read_text()
        expected = TEMPLATE.replace(
            "distributionUrl=" + BASE + "all.zip\n",
            "distributionUrl=" + BASE + "bin.zip\n"
            "distributionSha256Sum=" + BIN_SHA + "\n",
        )
        self.assertEqual(actual, expected)
        self.assert_original_wrapper_retained()

    def test_verified_all_checksum_is_replaced_by_the_matching_bin_checksum(self):
        self.properties.write_text(TEMPLATE + "distributionSha256Sum=" + ALL_SHA + "\n")
        PREPARE.pin_gradle_distribution(self.root)
        self.assertNotIn(ALL_SHA, self.properties.read_text())
        self.assertIn("distributionSha256Sum=" + BIN_SHA, self.properties.read_text())

    def test_existing_bin_without_checksum_gets_the_official_pin(self):
        self.properties.write_text(TEMPLATE.replace("all.zip", "bin.zip"))
        PREPARE.pin_gradle_distribution(self.root)
        self.assertIn("distributionSha256Sum=" + BIN_SHA, self.properties.read_text())

    def test_prepared_properties_are_byte_idempotent_and_preserve_mode(self):
        self.properties.chmod(0o640)
        PREPARE.pin_gradle_distribution(self.root)
        first = self.properties.read_bytes()
        PREPARE.pin_gradle_distribution(self.root)
        self.assertEqual(self.properties.read_bytes(), first)
        self.assertEqual(stat.S_IMODE(self.properties.stat().st_mode), 0o640)
        self.assert_original_wrapper_retained()

    def test_comments_other_properties_and_crlf_survive(self):
        original = TEMPLATE.replace("\n", "\r\n")
        original += "! keep original timeout\r\nnetworkTimeout=10000\r\n"
        self.properties.write_bytes(original.encode())
        PREPARE.pin_gradle_distribution(self.root)
        actual = self.properties.read_bytes()
        self.assertIn(b"! keep original timeout\r\nnetworkTimeout=10000\r\n", actual)
        self.assertNotIn(b"\n", actual.replace(b"\r\n", b""))
        self.assert_original_wrapper_retained()

    def test_other_version_protocol_host_or_query_is_rejected(self):
        for changed in (
            BASE.replace("9.1.0", "9.2.0") + "all.zip",
            BASE.replace("https", "http") + "all.zip",
            BASE.replace("services.gradle.org", "example.invalid") + "all.zip",
            BASE + "all.zip?token=fixture",
            "file:/tmp/gradle-9.1.0-bin.zip",
        ):
            with self.subTest(url=changed):
                self.rejected_unchanged(
                    "distributionUrl=" + changed + "\n", "official Gradle 9.1.0")

    def test_contradictory_or_empty_checksum_rejects_before_mutation(self):
        for kind, value in (("all", BIN_SHA), ("bin", ALL_SHA), ("all", "0" * 64),
                            ("bin", ""), ("bin", BIN_SHA.upper())):
            with self.subTest(kind=kind, checksum=value):
                self.rejected_unchanged(
                    "distributionUrl=" + BASE + kind + ".zip\n"
                    "distributionSha256Sum=" + value + "\n", "contradicts")

    def test_duplicate_effective_assignments_are_rejected(self):
        for suffix in (
            "distributionUrl=" + BASE + "all.zip\n",
            "  distributionUrl = " + BASE + "bin.zip\n",
            "distributionSha256Sum=" + ALL_SHA + "\n"
            "distributionSha256Sum=" + ALL_SHA + "\n",
        ):
            with self.subTest(suffix=suffix):
                self.rejected_unchanged(TEMPLATE + suffix, "Duplicate")

    def test_escaped_keys_continuations_and_non_generated_assignments_are_rejected(self):
        for suffix in (
            r"distribution\u0055rl=https\://example.invalid/gradle.zip" + "\n",
            "distributionUrl=first" + "\\" + "\n second\n",
            "distributionUrl: " + BASE + "all.zip\n",
            "distributionUrl " + BASE + "all.zip\n",
        ):
            with self.subTest(suffix=suffix):
                self.rejected_unchanged(TEMPLATE + suffix, "syntax")

    def test_missing_url_or_missing_properties_does_not_create_a_wrapper(self):
        self.rejected_unchanged("distributionBase=GRADLE_USER_HOME\n", "URL is missing")
        self.properties.unlink()
        with self.assertRaisesRegex(ValueError, "properties are missing"):
            PREPARE.pin_gradle_distribution(self.root)
        self.assertFalse(self.properties.exists())
        self.assert_original_wrapper_retained()

    def test_symlinked_properties_and_parent_cannot_write_outside_host(self):
        external = self.directory / "external.properties"
        external.write_text(TEMPLATE)
        self.properties.unlink()
        self.properties.symlink_to(external)
        with self.assertRaisesRegex(ValueError, "inside the host"):
            PREPARE.pin_gradle_distribution(self.root)
        self.assertEqual(external.read_text(), TEMPLATE)
        self.properties.unlink()
        moved = self.directory / "external-wrapper"
        self.wrapper.rename(moved)
        (moved / "gradle-wrapper.properties").write_text(TEMPLATE)
        self.wrapper.symlink_to(moved, target_is_directory=True)
        with self.assertRaisesRegex(ValueError, "inside the host"):
            PREPARE.pin_gradle_distribution(self.root)
        self.assertEqual((moved / "gradle-wrapper.properties").read_text(), TEMPLATE)

    def test_failed_atomic_replacement_keeps_original_properties_and_cleans_own_temp(self):
        before = self.properties.read_bytes()
        with patch.object(PREPARE.os, "replace", side_effect=OSError("fixture ENOSPC")):
            with self.assertRaisesRegex(OSError, "ENOSPC"):
                PREPARE.pin_gradle_distribution(self.root)
        self.assertEqual(self.properties.read_bytes(), before)
        self.assertEqual(list(self.wrapper.glob(".lumo-gradle-*")), [])
        self.assert_original_wrapper_retained()

    def test_actual_prepare_rejects_wrong_wrapper_before_manifest_or_key_changes(self):
        self.properties.write_text(TEMPLATE.replace("9.1.0", "9.2.0"))
        before = self.properties.read_bytes()
        key_directory = self.directory / "unused-key-directory"
        with self.assertRaisesRegex(ValueError, "official Gradle 9.1.0"):
            PREPARE.prepare(self.root, key_directory)
        self.assertEqual(self.properties.read_bytes(), before)
        self.assertFalse(key_directory.exists())
        self.assertFalse((self.root / "android/app").exists())


if __name__ == "__main__":
    unittest.main()

