import unittest

try:
    from lumo_candidate_preflight import check
except ModuleNotFoundError as e:
    if e.name != 'lumo_candidate_preflight':
        raise
    def check(*args):
        return []

H, G, P = 'a' * 40, 'b' * 40, 'c' * 40
HT, GT = 'd' * 40, 'e' * 40

class CandidatePreflightTests(unittest.TestCase):
    def setUp(self):
        self.identity = {
            'host_commit': H, 'host_tree': HT, 'native_commit': G, 'native_tree': GT,
            'last_delivered_build': 2134, 'build_branch': 'integration/lumo-next',
            'package': 'dev.ullmann.lumo.lumo_lernen.coachpreview',
            'signer_sha256': '9' * 64,
        }
        self.contract = {
            'host_base_commit': H, 'host_base_tree': HT, 'native_commit': G,
            'native_tree': GT, 'version': '0.15.23+2135', 'publish': False,
            'package': self.identity['package'], 'signer_sha256': self.identity['signer_sha256'],
        }
        self.pubspec = 'name: lumo_lernen\nversion: 0.15.23+2135\n'
        self.ci = "    - if: '$CI_COMMIT_BRANCH == \"integration/lumo-next\"'\n"

    def run_check(self):
        return set(check(self.identity, self.contract, self.pubspec, self.ci))

    def test_consistent_candidate(self):
        self.assertEqual(self.run_check(), set())

    def test_previous_native_pin_detected(self):
        self.contract['native_commit'] = P
        self.assertIn('native_commit_mismatch', self.run_check())

    def test_previous_flutter_pin_detected(self):
        self.contract['host_base_commit'] = P
        self.assertIn('host_base_commit_mismatch', self.run_check())

    def test_tree_drift_detected_even_if_commit_matches(self):
        self.contract['native_tree'] = P
        self.contract['host_base_tree'] = P
        self.assertEqual(self.run_check(), {'host_base_tree_mismatch', 'native_tree_mismatch'})

    def test_older_or_equal_build_cannot_replace(self):
        self.contract['version'] = '0.16.0+2134'
        self.pubspec = 'version: 0.16.0+2134'
        self.assertIn('build_number_not_incremented', self.run_check())

    def test_malformed_contract_version_does_not_pass(self):
        self.contract['version'] = '0.15.23+2135.1'
        self.assertIn('invalid_contract_version', self.run_check())

    def test_missing_flutter_version_detected(self):
        self.pubspec = '  version: 0.15.23+2135'
        self.assertIn('flutter_version_mismatch', self.run_check())

    def test_legacy_branch_and_commented_out_candidate_not_counted(self):
        self.ci = '# - if: \'$CI_COMMIT_BRANCH == "integration/lumo-next"\'\n' + self.ci.replace('lumo-next', 'lumo-old')
        self.assertIn('candidate_branch_not_enabled', self.run_check())

    def test_or_can_bypass_branch_restriction(self):
        self.ci = "    - if: '$CI_COMMIT_BRANCH == \"integration/lumo-next\" && $RUN == \"yes\" || $BYPASS == \"yes\"'\n"
        self.assertIn('candidate_branch_not_enabled', self.run_check())

    def test_package_signer_and_publication_locked(self):
        self.contract.update(package='different.app', publish=0, signer_sha256='0'*64)
        self.assertEqual(self.run_check(), {'package_mismatch', 'signer_sha256_mismatch', 'publication_not_disabled'})

    def test_no_default_branch_export(self):
        self.identity['build_branch'] = 'main'
        self.ci = self.ci.replace('integration/lumo-next', 'main')
        self.assertIn('invalid_candidate_branch', self.run_check())

    def test_missing_tree_never_matches_another_missing_tree(self):
        del self.contract['native_tree']
        del self.identity['native_tree']
        self.assertIn('invalid_expected_native_tree', self.run_check())

if __name__ == '__main__':
    unittest.main()
