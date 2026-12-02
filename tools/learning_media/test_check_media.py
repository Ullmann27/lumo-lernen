import hashlib
import tempfile
import unittest
from pathlib import Path
from PIL import Image
from check_media import audit, inspect, safe_asset, evidence_issues, indexed


class MediaTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.item = {'id': 'paper', 'asset': 'assets/lumo_design/task_objects/story3d_k3_papier.webp'}
        self.path = self.root / self.item['asset']
        self.path.parent.mkdir(parents=True)

    def image(self, size=(768, 576), fmt='WEBP'):
        Image.new('RGB', size, (20, 40, 100)).save(self.path, format=fmt)

    def evidence(self):
        return dict(id='paper', sha256=hashlib.sha256(self.path.read_bytes()).hexdigest(),
                    tool='fixture', tool_version='1', prompt='Test fixture',
                    rights_basis='test data only', rights_source_url='https://example.com/fixture',
                    created_on='2026-01-01', reviewer='fixture', count_safe=True,
                    style_match=True, rights_reviewed=True)

    def test_missing(self):
        self.assertEqual(inspect(self.root, self.item, None)['status'], 'missing')

    def test_wrong_dimensions(self):
        self.image((320, 240))
        self.assertIn('unexpected_dimensions', inspect(self.root, self.item, None)['issues'])

    def test_wrong_format(self):
        self.image(fmt='PNG')
        self.assertIn('not_webp', inspect(self.root, self.item, None)['issues'])

    def test_invalid_image(self):
        self.path.write_bytes(b'bad image')
        self.assertEqual(inspect(self.root, self.item, None)['status'], 'invalid')

    def test_review_required(self):
        self.image()
        self.assertEqual(inspect(self.root, self.item, None)['status'], 'review_pending')

    def test_complete_evidence(self):
        self.image()
        report = audit(self.root, {'items': [self.item]}, {'items': [self.evidence()]})
        self.assertTrue(report['ready_for_manual_acceptance'])

    def test_original_identity_requires_matching_inputs_and_manual_review(self):
        self.image()
        refs = {'fox_avatar.png': 'a' * 40, 'fox_point_side.png': 'b' * 40}
        record = self.evidence()
        manifest = {'items': [dict(self.item, reference_files=list(refs))],
                    'identity_policy': {'required': True, 'reference_files': [
                        {'path': path, 'git_blob_sha': sha} for path, sha in refs.items()]}}
        def status():
            return audit(self.root, manifest, {'items': [record]})['items'][0]['status']
        self.assertEqual(status(), 'review_pending')
        record['input_reference_blobs'] = refs
        self.assertEqual(status(), 'review_pending')
        record['original_identity_reviewed'] = True
        self.assertEqual(status(), 'evidence_complete')
        record['input_reference_blobs'] = dict(refs, **{'fox_avatar.png': 'c' * 40})
        self.assertEqual(status(), 'review_pending')
        manifest['items'][0]['reference_files'].pop()
        with self.assertRaises(ValueError):
            status()

    def test_digest_change(self):
        self.image()
        evidence = self.evidence()
        evidence['sha256'] = '0' * 64
        self.assertIn('sha256_mismatch', inspect(self.root, self.item, evidence)['issues'])

    def test_count_flag_required(self):
        self.image()
        evidence = self.evidence()
        evidence['count_safe'] = False
        self.assertIn('count_safe_not_confirmed', inspect(self.root, self.item, evidence)['issues'])

    def test_path_escape(self):
        with self.assertRaises(ValueError):
            safe_asset(self.root, '../secret.webp')

    def test_duplicate_ids(self):
        with self.assertRaises(ValueError):
            indexed([self.item, self.item])

    def test_unknown_provenance(self):
        report = audit(self.root, {'items': [self.item]}, {'items': [{'id': 'other'}]})
        self.assertFalse(report['ready_for_manual_acceptance'])
        self.assertEqual(report['unknown_provenance_ids'], ['other'])

    def test_size_budget(self):
        self.path.write_bytes(b'x' * (160 * 1024 + 1))
        self.assertIn('byte_budget_exceeded', inspect(self.root, self.item, None)['issues'])


if __name__ == '__main__':
    unittest.main()
