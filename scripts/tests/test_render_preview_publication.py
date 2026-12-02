"""Publication-boundary regressions; byte fixtures are not Android APKs."""
import hashlib
import importlib.util
import json
from pathlib import Path
import shutil
import tempfile
import unittest

SPEC = importlib.util.spec_from_file_location('publish_render_preview', Path(__file__).parents[1] / 'publish_render_preview.py')
MODULE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MODULE)
HEAD = 'a' * 40


class PublicationTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.dist = self.root / 'dist'
        (self.dist / 'candidates').mkdir(parents=True)
        content = b'publication fixture, not an Android APK'
        (self.dist / 'Lumo-Lernen-Neu.apk').write_bytes(content)
        self.proof = {'sha256': hashlib.sha256(content).hexdigest(), 'bytes': len(content),
                      'flutter_source_commit': HEAD, 'tracked_source_clean': True,
                      'package': 'dev.ullmann.lumo.lumo_lernen.coachpreview', 'abis': ['arm64-v8a'],
                      'signingCertificateSha256': 'b' * 64, 'versionName': '0.15.23', 'versionCode': 2110}
        self.evidence = {'flutter_source_commit': HEAD, 'candidate_identity': {'file': 'candidate-identity.json'},
                         'tests': {'host_suite': {'status': 'passed'}, 'native_source_suite': {'status': 'passed'}},
                         'apks': [dict(self.proof)], 'device_test': 'NOT EXECUTED'}
        self.save()

    def save(self):
        (self.dist / 'BUILD-PROVENANCE.json').write_text(json.dumps(self.proof))
        (self.dist / 'candidates/PORTABLE-BUILD-EVIDENCE.json').write_text(json.dumps(self.evidence))

    def test_verified_byte_identity_keeps_device_acceptance_open(self):
        status = MODULE.publish(self.root, HEAD)
        self.assertEqual(status['device_acceptance'], 'not_verified')
        self.assertFalse(status['play_release'])
        files = {p.name for p in (self.root / 'render-apk-public').iterdir()}
        self.assertEqual(len(files), 6)
        self.assertNotIn('private-key', files)

    def test_wrong_bytes_are_not_published(self):
        (self.dist / 'Lumo-Lernen-Neu.apk').write_bytes(b'changed')
        with self.assertRaisesRegex(ValueError, 'mismatch'):
            MODULE.publish(self.root, HEAD)
        self.assertFalse((self.root / 'render-apk-public').exists())

    def test_stale_source_and_wrong_package_are_rejected(self):
        for field, value in [('flutter_source_commit', 'c' * 40), ('package', 'wrong.package'),
                             ('tracked_source_clean', False), ('abis', ['x86_64'])]:
            with self.subTest(field=field):
                old = self.proof[field]
                self.proof[field] = value
                self.save()
                with self.assertRaises(ValueError):
                    MODULE.publish(self.root, HEAD)
                self.proof[field] = old

    def test_incomplete_or_failed_source_suites_are_rejected(self):
        self.evidence['tests']['native_source_suite']['status'] = 'failed'
        self.save()
        with self.assertRaisesRegex(ValueError, 'suite'):
            MODULE.publish(self.root, HEAD)

    def test_prior_output_survives_accidental_second_publication(self):
        MODULE.publish(self.root, HEAD)
        before = (self.root / 'render-apk-public/status.json').read_bytes()
        with self.assertRaisesRegex(ValueError, 'already exists'):
            MODULE.publish(self.root, HEAD)
        self.assertEqual((self.root / 'render-apk-public/status.json').read_bytes(), before)

    def publish_copy(self, head=HEAD, content=None):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            shutil.copytree(self.dist, root / 'dist')
            proof = dict(self.proof, flutter_source_commit=head)
            evidence = dict(self.evidence, flutter_source_commit=head)
            if content is not None:
                (root / 'dist/Lumo-Lernen-Neu.apk').write_bytes(content)
                proof.update(sha256=hashlib.sha256(content).hexdigest(), bytes=len(content))
            evidence['apks'] = [dict(proof)]
            (root / 'dist/BUILD-PROVENANCE.json').write_text(json.dumps(proof))
            (root / 'dist/candidates/PORTABLE-BUILD-EVIDENCE.json').write_text(json.dumps(evidence))
            return MODULE.publish(root, head)

    def test_download_name_binds_version_source_and_exact_apk_bytes(self):
        status = MODULE.publish(self.root, HEAD)
        expected = f"Lumo-Lernen-0.15.23-2110-{HEAD[:12]}-{self.proof['sha256']}-arm64-preview.apk"
        self.assertEqual(status['apk'], expected)
        published = self.root / 'render-apk-public'
        self.assertEqual((published / expected).read_bytes(), (self.dist / 'Lumo-Lernen-Neu.apk').read_bytes())
        self.assertIn(f'href="{expected}"', (published / 'index.html').read_text())
        self.assertEqual((published / 'SHA256SUMS.txt').read_text(), f"{self.proof['sha256']}  {expected}\n")
        self.assertFalse((published / 'Lumo-Lernen-Neu.apk').exists())

    def test_a_different_source_never_reuses_the_download_name(self):
        first = self.publish_copy()
        second = self.publish_copy(head='c' * 40)
        self.assertNotEqual(first['apk'], second['apk'])

    def test_different_apk_bytes_never_reuse_the_download_name(self):
        first = self.publish_copy()
        second = self.publish_copy(content=b'different explicitly synthetic publication fixture')
        self.assertNotEqual(first['apk'], second['apk'])

    def test_unsafe_or_missing_version_identity_is_rejected_before_publication(self):
        for field, value in [('versionName', '../escape'), ('versionName', ''),
                             ('versionName', None), ('versionCode', True),
                             ('versionCode', 0), ('versionCode', '2110')]:
            with self.subTest(field=field, value=value), tempfile.TemporaryDirectory() as directory:
                root = Path(directory)
                shutil.copytree(self.dist, root / 'dist')
                proof = dict(self.proof)
                proof[field] = value
                (root / 'dist/BUILD-PROVENANCE.json').write_text(json.dumps(proof))
                with self.assertRaisesRegex(ValueError, 'version identity'):
                    MODULE.publish(root, HEAD)
                self.assertFalse((root / 'render-apk-public').exists())
