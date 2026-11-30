"""Contract of the GitHub-independent Android entry point and its Godot download."""
import os
import re
import subprocess
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PORTABLE = ROOT / 'scripts/portable-android.sh'
GODOT = ROOT / 'scripts/install_godot_for_build.sh'


def run(*args, env=None):
    return subprocess.run(['bash', str(PORTABLE), *args], cwd=ROOT, env=env,
                          capture_output=True, text=True, timeout=300)


class PortableAndroidTests(unittest.TestCase):
    def test_scripts_parse(self):
        for script in (PORTABLE, GODOT):
            with self.subTest(script=script.name):
                subprocess.run(['bash', '-n', str(script)], check=True)

    def test_unknown_mode_prints_usage(self):
        result = run('build-everything')
        self.assertEqual(result.returncode, 2)
        self.assertIn('doctor|tests|godot-tests|preview-apk', result.stderr)

    def test_invalid_local_profile_fails_before_doctor_or_build(self):
        for value in ('', 'true', '2'):
            with self.subTest(value=value):
                result = run('preview-apk', env=dict(os.environ, LUMO_LOCAL_ARM64=value))
                self.assertEqual(result.returncode, 2)
                self.assertIn('LUMO_LOCAL_ARM64 must be 0 or 1', result.stderr)
                self.assertNotIn('[doctor]', result.stdout)

    def test_arm64_refuses_an_explicit_universal_setting(self):
        result = run('preview-apk', env=dict(os.environ, LUMO_LOCAL_ARM64='1', LUMO_SPLIT_PER_ABI='0'))
        self.assertEqual(result.returncode, 2)
        self.assertIn('conflicts with LUMO_SPLIT_PER_ABI=0', result.stderr)
        self.assertNotIn('[doctor]', result.stdout)

    def test_doctor_reports_a_missing_sdk_and_builds_nothing(self):
        env = dict(os.environ, ANDROID_SDK_ROOT='/nonexistent/lumo-sdk', ANDROID_HOME='')
        result = run('doctor', env=env)
        self.assertEqual(result.returncode, 3, result.stdout + result.stderr)
        self.assertIn('[doctor] FAIL  ANDROID_SDK_ROOT or ANDROID_HOME', result.stdout)
        self.assertIn('nothing was built', result.stderr)

    def test_preview_build_runs_every_gate_before_and_after_the_apk(self):
        body = PORTABLE.read_text()
        preview = body[body.index('  preview-apk)'):]
        order = ['doctor android', 'clean_source', 'run_tests', 'run_godot_tests',
                 'install_ndk_for_build.sh', 'build_unified_apk.sh', 'verify_unified_apk.py',
                 'source_unchanged build', 'write_evidence']
        positions = [preview.index(step) for step in order]
        self.assertEqual(positions, sorted(positions))
        self.assertIn("'device_test': 'NOT EXECUTED", body)

    def test_arm64_uses_the_source_bound_single_package_gate_after_verification(self):
        body = PORTABLE.read_text().split('  preview-apk)', 1)[1]
        start = body.index('if [[ "$local_arm64" == 1 ]]')
        local = body[start:body.index('elif [[ "$split_apks" == 1 ]]', start)]
        self.assertLess(local.index('verify_unified_apk.py'), local.index('verify_test_apk_candidate.py arm64-package'))
        self.assertIn('--expected-commit "$original_head"', local)
        self.assertIn('--out "$evidence_dir/candidate-identity.json"', local)
        self.assertNotIn('--extract-pck', local)
        self.assertNotIn('dist/x86_64', local)

    def test_godot_archive_is_checked_before_it_is_unpacked(self):
        body = GODOT.read_text()
        self.assertRegex(body, re.compile(r"GODOT_ZIP_SHA256='[0-9a-f]{64}'"))
        self.assertLess(body.index('sha256sum -c'), body.index('unzip -qo'))


if __name__ == '__main__':
    unittest.main()
