"""Strict fixture tests for post-export cleanup of the recovered native assets."""
import hashlib
import json
from pathlib import Path
import struct
import subprocess
import tempfile
import unittest
from unittest.mock import patch

from scripts import lumo_recovered_import_cleanup as cleanup

PNG = b'\x89PNG\r\n\x1a\n' + b'x' * 120 + b'IEND\xaeB\x60\x82'
META = b'[remap]\n\nimporter="scene"\ntype="PackedScene"\npath="res://scene.scn"\n\n[params]\nmeshes/ensure_tangents=true\n'


def identity(raw):
    return len(raw), hashlib.sha256(raw).hexdigest()


def glb(png):
    doc = {'asset': {'version': '2.0'}, 'buffers': [{'byteLength': len(png)}],
           'images': [{'mimeType': 'image/png', 'bufferView': 0}],
           'bufferViews': [{'buffer': 0, 'byteLength': len(png)}]}
    chunk = json.dumps(doc).encode()
    chunk += b' ' * (-len(chunk) % 4)
    binary = png + b'\0' * (-len(png) % 4)
    return (struct.pack('<4sII', b'glTF', 2, 28 + len(chunk) + len(binary))
            + struct.pack('<I4s', len(chunk), b'JSON') + chunk
            + struct.pack('<I4s', len(binary), b'BIN\0') + binary)


class RecoveredImportTests(unittest.TestCase):
    NEXTGEN_PINS = (
        'c8c1ed222f73496290fbb4e0a3a24e13689586a4',
        'a67345d72a5c055d56fa4447c964a02deddc564e',
        '43b0bd36abb80928d12a45c4042250af324e6c53',
        'b69baef6e11c05cf33900039786d4e2a92d9248d',
        '1049f441efac2052da6255b62e3cc64262279a6e',
    )

    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.repo = Path(folder.name)
        subprocess.run(['git', 'init', '-q'], cwd=self.repo, check=True)
        self.models = {name: identity(glb(PNG)) for name in cleanup.WORLD_MODELS}
        self.outputs = []
        for name in self.models:
            path = self.repo / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(glb(PNG))
            self.outputs.append(path.with_name(path.stem + '_0.png'))
        actor = self.repo / cleanup.ACTOR
        actor.parent.mkdir(parents=True, exist_ok=True)
        actor.write_bytes(b'fixture actor')
        self.metadata = self.repo / (cleanup.ACTOR + '.import')
        self.metadata.write_bytes(META)
        subprocess.run(['git', 'add', '.'], cwd=self.repo, check=True)
        subprocess.run(['git', '-c', 'user.name=Fixture', '-c', 'user.email=fixture@example.invalid',
                        'commit', '-qm', 'fixture'], cwd=self.repo, check=True)
        self.changed_meta = META.replace(b'type="PackedScene"\n', b'type="PackedScene"\nuid="uid://babc123"\n')
        self.metadata.write_bytes(self.changed_meta)
        for output in self.outputs:
            output.write_bytes(PNG)
        self.source = {'revision': cleanup.NATIVE_REVISION}
        self.addCleanup(patch.stopall)
        patch.object(cleanup, 'WORLD_MODELS', self.models).start()
        patch.object(cleanup, 'ACTOR_IDENTITY', identity(b'fixture actor')).start()

    def run_cleanup(self, before=None, source=None):
        cleanup.cleanup_recovered_imports(self.repo, before or set(), source or self.source)

    def test_verified_cleanup_restores_exact_tree(self):
        self.run_cleanup()
        self.assertEqual(self.metadata.read_bytes(), META)
        self.assertFalse(any(path.exists() for path in self.outputs))
        self.assertEqual(subprocess.check_output(['git', 'status', '--porcelain'], cwd=self.repo), b'')
        self.run_cleanup()

    def test_padding_only_is_permitted(self):
        self.outputs[0].write_bytes(PNG + b'\0\0\0')
        self.run_cleanup()
        self.assertFalse(self.outputs[0].exists())

    def test_invalid_second_texture_preserves_all_files(self):
        self.outputs[1].write_bytes(PNG.replace(b'x', b'y'))
        with self.assertRaisesRegex(RuntimeError, 'differs'):
            self.run_cleanup()
        self.assertTrue(all(path.exists() for path in self.outputs))
        self.assertEqual(self.metadata.read_bytes(), self.changed_meta)

    def test_tampered_glb_is_rejected(self):
        path = self.repo / next(iter(self.models))
        path.write_bytes(path.read_bytes() + b'tampered')
        with self.assertRaisesRegex(RuntimeError, 'identity mismatch'):
            self.run_cleanup()
        self.assertTrue(all(path.exists() for path in self.outputs))

    def test_material_change_is_not_mistaken_for_uid(self):
        self.metadata.write_bytes(self.changed_meta.replace(b'tangents=true', b'tangents=false'))
        with self.assertRaisesRegex(RuntimeError, 'only generated UID'):
            self.run_cleanup()
        self.assertTrue(all(path.exists() for path in self.outputs))

    def test_unknown_pin_and_existing_outputs_are_preserved(self):
        self.run_cleanup(source={'revision': '0' * 40})
        self.assertTrue(all(path.exists() for path in self.outputs))
        outsider = self.repo / 'other.png'
        outsider.write_bytes(b'untouched')
        self.run_cleanup(before={str(self.outputs[0].relative_to(self.repo))})
        self.assertTrue(self.outputs[0].exists())
        self.assertFalse(self.outputs[1].exists())
        self.assertEqual(outsider.read_bytes(), b'untouched')

    def test_symlink_output_is_rejected(self):
        self.outputs[0].unlink()
        self.outputs[0].symlink_to(self.outputs[1])
        with self.assertRaisesRegex(RuntimeError, 'Unsafe'):
            self.run_cleanup()
        self.assertTrue(self.outputs[0].is_symlink())
        self.assertTrue(self.outputs[1].exists())

    def test_reviewed_nextgen_pins_restore_exact_tree(self):
        for pin in self.NEXTGEN_PINS:
            with self.subTest(pin=pin):
                self.metadata.write_bytes(self.changed_meta)
                for output in self.outputs:
                    output.write_bytes(PNG)
                self.run_cleanup(source={'revision': pin})
                self.assertEqual(self.metadata.read_bytes(), META)
                self.assertFalse(any(path.exists() for path in self.outputs))
                self.assertEqual(subprocess.check_output(
                    ['git', 'status', '--porcelain'], cwd=self.repo), b'')
                self.run_cleanup(source={'revision': pin})

    def test_nextgen_pin_is_not_a_prefix_or_ancestry_allowance(self):
        invalid_pins = tuple(value for pin in self.NEXTGEN_PINS
                             for value in (pin[:8], pin[:-1] + 'f'))
        for pin in (*invalid_pins, '0' * 40, '', None):
            with self.subTest(pin=pin):
                self.run_cleanup(source={'revision': pin})
                self.assertTrue(all(path.exists() for path in self.outputs))
                self.assertEqual(self.metadata.read_bytes(), self.changed_meta)

    def test_nextgen_modified_png_aborts_before_any_cleanup(self):
        self.outputs[1].write_bytes(PNG.replace(b'x', b'y'))
        for pin in self.NEXTGEN_PINS:
            with self.subTest(pin=pin):
                with self.assertRaisesRegex(RuntimeError, 'differs'):
                    self.run_cleanup(source={'revision': pin})
                self.assertTrue(all(path.exists() for path in self.outputs))
                self.assertEqual(self.metadata.read_bytes(), self.changed_meta)

    def test_nextgen_modified_glbs_keep_all_byproducts(self):
        for relative in (*self.models, cleanup.ACTOR):
            with self.subTest(relative=relative):
                path = self.repo / relative
                original = path.read_bytes()
                path.write_bytes(original + b'changed source')
                try:
                    with self.assertRaisesRegex(RuntimeError, 'identity mismatch'):
                        self.run_cleanup(source={'revision': self.NEXTGEN_PINS[1]})
                    self.assertTrue(all(path.exists() for path in self.outputs))
                    self.assertEqual(self.metadata.read_bytes(), self.changed_meta)
                finally:
                    path.write_bytes(original)

    def test_nextgen_metadata_changes_beyond_uid_are_rejected(self):
        changes = (
            self.changed_meta.replace(b'tangents=true', b'tangents=false'),
            self.changed_meta.replace(b'res://scene.scn', b'res://other.scn'),
            self.changed_meta.replace(b'PackedScene', b'Resource'),
            self.changed_meta.replace(b'uid://babc123', b'uid://invalid/path'),
            self.changed_meta.replace(b'uid="uid://babc123"\n',
                                      b'uid="uid://babc123"\nuid="uid://second"\n'),
            META + b'uid="uid://babc123"\n',
        )
        for changed in changes:
            with self.subTest(metadata=changed):
                self.metadata.write_bytes(changed)
                with self.assertRaisesRegex(RuntimeError, 'only generated UID'):
                    self.run_cleanup(source={'revision': self.NEXTGEN_PINS[1]})
                self.assertTrue(all(path.exists() for path in self.outputs))
                self.assertEqual(self.metadata.read_bytes(), changed)

    def test_nextgen_preserves_preexisting_and_unrecognised_outputs(self):
        outsider = self.outputs[0].with_name('unreviewed_0.png')
        outsider.write_bytes(PNG)
        self.run_cleanup(
            source={'revision': self.NEXTGEN_PINS[1]},
            before={str(self.outputs[0].relative_to(self.repo))})
        self.assertEqual(self.outputs[0].read_bytes(), PNG)
        self.assertEqual(outsider.read_bytes(), PNG)
        self.assertFalse(self.outputs[1].exists())
        self.assertEqual(self.metadata.read_bytes(), META)
        self.assertTrue(subprocess.check_output(
            ['git', 'status', '--porcelain'], cwd=self.repo))

    def test_nextgen_symlink_output_is_not_deleted(self):
        self.outputs[0].unlink()
        self.outputs[0].symlink_to(self.outputs[1])
        with self.assertRaisesRegex(RuntimeError, 'Unsafe'):
            self.run_cleanup(source={'revision': self.NEXTGEN_PINS[1]})
        self.assertTrue(self.outputs[0].is_symlink())
        self.assertTrue(self.outputs[1].exists())
        self.assertEqual(self.metadata.read_bytes(), self.changed_meta)

    def test_audio_and_fleet_pins_preserve_pcm_wav_imports(self):
        audio = self.repo / 'assets/audio/kart/motors'
        audio.mkdir(parents=True)
        imports = {}
        for name, loop_mode in (('blitz_body', 2), ('gear_up', 1)):
            path = audio / (name + '.wav.import')
            data = (f'[remap]\nimporter="wav"\ntype="AudioStreamWAV"\n\n'
                    f'[deps]\nsource_file="res://assets/audio/kart/motors/{name}.wav"\n\n'
                    f'[params]\ncompress/mode=0\nforce/8_bit=false\n'
                    f'edit/loop_mode={loop_mode}\n').encode()
            path.write_bytes(data)
            imports[path] = data
        relative = 'assets/audio/kart/motors'
        subprocess.run(['git', 'add', relative], cwd=self.repo, check=True)
        subprocess.run(['git', '-c', 'user.name=Fixture',
                        '-c', 'user.email=fixture@example.invalid',
                        'commit', '-qm', 'tracked PCM import settings'],
                       cwd=self.repo, check=True)
        unexpected = audio / 'unreviewed.wav.import'
        unexpected.write_bytes(b'[params]\ncompress/mode=0\n')
        imports[unexpected] = unexpected.read_bytes()

        for pin in self.NEXTGEN_PINS[2:]:
            with self.subTest(pin=pin):
                self.metadata.write_bytes(self.changed_meta)
                for output in self.outputs:
                    output.write_bytes(PNG)
                self.run_cleanup(source={'revision': pin})
                self.assertEqual(self.metadata.read_bytes(), META)
                self.assertFalse(any(path.exists() for path in self.outputs))
                for path, data in imports.items():
                    with self.subTest(path=path.name):
                        self.assertEqual(path.read_bytes(), data)
                self.assertEqual(subprocess.check_output(
                    ['git', 'diff', '--', relative], cwd=self.repo), b'')
                self.assertIn(b'unreviewed.wav.import', subprocess.check_output(
                    ['git', 'status', '--porcelain'], cwd=self.repo))


    def prepare_pinned_uid_metadata(self):
        """Commit the UID-bearing fixture and bind only the actual reviewed pins."""
        pins = tuple(cleanup.PINNED_ACTOR_IMPORT_IDENTITIES)
        self.assertTrue(pins, 'The final source must name an exact reviewed UID-bearing pin')
        self.pinned_metadata = META.replace(
            b'type="PackedScene"\n',
            b'type="PackedScene"\nuid="uid://doi1ro1mlahsg"\n')
        self.metadata.write_bytes(self.pinned_metadata)
        subprocess.run(['git', 'add', cleanup.ACTOR + '.import'],
                       cwd=self.repo, check=True)
        subprocess.run(['git', '-c', 'user.name=Fixture',
                        '-c', 'user.email=fixture@example.invalid',
                        'commit', '-qm', 'tracked learning actor UID'],
                       cwd=self.repo, check=True)
        patch.object(cleanup, 'PINNED_ACTOR_IMPORT_IDENTITIES',
                     {pin: identity(self.pinned_metadata) for pin in pins}).start()
        return pins

    def test_pinned_uid_cleanup_keeps_exact_metadata_and_is_idempotent(self):
        for pin in self.prepare_pinned_uid_metadata():
            with self.subTest(pin=pin):
                for output in self.outputs:
                    output.write_bytes(PNG)
                self.run_cleanup(source={'revision': pin})
                self.assertEqual(self.metadata.read_bytes(), self.pinned_metadata)
                self.assertFalse(any(path.exists() for path in self.outputs))
                self.assertEqual(subprocess.check_output(
                    ['git', 'status', '--porcelain'], cwd=self.repo), b'')
                self.run_cleanup(source={'revision': pin})

    def test_pinned_uid_changes_abort_before_any_cleanup(self):
        pins = self.prepare_pinned_uid_metadata()
        changed_values = (
            self.pinned_metadata.replace(b'uid://doi1ro1mlahsg', b'uid://different123'),
            self.pinned_metadata.replace(b'uid="uid://doi1ro1mlahsg"\n', b''),
            self.pinned_metadata.replace(
                b'uid="uid://doi1ro1mlahsg"\n',
                b'uid="uid://doi1ro1mlahsg"\nuid="uid://duplicate123"\n'),
            self.pinned_metadata.replace(b'tangents=true', b'tangents=false'),
            self.pinned_metadata.replace(b'res://scene.scn', b'res://different.scn'),
        )
        for pin in pins:
            for changed in changed_values:
                with self.subTest(pin=pin, metadata=changed):
                    self.metadata.write_bytes(changed)
                    with self.assertRaisesRegex(RuntimeError, 'must remain byte-identical'):
                        self.run_cleanup(source={'revision': pin})
                    self.assertEqual(self.metadata.read_bytes(), changed)
                    self.assertTrue(all(path.exists() for path in self.outputs))

    def test_pinned_uid_unreviewed_committed_baseline_is_rejected(self):
        pin = self.prepare_pinned_uid_metadata()[0]
        self.metadata.write_bytes(
            self.pinned_metadata.replace(b'tangents=true', b'tangents=false'))
        subprocess.run(['git', 'add', cleanup.ACTOR + '.import'],
                       cwd=self.repo, check=True)
        subprocess.run(['git', '-c', 'user.name=Fixture',
                        '-c', 'user.email=fixture@example.invalid',
                        'commit', '-qm', 'unreviewed metadata baseline'],
                       cwd=self.repo, check=True)
        with self.assertRaisesRegex(RuntimeError, 'metadata identity mismatch'):
            self.run_cleanup(source={'revision': pin})
        self.assertTrue(all(path.exists() for path in self.outputs))

    def test_pinned_uid_unchanged_metadata_does_not_hide_changed_actor(self):
        pin = self.prepare_pinned_uid_metadata()[0]
        actor = self.repo / cleanup.ACTOR
        actor.write_bytes(actor.read_bytes() + b'changed source')
        with self.assertRaisesRegex(RuntimeError, 'identity mismatch'):
            self.run_cleanup(source={'revision': pin})
        self.assertEqual(self.metadata.read_bytes(), self.pinned_metadata)
        self.assertTrue(all(path.exists() for path in self.outputs))

    def test_pinned_uid_keeps_existing_outputs_and_unrecognised_imports(self):
        pin = self.prepare_pinned_uid_metadata()[0]
        unknown = self.repo / 'assets/audio/kart/motors/unreviewed.wav.import'
        unknown.parent.mkdir(parents=True, exist_ok=True)
        unknown.write_bytes(b'[params]\ncompress/mode=0\nedit/loop_mode=2\n')
        self.run_cleanup(source={'revision': pin},
                         before={str(self.outputs[0].relative_to(self.repo))})
        self.assertEqual(self.outputs[0].read_bytes(), PNG)
        self.assertFalse(self.outputs[1].exists())
        self.assertEqual(unknown.read_bytes(),
                         b'[params]\ncompress/mode=0\nedit/loop_mode=2\n')
        self.assertEqual(self.metadata.read_bytes(), self.pinned_metadata)

    def test_pinned_uid_requires_full_exact_reviewed_revision(self):
        pins = self.prepare_pinned_uid_metadata()
        invalid = []
        for pin in pins:
            different_last = '0' if pin[-1] != '0' else '1'
            invalid.extend((pin[:8], pin[:-1] + different_last))
        for pin in (*invalid, '', None):
            with self.subTest(pin=pin):
                self.run_cleanup(source={'revision': pin})
                self.assertTrue(all(path.exists() for path in self.outputs))
                self.assertEqual(self.metadata.read_bytes(), self.pinned_metadata)

    def test_pinned_uid_wrong_world_png_preserves_metadata_and_all_files(self):
        pin = self.prepare_pinned_uid_metadata()[0]
        self.outputs[1].write_bytes(PNG.replace(b'x', b'y'))
        with self.assertRaisesRegex(RuntimeError, 'differs'):
            self.run_cleanup(source={'revision': pin})
        self.assertEqual(self.metadata.read_bytes(), self.pinned_metadata)
        self.assertTrue(all(path.exists() for path in self.outputs))


if __name__ == '__main__':
    unittest.main()
