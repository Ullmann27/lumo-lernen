import json
import tempfile
import unittest
from pathlib import Path

from PIL import Image

from stage_media import convert, stage
from check_media import inspect


class StageTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.source = self.root / 'export.png'
        self.output = self.root / 'review'
        self.item = {'id': 'paper', 'asset': 'assets/lumo_design/task_objects/story3d_k3_papier.webp'}
        self.manifest = {'items': [self.item]}

    def image(self, size=(1024, 768), mode='RGB'):
        Image.new(mode, size).save(self.source)

    def test_stage_review_only(self):
        self.image()
        report = stage(self.manifest, {'paper': str(self.source)}, self.output)
        self.assertFalse(report['ready_for_production'])
        row = inspect(self.output, self.item, None)
        self.assertEqual(row['status'], 'review_pending')
        self.assertEqual(row['sha256'], report['items'][0]['sha256'])
        self.assertEqual(row['size'], [768, 576])
        self.assertEqual(json.loads((self.output / 'staging_report.json').read_text()), report)

    def test_aspect_ratio(self):
        self.image((1024, 1024))
        with self.assertRaisesRegex(ValueError, 'input_not_4_to_3'):
            convert(self.source)

    def test_small_input(self):
        self.image((640, 480))
        with self.assertRaisesRegex(ValueError, 'input_too_small'):
            convert(self.source)

    def test_transparency(self):
        self.image(mode='RGBA')
        with self.assertRaisesRegex(ValueError, 'transparent_input_requires_review'):
            convert(self.source)

    def test_unknown_id(self):
        self.image()
        with self.assertRaises(ValueError):
            stage(self.manifest, {'bad': str(self.source)}, self.output)
        self.assertFalse(self.output.exists())

    def test_no_overwrite(self):
        self.image()
        self.output.mkdir()
        with self.assertRaises(ValueError):
            stage(self.manifest, {'paper': str(self.source)}, self.output)

    def test_invalid_source_no_output(self):
        self.source.write_bytes(b'broken')
        with self.assertRaises(OSError):
            stage(self.manifest, {'paper': str(self.source)}, self.output)
        self.assertFalse(self.output.exists())


if __name__ == '__main__':
    unittest.main()
