import hashlib
import importlib.util
import json
from pathlib import Path
import tempfile
import unittest

import fitz


spec = importlib.util.spec_from_file_location(
    "import_lumo_news", Path(__file__).resolve().parents[1] / "import_lumo_news.py")
news = importlib.util.module_from_spec(spec)
spec.loader.exec_module(news)


class ImportLumoNewsTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.dest = self.root / 'news'
        self.pdf = self.root / "sample.pdf"
        with fitz.open() as doc:
            p = doc.new_page(width=100, height=142)
            p.insert_text((8, 24), "Ein schönes Heft")
            doc.save(self.pdf)

    def test_append_preserves_old_pages_and_catalog_record(self):
        news.append_issue(self.pdf, self.dest, 1, "2026-12-06", "Erstausgabe")
        cover = self.dest / "w001_p01.jpg"
        old = cover.read_bytes()
        catalog = self.dest / "catalog.json"
        issue = json.loads(catalog.read_text())["issues"][0]
        self.assertEqual(issue["pdf_sha256"], hashlib.sha256(self.pdf.read_bytes()).hexdigest())
        self.assertIn("schönes Heft", issue["pages"][0])
        news.append_issue(self.pdf, self.dest, 2, "2026-12-11", "Zweite Ausgabe")
        self.assertEqual(cover.read_bytes(), old)
        self.assertEqual(json.loads(catalog.read_text())["issues"][0], issue)
        self.assertTrue((self.dest / "w002_p01.jpg").is_file())

    def test_duplicate_and_gap_are_nowrites(self):
        news.append_issue(self.pdf, self.dest, 1, "2026-12-06", "Erstausgabe")
        catalog = self.dest / "catalog.json"
        snapshot = catalog.read_bytes()
        for bad in [1, 3]:
            with self.assertRaises(ValueError):
                news.append_issue(self.pdf, self.dest, bad, "2026-12-11", "nein")
        self.assertEqual(catalog.read_bytes(), snapshot)
        self.assertEqual(len(list(self.dest.glob("*.jpg"))), 1)

    def test_blank_page_does_not_replace_catalog(self):
        news.append_issue(self.pdf, self.dest, 1, "2026-12-06", "Erstausgabe")
        snapshot = (self.dest / "catalog.json").read_bytes()
        blank = self.root / "blank.pdf"
        with fitz.open() as doc:
            doc.new_page()
            doc.save(blank)
        with self.assertRaisesRegex(ValueError, "keinen lesbaren Text"):
            news.append_issue(blank, self.dest, 2, "2026-12-11", "leer")
        self.assertEqual((self.dest / "catalog.json").read_bytes(), snapshot)
        self.assertEqual(len(list(self.dest.glob("*.jpg"))), 1)


if __name__ == '__main__':
    unittest.main()
