"""The Android tour must refuse any APK other than the exact verified build."""
import hashlib
import importlib
import importlib.util
import json
import os
from pathlib import Path
import re
import shutil
import sys
import tempfile
from types import SimpleNamespace
import unittest
from unittest.mock import patch
import xml.etree.ElementTree as ET

from PIL import Image

sys.dont_write_bytecode = True
# Import Pillow before load_tour(): patch.dict restores sys.modules on exit and
# would otherwise drop the PIL plugin modules the tour's Image relies on.
Image.preinit()
ROOT = Path(__file__).resolve().parents[3]
TOUR = ROOT / '.github/probes/modernization_android_tour.py'


def load_tour():
    for path in (ROOT / 'tools/android_qa', ROOT / 'scripts/probes', ROOT / '.github/probes'):
        sys.path.insert(0, str(path))
    adapter = SimpleNamespace(live_nodes=lambda *_: [], live_tap_label=lambda *_: None)
    with patch.dict(sys.modules, {'pr207_android_ui_probe': adapter}):
        spec = importlib.util.spec_from_file_location('modernization_tour_under_test', TOUR)
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
    return module


TOUR_MODULE = load_tour()


class TourApkIdentityTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        folder = Path(self.temp.name)
        self.apk = folder / 'Lumo-Lernen-Neu.apk'
        self.apk.write_bytes(b'actual apk bytes')
        digest = hashlib.sha256(self.apk.read_bytes()).hexdigest()
        version = re.search(r'^version:\s*([0-9.]+)\+(\d+)', (ROOT / 'pubspec.yaml').read_text(), re.M)
        pin = json.loads((ROOT / 'config/godot-source.json').read_text())['revision']
        self.provenance = {
            'sha256': digest, 'flutter_source_commit': 'a' * 40, 'tracked_source_clean': True,
            'godot': {'revision': pin, 'pck_sha256': 'b' * 64},
            'signingCertificateSha256': TOUR_MODULE.probe.CERT,
            'versionName': version[1], 'versionCode': int(version[2]), 'abis': ['arm64-v8a', 'x86_64'],
        }
        self.provenance_path = folder / 'BUILD-PROVENANCE-x86_64.json'
        self.sums = folder / 'SHA256SUMS.txt'
        self.sums.write_text(f'{"c" * 64}  dist/Lumo-Lernen-Neu.apk\n'
                             f'{digest}  dist/x86_64/Lumo-Lernen-Neu.apk\n')
        self.cwd = os.getcwd()
        os.chdir(ROOT)
        self.addCleanup(os.chdir, self.cwd)

    def verify(self, **changes):
        provenance = dict(self.provenance, **changes)
        self.provenance_path.write_text(json.dumps(provenance))
        # A PR has a synthetic merge GITHUB_SHA, but the workflow checks out
        # the immutable pull_request.head.sha. Verify against that Git HEAD.
        with patch.dict(os.environ, {'GITHUB_SHA': 'd' * 40}):
            with patch.object(TOUR_MODULE.base, 'command',
                              return_value='a' * 40) as checkout:
                result = TOUR_MODULE.verify_apk_identity(
                    self.apk, self.provenance_path, self.sums)
                checkout.assert_called_once_with('git', 'rev-parse', 'HEAD')
                return result

    def test_the_exact_verified_build_is_accepted(self):
        report = self.verify()
        self.assertTrue(all(report['checks'].values()))
        self.assertEqual(report['flutter_source_commit'], 'a' * 40)

    def test_any_other_build_identity_is_refused(self):
        for changes, reason in (
                ({'signingCertificateSha256': 'd' * 64}, 'signing_certificate'),
                ({'godot': {'revision': 'e' * 40}}, 'godot_revision_is_pinned'),
                ({'flutter_source_commit': 'f' * 40}, 'flutter_source_is_this_commit'),
                ({'tracked_source_clean': False}, 'tracked_source_clean'),
                ({'versionCode': 1}, 'version_matches_pubspec'),
                ({'sha256': '0' * 64}, 'sha256_matches_provenance'),
                ({'abis': ['arm64-v8a']}, 'x86_64_native_code')):
            with self.subTest(reason=reason):
                with self.assertRaisesRegex(RuntimeError, reason):
                    self.verify(**changes)

    def test_build_job_checksum_must_match_the_tested_file(self):
        self.sums.write_text(f'{"0" * 64}  dist/x86_64/Lumo-Lernen-Neu.apk\n')
        with self.assertRaisesRegex(RuntimeError, 'sha256_matches_build_sums'):
            self.verify()


class TourLabelTests(unittest.TestCase):
    def test_only_this_apps_visible_captions_are_compared(self):
        package = TOUR_MODULE.PACKAGE
        nodes = [{'package': package, 'text': 'Mathematik', 'content-desc': ''},
                 {'package': package, 'text': '', 'content-desc': 'Deutsch\nLesen'},
                 {'package': 'com.android.systemui', 'text': '12:00', 'content-desc': ''}]
        self.assertEqual(TOUR_MODULE.labels(nodes), ['Mathematik', 'Deutsch', 'Lesen'])


class TourWorkshopRouteTests(unittest.TestCase):
    """Actual build-2102 XML must remain reachable through the full model gate."""

    def exercise(self, *, missing=None, returned=True):
        fixture = ROOT / 'tools/android_qa/tests/fixtures/nextgen_2102/workshop_hub.xml'
        hub = [dict(node.attrib) for node in ET.parse(fixture).iter('node')]
        package = TOUR_MODULE.PACKAGE
        state = {'page': 'home'}
        taps, captures, backs = [], [], []

        def captions(*values):
            return [{'package': package, 'text': text} for text in values]

        def nodes(*_):
            visible = {
                'home': captions('Start', 'Lernen') if returned else [],
                'hub': hub,
                'example': captions('Jetzt gemeinsam bauen'),
                'model': captions('Dein Zehnerfeld', 'Mein Modell prüfen'),
            }[state['page']]
            return [node for node in visible if missing not in
                    (node.get('text', ''), node.get('content-desc', ''))]

        def tap(_out, label, _tag, **_kwargs):
            taps.append(label)
            if state['page'] == 'home':
                self.assertEqual(label, 'Lumos Lernatelier · gemeinsam bauen')
                state['page'] = 'hub'
            elif state['page'] == 'hub':
                matches = [node for node in hub
                           if label in node.get('content-desc', '').splitlines()
                           and node.get('clickable') == node.get('enabled') == 'true']
                self.assertEqual(len(matches), 1, 'Use the recorded enabled model card')
                state['page'] = 'example'
            elif state['page'] == 'example':
                self.assertEqual(label, 'Jetzt gemeinsam bauen')
                state['page'] = 'model'
            else:
                self.fail(f'Unexpected tap on {state["page"]}: {label}')

        def adb(*args):
            self.assertEqual(args, ('shell', 'input', 'keyevent', '4'))
            backs.append(state['page'])
            state['page'] = {'model': 'hub', 'hub': 'home'}[state['page']]

        with tempfile.TemporaryDirectory() as folder, \
                patch.object(TOUR_MODULE.live, 'live_nodes', side_effect=nodes), \
                patch.object(TOUR_MODULE.probe, 'flutter_tap', side_effect=tap), \
                patch.object(TOUR_MODULE.probe, 'capture_flutter_ready',
                             side_effect=lambda _out, tag: captures.append(tag)), \
                patch.object(TOUR_MODULE.base, 'adb', side_effect=adb), \
                patch.object(TOUR_MODULE, 'alive', return_value=True), \
                patch.object(TOUR_MODULE.time, 'sleep'):
            result = TOUR_MODULE._atelier_roundtrip(Path(folder))
        return result, taps, captures, backs

    def test_recorded_workshop_reaches_example_model_and_flutter_return(self):
        result, taps, captures, backs = self.exercise()
        self.assertEqual(taps, ['Lumos Lernatelier · gemeinsam bauen',
                               'Die Zehnerbrücke', 'Jetzt gemeinsam bauen'])
        self.assertEqual(captures, ['11_atelier_hub', '12_atelier_beispiel',
                                    '13_atelier_zehnerbruecke'])
        self.assertEqual(backs, ['model', 'hub'])
        self.assertEqual(result['observed'], ['Hub', 'Worked example',
                         'Interactive ten-frame', 'Model check', 'Flutter return'])

    def test_missing_actual_hub_heading_is_still_a_hard_failure(self):
        with self.assertRaisesRegex(RuntimeError, 'Lumos Lernwerkstatt'):
            self.exercise(missing='Lumos Lernwerkstatt')

    def test_missing_model_or_model_check_is_still_a_hard_failure(self):
        for caption in ('Dein Zehnerfeld', 'Mein Modell prüfen'):
            with self.subTest(caption=caption), self.assertRaisesRegex(RuntimeError, caption):
                self.exercise(missing=caption)

    def test_no_flutter_navigation_after_return_is_still_a_hard_failure(self):
        with self.assertRaisesRegex(RuntimeError, 'navigation unavailable'):
            self.exercise(returned=False)

    def test_recorded_bridge_card_is_pressed_at_its_actual_live_bounds(self):
        fixture = ROOT / 'tools/android_qa/tests/fixtures/nextgen_2102/workshop_hub.xml'
        nodes = [dict(node.attrib) for node in ET.parse(fixture).iter('node')]
        with tempfile.TemporaryDirectory() as folder, \
                patch.object(TOUR_MODULE.probe.live, 'live_nodes', return_value=nodes), \
                patch.object(TOUR_MODULE.probe, 'recover_launcher_dialog', return_value=False), \
                patch.object(TOUR_MODULE.base, 'adb') as adb, \
                patch.object(TOUR_MODULE.probe.time, 'sleep'):
            TOUR_MODULE.probe.flutter_tap(Path(folder), 'Die Zehnerbrücke',
                                          'recorded-bridge', scroll_attempts=5)
        # Actual artifact bounds [42,1802][1038,2337], not guessed screen fractions.
        adb.assert_called_once_with('shell', 'input', 'swipe',
                                    '540', '2069', '540', '2069', '120')


@unittest.skipUnless(shutil.which('tesseract'), 'tesseract OCR is required')
class TourSkyPostReturnTests(unittest.TestCase):
    """Read the unmodified failed-tour screenshot, never an invented caption."""

    @classmethod
    def setUpClass(cls):
        cls.png = (ROOT / 'tools/android_qa/tests/fixtures/nextgen_2102/skypost_return.png').read_bytes()

    def test_complete_visible_return_caption_is_found_inside_the_actual_button(self):
        point = TOUR_MODULE._read_garage_footer(
            self.png, 'Zur Spielewelt', min_y=.04, max_y=.995)
        self.assertIsNotNone(point)
        # The recorded PNG's full cyan return button lies within this rectangle.
        # Production code derives its press from OCR word bounds, never this box.
        self.assertTrue(74 < point[0] < 1006 and 1674 < point[1] < 1806, point)

    def test_similar_but_absent_caption_cannot_be_used_as_a_return(self):
        self.assertIsNone(TOUR_MODULE._read_garage_footer(
            self.png, 'Zur Bauwelt', min_y=.04, max_y=.995))

    def test_new_white_text_read_still_respects_the_requested_vertical_band(self):
        self.assertIsNone(TOUR_MODULE._read_garage_footer(
            self.png, 'Zur Spielewelt', min_y=.8, max_y=.995))



class TourRealKartTouchTests(unittest.TestCase):
    """Regression from the actual Build 1995 Android UI hierarchy."""

    def test_clipped_one_pixel_kart_button_scrolls_before_press(self):
        package = TOUR_MODULE.PACKAGE

        def rect(value, y0, y1, *, clickable=False, scrollable=False):
            return {
                'package': package, 'text': '', 'content-desc': value,
                'bounds': f'[68,{y0}][1012,{y1}]',
                'enabled': 'true',
                'clickable': 'true' if clickable else 'false',
                'scrollable': 'true' if scrollable else 'false',
            }

        # GitHub run 39622472973: the launcher claimed a clickable button,
        # but exposed only y=1992..1993; the recorded tap never opened Godot.
        clipped = rect('Losfahren', 1992, 1993, clickable=True)
        usable = rect('Losfahren', 1250, 1380, clickable=True)
        scroll = rect('', 100, 1940, scrollable=True)
        with tempfile.TemporaryDirectory() as temp, \
                patch.object(TOUR_MODULE.probe.live, 'live_nodes',
                             side_effect=[[clipped, scroll], [usable, scroll]]), \
                patch.object(TOUR_MODULE.probe, 'recover_launcher_dialog',
                             return_value=False), \
                patch.object(TOUR_MODULE.base, 'adb') as adb, \
                patch.object(TOUR_MODULE.probe.time, 'sleep'):
            label = TOUR_MODULE.try_tap(Path(temp), ['Losfahren'], 'open-kart')
        self.assertEqual(label, 'Losfahren')
        motions = [call.args for call in adb.call_args_list]
        self.assertEqual(len(motions), 2)
        self.assertEqual(motions[0][0:3], ('shell', 'input', 'swipe'))
        self.assertGreater(int(motions[0][4]), int(motions[0][6]),
                           'Kart must scroll toward the bottom before tapping')
        self.assertEqual(motions[1], ('shell', 'input', 'swipe',
                                      '540', '1315', '540', '1315', '120'))

    def test_too_small_or_invalid_touch_threshold_is_rejected(self):
        with tempfile.TemporaryDirectory() as temp:
            for height in (-1, 0, 201):
                with self.subTest(height=height):
                    with self.assertRaises(ValueError):
                        TOUR_MODULE.probe.flutter_tap(
                            Path(temp), 'Losfahren', 'guard',
                            min_visible_height_px=height)


@unittest.skipUnless(shutil.which('tesseract'), 'tesseract OCR is required')
class TourKartLandingStartTests(unittest.TestCase):
    """The NextGen landing (Godot 700baf49) puts its golden START bottom-left.

    Unified run 39720099333 never found it: the gold-pill fallback only
    scanned the bottom-right corner of the classic garage's Weiter button.
    """

    FIXTURES = ROOT / 'tools/android_qa/tests/fixtures'

    def test_real_landing_start_is_found_bottom_left(self):
        for name, (width, height) in (('landing-1280x720.jpg', (1280, 720)),
                                      ('landing-2400x1080.jpg', (2400, 1080))):
            with self.subTest(name=name):
                png = (self.FIXTURES / 'kart-landing-700baf49' / name).read_bytes()
                point = TOUR_MODULE._read_garage_footer(png, 'START')
                self.assertIsNotNone(point)
                # The left action, not "Zurück zur Spielewelt" on the right.
                self.assertLess(point[0], width * .5)
                self.assertGreater(point[1], height * .85)
                self.assertIsNone(TOUR_MODULE._read_garage_footer(png, 'Weiter'))

    def test_real_android_garage_keeps_weiter_and_has_no_start(self):
        png = (self.FIXTURES / 'kart-garage-api35/garage-step1-640x320.png').read_bytes()
        weiter = TOUR_MODULE._read_garage_footer(png, 'Weiter')
        self.assertIsNotNone(weiter)
        self.assertGreater(weiter[0], 640 * .6)
        self.assertIsNone(TOUR_MODULE._read_garage_footer(png, 'START'))


@unittest.skipUnless(shutil.which('tesseract'), 'tesseract is required to read the real hub')
class TourKartHubStartTests(unittest.TestCase):
    """The Kart hub of native 14631250 starts the quick race from a golden tile.

    Unified run 48427374308 ended with "Missing Android kart footer at step 1:
    Weiter": the tile is captioned "Start", sits beside the course preview at
    about a third of the height and its caption splits the gold surface in two.
    """

    HUB = ROOT / 'tools/android_qa/tests/fixtures/kart-hub-14631250/hub-2400x1080.jpg'
    FIXTURES = ROOT / 'tools/android_qa/tests/fixtures'

    def test_real_hub_start_tile_is_found_beside_the_course_preview(self):
        png = self.HUB.read_bytes()
        point = TOUR_MODULE._read_garage_footer(png, 'Start', min_y=.15, max_y=.6)
        self.assertIsNotNone(point)
        # Inside the golden tile (x 1926-2352, y 270-486), right of the preview.
        self.assertTrue(1926 < point[0] < 2352, point)
        self.assertTrue(270 < point[1] < 486, point)
        self.assertIsNotNone(TOUR_MODULE._read_garage_footer(png, 'Spielarten'))

    def test_real_hub_has_neither_the_landing_start_nor_the_wizard_footer(self):
        png = self.HUB.read_bytes()
        self.assertIsNone(TOUR_MODULE._read_garage_footer(png, 'START'))
        self.assertIsNone(TOUR_MODULE._read_garage_footer(png, 'Weiter'))

    def test_older_screens_do_not_show_the_hub_marker(self):
        for name in ('kart-landing-700baf49/landing-1280x720.jpg',
                     'kart-landing-700baf49/landing-2400x1080.jpg',
                     'kart-garage-api35/garage-step1-640x320.png'):
            with self.subTest(name=name):
                png = (self.FIXTURES / name).read_bytes()
                self.assertIsNone(TOUR_MODULE._read_garage_footer(png, 'Spielarten'))

    def test_real_hub_start_is_tapped_and_binds_the_quick_race(self):
        png = self.HUB.read_bytes()
        calls = []

        def adb(*args, **kwargs):
            calls.append(args)
            return '[Kart] race_world_ready: sonnenhafen mode=race'

        with tempfile.TemporaryDirectory() as temp, \
                patch.object(TOUR_MODULE, 'godot_alive', return_value=True), \
                patch.object(TOUR_MODULE, '_screencap', return_value=png), \
                patch.object(TOUR_MODULE.time, 'sleep'), \
                patch.object(TOUR_MODULE.base, 'adb', side_effect=adb), \
                patch.object(TOUR_MODULE.evidence, 'garage_replaced', return_value={}), \
                patch.object(TOUR_MODULE.evidence, 'rendered_race_frame', return_value={}), \
                patch.dict('os.environ', {'LUMO_NATIVE_STAGE_MENU': '0'}):
            report = TOUR_MODULE._start_actual_embedded_race(Path(temp))
            touches = json.loads((Path(temp) / '21_kart_real_touches.json').read_text())
        self.assertEqual(report['expected_mode'], 'race')
        self.assertEqual(report['expected_track'], 'sonnenhafen')
        self.assertEqual([touch['step'] for touch in touches], ['hub-primary-race'])
        self.assertEqual(touches[0]['button'], 'Start')
        taps = [call for call in calls if call[:3] == ('shell', 'input', 'tap')]
        self.assertEqual(len(taps), 1)
        self.assertTrue(1926 < int(taps[0][3]) < 2352 and 270 < int(taps[0][4]) < 486, taps)


class TourHubMarkerTests(unittest.TestCase):
    def test_a_start_word_without_the_hub_dock_is_not_taken_for_the_tile(self):
        asked = []

        def read(png, expected, **band):
            asked.append((expected, band))
            # A frame that carries "Start" in the upper band but no hub dock.
            return (295, 144) if expected == 'Start' else None

        with tempfile.TemporaryDirectory() as temp, \
                patch.object(TOUR_MODULE, 'godot_alive', return_value=True), \
                patch.object(TOUR_MODULE, '_screencap', return_value=b'frame'), \
                patch.object(TOUR_MODULE, '_read_garage_footer', side_effect=read), \
                patch.object(TOUR_MODULE, '_raise_if_blank_native_frame'), \
                patch.object(TOUR_MODULE.time, 'sleep'), \
                patch.object(TOUR_MODULE.base, 'adb', return_value=''), \
                patch.dict('os.environ', {'LUMO_NATIVE_STAGE_MENU': '0'}):
            with self.assertRaises(RuntimeError) as caught:
                TOUR_MODULE._start_actual_embedded_race(Path(temp))
        self.assertIn('Missing Android kart footer at step 1: Weiter', str(caught.exception))
        self.assertNotIn('Start', [expected for expected, _ in asked])


class TourRaceModeTests(unittest.TestCase):
    def test_premium_start_binds_the_tour_to_the_real_grand_prix_mode(self):
        with tempfile.TemporaryDirectory() as temp, \
                patch.object(TOUR_MODULE, 'godot_alive', return_value=True), \
                patch.object(TOUR_MODULE, '_screencap', return_value=b'frame'), \
                patch.object(TOUR_MODULE, '_read_garage_footer', return_value=(20, 30)), \
                patch.object(TOUR_MODULE.time, 'sleep'), \
                patch.object(TOUR_MODULE.base, 'adb', return_value=
                             '[Kart] race_world_ready: sonnenhafen mode=cup'), \
                patch.object(TOUR_MODULE.evidence, 'garage_replaced', return_value={}), \
                patch.object(TOUR_MODULE.evidence, 'rendered_race_frame', return_value={}):
            report = TOUR_MODULE._start_actual_embedded_race(Path(temp))
        self.assertEqual(report['expected_mode'], 'cup')
        self.assertEqual(report['expected_track'], 'sonnenhafen')

    def test_running_clock_uses_the_launch_expectation(self):
        state = {'mode': 'cup', 'track_id': 'sonnenhafen', 'finished': False,
                 'completed_race': False, 'countdown': 0, 'elapsed': 2,
                 'distance': 0, 'result_id': 'actual-race'}
        session = SimpleNamespace(expected_mode='cup', expected_track='sonnenhafen',
                                  read=lambda _: state)
        with patch.object(TOUR_MODULE, 'godot_alive', return_value=True), \
                patch.object(TOUR_MODULE.time, 'sleep'), \
                patch.object(TOUR_MODULE.time, 'monotonic', side_effect=[0, 0, 2]):
            self.assertEqual(TOUR_MODULE.wait_race_running(session, timeout=1), state)


class TourSpatialMenuTests(unittest.TestCase):
    """Synthetic reader responses exercise fail-closed navigation, not Android proof."""

    def test_mode_garage_and_driver_use_observed_labels_and_return_coordinates(self):
        with tempfile.TemporaryDirectory() as folder, \
                patch.object(TOUR_MODULE, '_stage_cup_text',
                             return_value={'caption': 'Pokal', 'readiness': 'cup-observed.json'}) as cup, \
                patch.object(TOUR_MODULE.probe, 'native_text') as reader, \
                patch.object(TOUR_MODULE, '_select_stage_kart',
                             side_effect=lambda _out, kart: {'kart': kart}) as select, \
                patch.object(TOUR_MODULE, '_select_stage_driver',
                             return_value={'driver': 'fox'}) as driver, \
                patch.object(TOUR_MODULE, '_return_stage_kart_menu', side_effect=
                    lambda _out, tag: {'caption': 'Pokal', 'return_caption': 'Kart-Menü',
                                      'return_touch': [137, 241],
                                      'readiness': tag + '-return-readiness.json'}) as returned, \
                patch.object(TOUR_MODULE.base, 'adb') as adb, \
                patch.object(TOUR_MODULE.time, 'sleep'):
            report = TOUR_MODULE._inspect_spatial_kart_menu(Path(folder))
        touches = [(call.args[1], call.kwargs.get('tap', False))
                   for call in reader.call_args_list]
        self.assertEqual(touches, [
            ('Garage', True), ('Karts', False), ('Fahrer', True), ('Karts', False),
        ])
        self.assertTrue(all(call.kwargs['exact'] for call in reader.call_args_list))
        # The inspector delegates all touches to the confirmed-return reader;
        # it must not retain the old extra, unobserved raw adb tap.
        adb.assert_not_called()
        self.assertEqual([call.args for call in returned.call_args_list], [
            (Path(folder), '21_stage_garage'), (Path(folder), '21_stage_driver')])
        self.assertEqual([section['return_touch'] for section in report['sections']],
                         [[137, 241], [137, 241]])
        self.assertEqual([section['return_evidence'] for section in report['sections']],
                         ['21_stage_garage-return-readiness.json',
                          '21_stage_driver-return-readiness.json'])
        self.assertEqual([section['section'] for section in report['sections']],
                         ['garage', 'driver'])
        self.assertEqual(report['selected_mode'], 'cup')
        self.assertEqual([call.args[1] for call in select.call_args_list], ['comet', 'gecko_velo'])
        driver.assert_called_once_with(Path(folder))
        self.assertEqual(report['selection_touches'][-1], {'driver': 'fox'})
        self.assertEqual(report['expected_kart'], 'gecko_velo')
        self.assertEqual(report['mode_caption'], 'Pokal')
        self.assertEqual(report['mode_touch_evidence'], 'cup-observed.json')
        self.assertEqual([section['landing_caption'] for section in report['sections']], ['Pokal', 'Pokal'])
        self.assertEqual([(call.args[1], call.kwargs.get('tap', False)) for call in cup.call_args_list], [
            ('21_stage_mode_cup', True),
        ])

    def test_missing_section_or_return_does_not_fall_back_to_unverified_touches(self):
        with tempfile.TemporaryDirectory() as folder, \
                patch.object(TOUR_MODULE, '_stage_cup_text', return_value={'caption': 'Grand Prix'}), \
                patch.object(TOUR_MODULE.probe, 'native_text'), \
                patch.object(TOUR_MODULE, '_select_stage_kart', return_value={}), \
                patch.object(TOUR_MODULE, '_return_stage_kart_menu', side_effect=
                             RuntimeError('Spatial Kart section has no visible return footer')), \
                patch.object(TOUR_MODULE.base, 'adb') as adb, \
                patch.object(TOUR_MODULE.time, 'sleep'):
            with self.assertRaisesRegex(RuntimeError, 'no visible return footer'):
                TOUR_MODULE._inspect_spatial_kart_menu(Path(folder))
            adb.assert_not_called()
            self.assertFalse((Path(folder) / '21_stage_navigation.json').exists())

        def missing_section(_out, caption, *_args, **_kwargs):
            if caption == 'Karts':
                raise RuntimeError('Current native screenshot lacks Karts')

        with tempfile.TemporaryDirectory() as folder, \
                patch.object(TOUR_MODULE, '_stage_cup_text', return_value={'caption': 'Grand Prix'}), \
                patch.object(TOUR_MODULE.probe, 'native_text', side_effect=missing_section), \
                patch.object(TOUR_MODULE.base, 'adb') as adb:
            with self.assertRaisesRegex(RuntimeError, 'lacks Karts'):
                TOUR_MODULE._inspect_spatial_kart_menu(Path(folder))
            adb.assert_not_called()

    def test_2017_start_keeps_the_real_race_gates_and_records_native_navigation(self):
        navigation = {'status': 'PASS', 'selected_mode': 'cup',
                      'expected_kart': 'gecko_velo',
                      'sections': [{'section': 'garage'}, {'section': 'driver'}]}
        confirmed = {'result_id': 'new-race', 'selected_kart': 'gecko_velo'}
        with tempfile.TemporaryDirectory() as folder, \
                patch.dict(os.environ, {'LUMO_NATIVE_STAGE_MENU': '1'}), \
                patch.object(TOUR_MODULE, '_inspect_spatial_kart_menu', return_value=navigation) as inspect, \
                patch.object(TOUR_MODULE, '_previous_kart_race_id', return_value='old-race'), \
                patch.object(TOUR_MODULE, '_confirm_stage_selection', return_value=confirmed) as confirm, \
                patch.object(TOUR_MODULE, 'godot_alive', return_value=True), \
                patch.object(TOUR_MODULE, '_screencap', return_value=b'synthetic reader frame'), \
                patch.object(TOUR_MODULE, '_read_garage_footer', return_value=(20, 30)), \
                patch.object(TOUR_MODULE.time, 'sleep'), \
                patch.object(TOUR_MODULE.base, 'adb', return_value=
                             '[Kart] race_world_ready: sonnenhafen mode=cup'), \
                patch.object(TOUR_MODULE.evidence, 'garage_replaced', return_value={}) as changed, \
                patch.object(TOUR_MODULE.evidence, 'rendered_race_frame', return_value={}) as rendered:
            report = TOUR_MODULE._start_actual_embedded_race(Path(folder))
            inspect.assert_called_once_with(Path(folder))
            confirm.assert_called_once_with(Path(folder), 'cup', 'sonnenhafen', 'gecko_velo', 'old-race')
            changed.assert_called_once()
            rendered.assert_called_once()
        self.assertEqual(report['expected_mode'], 'cup')
        self.assertEqual(report['spatial_menu_navigation'], navigation)
        self.assertEqual(report['confirmed_selection'], confirmed)


if __name__ == '__main__':
    unittest.main()
