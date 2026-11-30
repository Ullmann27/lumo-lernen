"""Publication-boundary regressions; byte fixtures are not Android APKs."""
import hashlib
import importlib.util
import json
from pathlib import Path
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
