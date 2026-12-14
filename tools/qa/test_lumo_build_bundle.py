"""Offline cross-file checks before a LUMO machine is started."""
from pathlib import Path
import tempfile
import unittest

try:
    from lumo_candidate_preflight import check_build_bundle, read_build_bundle
except ImportError:
    def check_build_bundle(*args):
        return []

    def read_build_bundle(*args):
        return {}, []


class BuildBundleTests(unittest.TestCase):
    def setUp(self):
        self.branch = 'integration/lumo-master'
        self.revision = 'b' * 40
        self.tree = 'e' * 40
        self.repo = 'https://github.com/Ullmann27/lumo-godot.git'
        self.pkg = 'dev.ullmann.lumo.lumo_lernen.coachpreview'
        self.contract = {
            'version': '0.15.23+2135', 'test_request': 100, 'intelligence_request': 49,
            'native_canonical_url': self.repo, 'native_commit': self.revision,
            'native_tree': self.tree, 'package': self.pkg,
            'native_transport_mode': 'gitlab_private_candidate',
            'native_candidate_ref': 'refs/heads/qa/lumo-consolidated',
        }
        self.bundle = {
            'godot': {'repository': self.repo, 'revision': self.revision, 'engine': '4.6.3'},
            'test': {'request': 100, 'version': '0.15.23+2135'},
            'intelligence': {'request': 49, 'version': '0.15.23+2135',
                             'godot_revision': self.revision, 'publish': False},
            'reservations': {'package': self.pkg, 'reservations': [{
                'version': '0.15.23+2135', 'native_commit': self.revision,
                'native_tree': self.tree, 'gitlab_branch': self.branch,
                'binary_exists': False,
            }]},
        }

    def check(self):
        return set(check_build_bundle({'build_branch': self.branch}, self.contract, self.bundle))

    def test_consistent_bundle(self):
        self.assertEqual(self.check(), set())

    def test_old_godot_pin_and_engine(self):
        self.bundle['godot'].update(revision='a'*40, engine='4.4.0')
        self.assertIn('godot_source_mismatch', self.check())

    def test_wrong_version_in_each_request(self):
        for name in ('test', 'intelligence'):
            self.bundle[name]['version'] = '0.15.23+2134'
        self.assertEqual(self.check(), {'test_request_mismatch', 'intelligence_request_mismatch'})

    def test_intelligence_cannot_enable_publish(self):
        self.bundle['intelligence']['publish'] = True
        self.assertIn('intelligence_request_mismatch', self.check())

    def test_boolean_cannot_be_a_request_number(self):
        self.contract['test_request'] = 1
        self.bundle['test']['request'] = True
        self.assertIn('test_request_mismatch', self.check())

    def test_test_request_cannot_enable_publish(self):
        self.bundle['test']['publish'] = True
        self.assertIn('test_request_mismatch', self.check())

    def test_duplicate_android_code_with_different_version_name(self):
        self.bundle['reservations']['reservations'].append({'version': '0.16.0+2135'})
        self.assertIn('version_reservation_missing_or_ambiguous', self.check())

    def test_existing_binary_is_not_new_reservation(self):
        self.bundle['reservations']['reservations'][0]['binary_exists'] = True
        self.assertIn('version_reservation_mismatch', self.check())

    def test_reservation_must_point_to_current_source(self):
        self.bundle['reservations']['reservations'][0]['native_tree'] = 'a' * 40
        self.assertIn('version_reservation_mismatch', self.check())

    def test_missing_or_malformed_files_do_not_pass(self):
        with tempfile.TemporaryDirectory() as work:
            root = Path(work)
            (root / 'config').mkdir()
            (root / 'config' / 'godot-source.json').write_text('[]')
            _, findings = read_build_bundle(root)
        self.assertEqual(set(findings), {'invalid_godot_json', 'invalid_test_json',
                                        'invalid_intelligence_json', 'invalid_reservations_json'})

    def test_native_pin_must_name_private_qa_ref(self):
        self.contract['native_candidate_ref'] = 'refs/heads/main'
        self.assertIn('invalid_native_candidate_ref', self.check())


if __name__ == '__main__':
    unittest.main()
