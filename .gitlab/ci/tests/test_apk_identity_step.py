#!/usr/bin/env python3
"""Run the original identity shell with synthetic Android-tool outputs.

These tests exercise shell failure propagation, not APK cryptography. The real
workflow still invokes apksigner and compares its actual certificate digest.
"""
from __future__ import annotations

import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

import yaml


ROOT = Path(__file__).resolve().parents[3]
STEP_NAME = 'Paketname und Signaturzertifikat gegen die installierte 2082 prüfen'
CERT = 'a6b1ef61bf59db4e0794c742aeb3b5506d130f4d21175c9975140e6acdb80702'
PACKAGE = 'dev.ullmann.lumo.lumo_lernen.coachpreview'


class ApkIdentityShellTests(unittest.TestCase):
    def run_identity(self, *, package=PACKAGE, version='2107', certificate=CERT,
                     aapt_exit='0', signer_exit='0', original_filter=False):
        workflow = yaml.safe_load((ROOT / '.github/workflows/lumo-intelligence-2-0.yml').read_text())
        steps = [row for row in workflow['jobs']['apk']['steps'] if row.get('name') == STEP_NAME]
        self.assertEqual(len(steps), 1)
        script = steps[0]['run']
        if original_filter:
            drained = ('"$BT/aapt" dump badging "$APK" > build-proof/APK-BADGING-FULL.txt\n'
                       "sed -n '1p' build-proof/APK-BADGING-FULL.txt | tee build-proof/APK-BADGING.txt")
            self.assertIn(drained, script)
            script = script.replace(drained,
                '"$BT/aapt" dump badging "$APK" | head -1 | tee build-proof/APK-BADGING.txt', 1)
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            tools = root / 'sdk/build-tools/36.0.0'
            tools.mkdir(parents=True)
            (root / 'release').mkdir()
            (root / 'release/fixture.apk').write_bytes(b'SYNTHETIC SHELL FIXTURE; NOT AN APK')
            (root / 'build-proof').mkdir()
            (root / 'build-proof/CANDIDATE-SOURCE.json').write_text(json.dumps({'versionCode': 2107}))
            aapt = tools / 'aapt'
            aapt.write_text('''#!/usr/bin/env python3
import os, signal, sys
signal.signal(signal.SIGPIPE, signal.SIG_DFL)
os.write(1, ("package: name='%s' versionCode='%s' versionName='0.15.23'\\n" %
             (os.environ['FIXTURE_PACKAGE'], os.environ['FIXTURE_VERSION'])).encode())
for _ in range(512):
    os.write(1, b'large-badging-output:' + b'x' * 65515 + b'\\n')
sys.exit(int(os.environ['FIXTURE_AAPT_EXIT']))
''')
            signer = tools / 'apksigner'
            signer.write_text('''#!/usr/bin/env python3
import os, pathlib, sys
pathlib.Path('signer-called').write_text('yes')
print('Signer #1 certificate SHA-256 digest: ' + os.environ['FIXTURE_CERT'])
sys.exit(int(os.environ['FIXTURE_SIGNER_EXIT']))
''')
            aapt.chmod(0o755)
            signer.chmod(0o755)
            env = {**os.environ, 'ANDROID_SDK_ROOT': str(root / 'sdk'),
                   'LUMO_APK_NAME': 'fixture.apk', 'GITHUB_STEP_SUMMARY': str(root / 'summary.txt'),
                   'FIXTURE_PACKAGE': package, 'FIXTURE_VERSION': version,
                   'FIXTURE_CERT': certificate, 'FIXTURE_AAPT_EXIT': aapt_exit,
                   'FIXTURE_SIGNER_EXIT': signer_exit}
            result = subprocess.run(['bash', '-euo', 'pipefail', '-c', script], cwd=root,
                                    env=env, text=True, capture_output=True, timeout=15)
            badging = root / 'build-proof/APK-BADGING.txt'
            identity = root / 'build-proof/APK-IDENTITY-ABSCHLUSS.txt'
            return result, (root / 'signer-called').exists(), \
                badging.read_text() if badging.exists() else '', \
                identity.read_text() if identity.exists() else ''

    def test_large_badging_completes_and_keeps_exact_identity_checks(self):
        result, called, badging, identity = self.run_identity()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue(called)
        self.assertEqual(len(badging.splitlines()), 1)
        self.assertIn('package=' + PACKAGE, identity)
        self.assertIn('versionCode=2107', identity)
        self.assertIn('cert_sha256=' + CERT, identity)

    def test_original_head_filter_reproduces_sigpipe_141(self):
        result, called, _, identity = self.run_identity(original_filter=True)
        self.assertEqual(result.returncode, 141, result.stderr)
        self.assertFalse(called)
        self.assertEqual(identity, '')

    def test_aapt_failure_is_preserved_before_signature(self):
        result, called, _, identity = self.run_identity(aapt_exit='7')
        self.assertEqual(result.returncode, 7, result.stderr)
        self.assertFalse(called)
        self.assertEqual(identity, '')

    def test_signer_failure_is_preserved(self):
        result, called, _, identity = self.run_identity(signer_exit='2')
        self.assertEqual(result.returncode, 2, result.stderr)
        self.assertTrue(called)
        self.assertEqual(identity, '')

    def test_wrong_package_is_rejected(self):
        result, _, _, identity = self.run_identity(package='example.invalid')
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(identity, '')

    def test_wrong_version_is_rejected(self):
        result, _, _, identity = self.run_identity(version='2082')
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(identity, '')

    def test_wrong_certificate_is_rejected(self):
        result, _, _, identity = self.run_identity(certificate='0' * 64)
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(identity, '')


if __name__ == '__main__':
    unittest.main(verbosity=2)
