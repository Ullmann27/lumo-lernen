"""Verify the private Premium launch guard without a network or APK build."""

import os
from pathlib import Path
import subprocess
import tempfile
import unittest


GUARD = Path(__file__).resolve().parents[1] / 'verify_internal_premium_candidate.sh'
BRANCH = 'integration/lumo-2134-lernreise-20261208'
ORIGIN = 'https://gitlab.com/continuum-devicce-ai-group1/lumo-lernen.git'
CONTEXT = ('CI', 'CI_PROJECT_ID', 'CI_COMMIT_BRANCH', 'GITLAB_CI', 'GITHUB_ACTIONS',
           'LUMO_INTERNAL_PREMIUM_LOCAL')


class PrivatePremiumCandidateTests(unittest.TestCase):
    def setUp(self):
        work = tempfile.TemporaryDirectory()
        self.addCleanup(work.cleanup)
        self.root = Path(work.name)
        self.git('init', '-q', '-b', BRANCH)
        self.git('-c', 'user.name=Guard Test', '-c', 'user.email=test@example.invalid',
                 'commit', '-qm', 'Fixture', '--allow-empty')
        self.git('remote', 'add', 'origin', ORIGIN)
        self.git('update-ref', f'refs/remotes/origin/{BRANCH}', 'HEAD')

    def git(self, *args):
        subprocess.run(['git', *args], cwd=self.root, check=True, capture_output=True)

    def guard(self, code='2134', **overlay):
        env = {name: value for name, value in os.environ.items() if name not in CONTEXT}
        return subprocess.run(['bash', str(GUARD), '0.15.23', code],
                              cwd=self.root, env={**env, **overlay},
                              check=False, capture_output=True, text=True)

    def test_owner_opt_in_for_clean_private_checkout(self):
        self.assertEqual(self.guard(LUMO_INTERNAL_PREMIUM_LOCAL='1').returncode, 0)
        self.assertNotEqual(self.guard().returncode, 0)
        self.assertNotEqual(self.guard(code='2133', LUMO_INTERNAL_PREMIUM_LOCAL='1').returncode, 0)

    def test_dirty_checkout_wrong_origin_or_missing_ref_fail(self):
        (self.root / 'unsaved.txt').write_text('leave me alone', encoding='utf-8')
        self.assertIn('unchanged checkout',
                      self.guard(LUMO_INTERNAL_PREMIUM_LOCAL='1').stderr)
        (self.root / 'unsaved.txt').unlink()
        self.git('remote', 'set-url', 'origin', 'https://github.com/Ullmann27/lumo-lernen.git')
        self.assertIn('approved private',
                      self.guard(LUMO_INTERNAL_PREMIUM_LOCAL='1').stderr)
        self.git('remote', 'set-url', 'origin', ORIGIN)
        self.git('update-ref', '-d', f'refs/remotes/origin/{BRANCH}')
        self.assertIn('fetch the private branch',
                      self.guard(LUMO_INTERNAL_PREMIUM_LOCAL='1').stderr)

    def test_only_bound_gitlab_ci_receives_the_flag(self):
        bound = dict(CI='true', GITLAB_CI='true', CI_PROJECT_ID='88341389',
                     CI_COMMIT_BRANCH=BRANCH)
        self.assertEqual(self.guard(**bound).returncode, 0)
        self.assertNotEqual(self.guard(**{**bound, 'CI_COMMIT_BRANCH': 'main'}).returncode, 0)
        self.assertNotEqual(self.guard(**{**bound, 'CI_PROJECT_ID': '99999'}).returncode, 0)
        self.assertNotEqual(self.guard(**bound, LUMO_INTERNAL_PREMIUM_LOCAL='1').returncode, 0)
        self.assertNotEqual(self.guard(GITHUB_ACTIONS='true',
                                       LUMO_INTERNAL_PREMIUM_LOCAL='1').returncode, 0)


class PrivatePremiumCandidate2135Tests(unittest.TestCase):
    """2135 (Abschluss 8.12.2026) is bound to its own private build branch only."""

    def run_guard(self, code, branch):
        env = {name: value for name, value in os.environ.items() if name not in CONTEXT}
        env.update(CI='true', GITLAB_CI='true', CI_PROJECT_ID='88341389', CI_COMMIT_BRANCH=branch)
        return subprocess.run(['bash', str(GUARD), '0.15.23', code], env=env,
                              check=False, capture_output=True, text=True)

    def test_2135_only_on_its_branch(self):
        own = 'integration/lumo-2135-abschluss-20261208'
        self.assertEqual(self.run_guard('2135', own).returncode, 0)
        self.assertNotEqual(self.run_guard('2135', BRANCH).returncode, 0)
        self.assertNotEqual(self.run_guard('2134', own).returncode, 0)
        self.assertNotEqual(self.run_guard('2136', own).returncode, 0)

    def test_2136_only_on_its_branch(self):
        own = 'integration/lumo-2136-portal-20261208'
        self.assertEqual(self.run_guard('2136', own).returncode, 0)
        self.assertNotEqual(self.run_guard('2136', 'integration/lumo-2135-abschluss-20261208').returncode, 0)
        self.assertNotEqual(self.run_guard('2135', own).returncode, 0)
        self.assertNotEqual(self.run_guard('2137', own).returncode, 0)
