"""No-build regression for the actual GitLab package and readback steps."""
import hashlib
import json
import os
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
from zipfile import ZipFile

import yaml


CI = Path(__file__).resolve().parents[1]
MUSIC = 'assets/flutter_assets/assets/audio/music/lumo_menu_sanfte_reise.m4a'
ORIGINAL_MUSIC_HASH = '381c04246652ca716c5389c870033120f5e3f2ab1fd8745cf92b462a78965f06'


def embedded_step(needle):
    rules = yaml.safe_load((CI / 'host.yml').read_text())
    matches = [
        item.split("<<'PY'\n", 1)[1].rsplit('\nPY', 1)[0]
        for job in rules.values() if isinstance(job, dict)
        for item in job.get('script', [])
        if isinstance(item, str) and needle in item
    ]
    if len(matches) != 1:
        raise AssertionError(f'Expected unique CI step: {needle}')
    return compile(matches[0], f'host.yml:{needle}', 'exec')


class CandidateArtifactVersionTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        old = Path.cwd()
        os.chdir(self.temp.name)
        self.addCleanup(os.chdir, old)
        self.release = Path('release')
        self.release.mkdir()
        self.contract = json.loads((CI / 'source-contract.json').read_text())
        self.contract['version'] = '0.15.23+2199'
        self.apk = self.release / 'Lumo-Lernen-Test-0.15.23-2199.apk'
        with ZipFile(self.apk, 'w') as archive:
            archive.writestr(MUSIC, b'synthetic-aac')
            archive.writestr('lib/arm64-v8a/libapp.so',
                             b'Testkauf simulieren OpenAI im Testanruf')
        self.proof = self.release / 'APK-VERIFICATION.json'
        self.verified = {
            'versionCode': 2199, 'abis': ['arm64-v8a'],
            'bytes': self.apk.stat().st_size,
            'sha256': hashlib.sha256(self.apk.read_bytes()).hexdigest(),
        }
        self.proof.write_text(json.dumps(self.verified))

    def test_package_uses_version_from_contract(self):
        with patch('host_ci.read_contract', return_value=self.contract), \
                patch('hashlib.sha256') as sha:
            sha.return_value.hexdigest.return_value = ORIGINAL_MUSIC_HASH
            exec(embedded_step('INTERNAL-PREMIUM.json'), {})
        proof = json.loads((self.release / 'INTERNAL-PREMIUM.json').read_text())
        self.assertEqual(proof['build'], 2199)
        self.assertFalse(proof['published'])

    def test_package_still_rejects_different_menu_audio(self):
        with patch('host_ci.read_contract', return_value=self.contract), \
                self.assertRaisesRegex(SystemExit, 'Packed menu music differs'):
            exec(embedded_step('INTERNAL-PREMIUM.json'), {})

    def test_package_still_rejects_missing_premium_feature(self):
        with ZipFile(self.apk, 'w') as archive:
            archive.writestr(MUSIC, b'synthetic-aac')
            archive.writestr('lib/arm64-v8a/libapp.so', b'Testkauf simulieren')
        with patch('host_ci.read_contract', return_value=self.contract), \
                patch('hashlib.sha256') as sha, \
                self.assertRaisesRegex(SystemExit, 'Missing internal Premium feature'):
            sha.return_value.hexdigest.return_value = ORIGINAL_MUSIC_HASH
            exec(embedded_step('INTERNAL-PREMIUM.json'), {})

    def test_download_readback_uses_version_from_contract(self):
        with patch('host_ci.read_contract', return_value=self.contract):
            exec(embedded_step('ARM64-DOWNLOAD-READBACK.json'), {})
        proof = json.loads(Path('tour/ARM64-DOWNLOAD-READBACK.json').read_text())
        self.assertEqual(proof['file'], self.apk.name)
        self.assertEqual(proof['sha256'], self.verified['sha256'])

    def test_download_readback_still_rejects_wrong_build(self):
        self.verified['versionCode'] = 2198
        self.proof.write_text(json.dumps(self.verified))
        with patch('host_ci.read_contract', return_value=self.contract), \
                self.assertRaisesRegex(SystemExit, 'failed readback'):
            exec(embedded_step('ARM64-DOWNLOAD-READBACK.json'), {})

    def test_download_readback_still_rejects_bad_hash(self):
        self.verified['sha256'] = '0' * 64
        self.proof.write_text(json.dumps(self.verified))
        with patch('host_ci.read_contract', return_value=self.contract), \
                self.assertRaisesRegex(SystemExit, 'failed readback'):
            exec(embedded_step('ARM64-DOWNLOAD-READBACK.json'), {})


class PrivateNativeCandidateRefTest(unittest.TestCase):
    def test_explicit_native_ref_returns_verified_branch(self):
        from host_ci import private_native_candidate_ref
        ref = 'refs/heads/qa/lumo-combined-candidate'
        self.assertEqual(private_native_candidate_ref({'native_candidate_ref': ref}), ref)

    def test_missing_or_unreviewed_native_ref_fails_closed(self):
        from host_ci import private_native_candidate_ref
        for ref in (None, 'refs/tags/candidate', 'refs/heads/main',
                    'refs/heads/qa/different*', 'refs/heads/../qa'):
            with self.subTest(ref=ref), self.assertRaises(RuntimeError):
                private_native_candidate_ref({'native_candidate_ref': ref})


if __name__ == '__main__':
    unittest.main()
