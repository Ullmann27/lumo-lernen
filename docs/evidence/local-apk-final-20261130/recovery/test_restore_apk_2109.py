"""Small synthetic safety fixtures only; these are not APK or device tests."""

import copy
import hashlib
import json
from pathlib import Path
import struct
import tempfile
import unittest
from unittest import mock
import zipfile
import zlib

import restore_apk_2109 as recovery


def sha(data):
    return hashlib.sha256(data).hexdigest()


def crc(data):
    return "%08x" % (zlib.crc32(data) & 0xffffffff)


class TinyRecoveryFixtures(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory(
            prefix="small-synthetic-", dir=str(Path(__file__).resolve().parent))
        self.addCleanup(self.directory.cleanup)
        self.root = Path(self.directory.name)
        self.payload = b"EXPLICIT SYNTHETIC FIXTURE -- NOT AN APK\n"
        pieces = (self.payload[:19], self.payload[19:])
        self.spec = copy.deepcopy(recovery.SPEC)
        self.spec.update(apk_name="fixture.apk", apk_bytes=len(self.payload),
                         apk_sha256=sha(self.payload))
        parts = []
        offset = 0
        for order, piece in enumerate(pieces, 1):
            parts.append({"order": order, "archive_name": "fixture-part%02d.zip" % order,
                          "entry_name": "fixture.apk.part%02d" % order,
                          "offset_bytes": offset, "bytes": len(piece),
                          "sha256": sha(piece), "crc32": crc(piece)})
            offset += len(piece)
        self.spec["parts"] = parts
        self.checksums = (sha(self.payload) + "  fixture.apk\n").encode()
        self.spec.update(checksums_bytes=len(self.checksums),
                         checksums_sha256=sha(self.checksums), checksums_crc32=crc(self.checksums))
        fields = ("order", "archive_name", "entry_name", "offset_bytes", "bytes", "sha256")
        document = {
            "schema": "lumo.chunked-original-apk-backup/v1",
            "original": {"name": "fixture.apk", "bytes": len(self.payload), "sha256": sha(self.payload)},
            "chunks": [{key: part[key] for key in fields} for part in parts],
            "chunk_count": 2, "chunk_split_offset_bytes": len(pieces[0]),
            "zip_compression": "ZIP_STORED", "private_recovery_backup_only": True,
            "direct_apk_delivery": False, "release_accepted": False,
            "original_checksums": {"archive_entry": recovery.CHECKSUM_MEMBER,
                                   "bytes": len(self.checksums), "sha256": sha(self.checksums)},
        }
        self.manifest = (json.dumps(document, sort_keys=True) + "\n").encode()
        self.spec.update(manifest_bytes=len(self.manifest), manifest_sha256=sha(self.manifest),
                         manifest_crc32=crc(self.manifest))
        self.paths = []
        for part, piece in zip(parts, pieces):
            path = self.root / part["archive_name"]
            with zipfile.ZipFile(path, "w", compression=zipfile.ZIP_STORED) as archive:
                archive.writestr(part["entry_name"], piece)
                archive.writestr(recovery.MANIFEST_MEMBER, self.manifest)
                archive.writestr(recovery.CHECKSUM_MEMBER, self.checksums)
            part.update(archive_bytes=path.stat().st_size, archive_sha256=sha(path.read_bytes()))
            self.paths.append(path)
        self.output = self.root / "recovered.fixture"

    def restore(self, paths=None, verify_only=False):
        return recovery.recover(self.paths if paths is None else paths, self.output,
                                verify_only=verify_only, spec=self.spec)

    def assert_no_temporary_output(self):
        self.assertEqual(list(self.root.glob(".lumo-2109-*.tmp")), [])

    def test_small_atomic_restore_identical_reuse_and_verify_only(self):
        proof = self.restore(verify_only=True)
        self.assertEqual(proof["status"], "VERIFIED")
        self.assertFalse(self.output.exists())
        proof = self.restore()
        self.assertEqual(proof["status"], "RESTORED")
        self.assertEqual(self.output.read_bytes(), self.payload)
        before = recovery.snapshot(self.output.stat())
        proof = self.restore()
        self.assertEqual(proof["status"], "REUSED_IDENTICAL_OUTPUT")
        self.assertEqual(recovery.snapshot(self.output.stat()), before)
        self.assert_no_temporary_output()

    def test_corrupt_archive_rejected_by_pinned_sha(self):
        changed = bytearray(self.paths[0].read_bytes())
        changed[-1] ^= 1
        self.paths[0].write_bytes(changed)
        with self.assertRaisesRegex(recovery.RecoveryError, "SHA256 mismatch"):
            self.restore()
        self.assertFalse(self.output.exists())
        self.assert_no_temporary_output()

    def test_reversed_parts_rejected(self):
        with self.assertRaises(recovery.RecoveryError):
            self.restore(list(reversed(self.paths)))
        self.assertFalse(self.output.exists())
        self.assert_no_temporary_output()

    def test_missing_archive_rejected(self):
        with self.assertRaises(FileNotFoundError):
            self.restore([self.paths[0], self.root / "missing.zip"])
        self.assertFalse(self.output.exists())
        self.assert_no_temporary_output()

    def test_missing_chunk_member_rejected_even_with_fixture_archive_hash(self):
        # Rebind only this synthetic outer-archive identity to reach the member gate.
        with zipfile.ZipFile(self.paths[0], "w", compression=zipfile.ZIP_STORED) as archive:
            archive.writestr(recovery.MANIFEST_MEMBER, self.manifest)
            archive.writestr(recovery.CHECKSUM_MEMBER, self.checksums)
        self.spec["parts"][0].update(archive_bytes=self.paths[0].stat().st_size,
                                    archive_sha256=sha(self.paths[0].read_bytes()))
        with self.assertRaisesRegex(recovery.RecoveryError, "ZIP member"):
            self.restore()
        self.assertFalse(self.output.exists())
        self.assert_no_temporary_output()

    def test_bad_zip_crc_rejected_independently_of_outer_fixture_sha(self):
        changed = bytearray(self.paths[0].read_bytes())
        name_length, extra_length = struct.unpack_from("<HH", changed, 26)
        changed[30 + name_length + extra_length + 2] ^= 1
        self.paths[0].write_bytes(changed)
        self.spec["parts"][0]["archive_sha256"] = sha(changed)
        with self.assertRaises(zipfile.BadZipFile):
            self.restore()
        self.assertFalse(self.output.exists())
        self.assert_no_temporary_output()

    def test_same_size_different_output_never_overwritten(self):
        different = b"X" * len(self.payload)
        self.output.write_bytes(different)
        before = recovery.snapshot(self.output.stat())
        with self.assertRaisesRegex(recovery.RecoveryError, "SHA256 mismatch"):
            self.restore()
        self.assertEqual(self.output.read_bytes(), different)
        self.assertEqual(recovery.snapshot(self.output.stat()), before)
        self.assert_no_temporary_output()

    def test_destination_created_during_atomic_publication_is_not_overwritten(self):
        original_link = recovery.os.link
        different = b"Y" * len(self.payload)

        def create_competing_destination(source, destination):
            Path(destination).write_bytes(different)
            return original_link(source, destination)

        with mock.patch.object(recovery.os, "link", side_effect=create_competing_destination):
            with self.assertRaisesRegex(recovery.RecoveryError, "SHA256 mismatch"):
                self.restore()
        self.assertEqual(self.output.read_bytes(), different)
        self.assert_no_temporary_output()


if __name__ == "__main__":
    unittest.main(verbosity=2)
