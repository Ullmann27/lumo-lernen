"""Small negative contracts for the real Android reference-course stations.

OCR rows/images below are synthetic contract inputs, not Android acceptance
evidence. The production tour still has to execute against the final APK.
"""
from __future__ import annotations

import copy
from contextlib import ExitStack
import hashlib
import importlib.util
import json
from pathlib import Path
import re
import sys
import tempfile
from types import SimpleNamespace
import unittest
from unittest.mock import Mock, patch

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / 'tools/android_qa'))
import kart_reference_evidence as gate


def load_tour():
    """Import actual orchestration without connecting to an Android device."""
    probe = SimpleNamespace(base=SimpleNamespace(adb=Mock()), live=SimpleNamespace(),
                            PACKAGE='dev.ullmann.lumo.lumo_lernen.coachpreview',
                            normalized=gate.normalize,
                            digest=lambda path: hashlib.sha256(path.read_bytes()).hexdigest(),
                            native_tap=Mock(), capture=Mock())
    race = SimpleNamespace(**{name: Mock() for name in
        ('focused_race_hud_text', 'focused_race_hud_visible', 'marker',
         'race_state', 'race_view_visible', 'read_frame')})
    adapters = {'creative_android_probe': probe, 'kart_complete_android_probe': SimpleNamespace(),
                'kart_garage_evidence': SimpleNamespace(demand=gate.demand), 'kart_android_race': race}
    spec = importlib.util.spec_from_file_location('reference_tour_under_test',
                                                 ROOT / '.github/probes/modernization_android_tour.py')
    module = importlib.util.module_from_spec(spec)
    with patch.dict(sys.modules, adapters):
        spec.loader.exec_module(module)
    return module


TOUR = load_tour()


def frame():
    return {'pixels': [2400, 1080], 'source_sha256': hashlib.sha256(b'captured frame').hexdigest(),
            'acceptable_for_target_sampling': True}


def rows():
    return [{'text': 'Strecken', 'bounds': [700, 90, 830, 120]},
            {'text': 'Kart-Menü', 'bounds': [100, 990, 240, 1020]},
            {'text': 'Rennen starten', 'bounds': [1900, 990, 2160, 1020]},
            {'text': '0/3 · 2 Runden ins Ziel', 'bounds': [1560, 260, 1930, 290]},
            {'text': '1/3 · Aufs Podium', 'bounds': [1560, 500, 1850, 530]},
            {'text': '2/3 · Sieg ohne Rücksetzen', 'bounds': [1560, 740, 1980, 770]},
            # The preview and clipped footer row must not become scroll anchors.
            {'text': '0 von 3 Zielen', 'bounds': [500, 740, 730, 770]},
            {'text': '0/3 · 2 Runden ins Ziel', 'bounds': [1560, 1010, 1930, 1040]}]


def state(track='apex_lagune', identity='new-race', elapsed=1.0, countdown=0):
    return {'result_id': identity, 'track_id': track, 'mode': 'race',
            'countdown': countdown, 'elapsed': elapsed, 'distance': 0.0,
            'finished': False, 'completed_race': False}


class ReferenceScrollContracts(unittest.TestCase):
    def test_drag_endpoints_are_inside_separate_current_progress_rows(self):
        plan = gate.track_scroll_observation(frame(), rows())
        self.assertEqual(len(plan['rows']), 3)
        x, start, end_x, end = plan['gesture']
        self.assertEqual(x, end_x)
        for box, y in ((plan['anchor_bounds'][0], end), (plan['anchor_bounds'][-1], start)):
            self.assertTrue(box[0] < x < box[2] and box[1] < y < box[3])
        self.assertNotIn('Rennwelten', [row['text'] for row in rows()],
                         'Short-screen title is hidden in the actual product contract')

    def test_duplicate_ocr_masks_do_not_become_two_scroll_cards(self):
        data = rows()[:3] + [rows()[3], {'text': '0/3', 'bounds': [1561, 261, 1610, 289]}]
        with self.assertRaisesRegex(RuntimeError, 'Two distinct'):
            gate.track_scroll_observation(frame(), data)
        data.append(rows()[4])
        plan = gate.track_scroll_observation(frame(), data)
        self.assertEqual(len(plan['rows']), 2)
        self.assertLess(plan['gesture'][0], 1610)

    def test_no_coordinates_are_inferred_from_incomplete_or_wrong_menu(self):
        cases = [({**frame(), 'acceptable_for_target_sampling': False}, rows()),
                 ({**frame(), 'pixels': [1080, 2400]}, rows()),
                 (frame(), rows()[1:]), (frame(), rows()[:1] + rows()[3:]),
                 (frame(), rows()[:3]),
                 (frame(), rows()[:3] + [rows()[6], rows()[7]])]
        for picture, captions in cases:
            with self.subTest(captions=captions), self.assertRaises(RuntimeError):
                gate.track_scroll_observation(picture, captions)
        for value in (float('nan'), -1, 2500):
            changed = rows()
            changed[3]['bounds'][0] = value
            with self.subTest(value=value), self.assertRaises(RuntimeError):
                gate.track_scroll_observation(frame(), changed)
        changed = rows()
        changed[4]['bounds'] = [800, 500, 1100, 530]
        with self.assertRaisesRegex(RuntimeError, 'unambiguous'):
            gate.track_scroll_observation(frame(), changed)

    def test_actual_callback_requires_two_current_frames_and_unchanged_source(self):
        with tempfile.TemporaryDirectory() as folder:
            source = Path(folder) / 'frame.png'
            source.write_bytes(b'captured frame')
            callback = TOUR._reference_track_scroll_recovery()
            with patch.object(TOUR.base, 'adb') as adb, patch.object(TOUR.time, 'monotonic', return_value=1):
                first = callback(frame(), rows(), source, deadline=10, previous_missing_frame=None)
                self.assertEqual(first['status'], 'WAITING_FOR_SECOND_TRACK_LIST_FRAME')
                adb.assert_not_called()
                second = callback(frame(), rows(), source, deadline=10, previous_missing_frame=frame())
                self.assertEqual(second['status'], 'SWIPE_SENT')
                adb.assert_called_once_with('shell', 'input', 'swipe',
                    *map(str, second['gesture']), '650', timeout=9)
                adb.reset_mock()
                callback(frame(), rows(), source, deadline=10, previous_missing_frame=None)
                source.write_bytes(b'changed after OCR')
                with self.assertRaisesRegex(RuntimeError, 'changed before'):
                    callback(frame(), rows(), source, deadline=10, previous_missing_frame=frame())
                adb.assert_not_called()

    def test_callback_waits_on_missing_or_changed_geometry_without_a_fallback_touch(self):
        callback = TOUR._reference_track_scroll_recovery()
        with patch.object(TOUR.base, 'adb') as adb:
            result = callback(frame(), [], Path('unused'), deadline=10, previous_missing_frame=None)
            self.assertEqual(result['status'], 'WAITING_FOR_TRACK_LIST')
            callback(frame(), rows(), Path('unused'), deadline=10, previous_missing_frame=frame())
            changed = rows()
            for row in changed[3:6]:
                row['bounds'][1] += 20
                row['bounds'][3] += 20
            result = callback(frame(), changed, Path('unused'), deadline=10, previous_missing_frame=frame())
            self.assertEqual(result['status'], 'WAITING_FOR_SECOND_TRACK_LIST_FRAME')
            adb.assert_not_called()


class ReferenceRaceContracts(unittest.TestCase):
    def test_old_session_waits_but_any_wrong_new_race_fails(self):
        self.assertEqual(gate.race_readiness(state('sonnenhafen', 'old'), 'apex_lagune', 'old'), (None, False))
        self.assertEqual(gate.race_readiness(state(), 'apex_lagune', 'old'), ('new-race', True))
        for changed in (state('tiefenrausch'), {**state(), 'mode': 'cup'},
                        {**state(), 'finished': True}, {**state(), 'completed_race': True},
                        {**state(), 'result_id': ''}, {**state(), 'countdown': float('nan')},
                        {**state(), 'countdown': False}, {**state(), 'elapsed': float('inf')}):
            with self.subTest(changed=changed), self.assertRaises(RuntimeError):
                gate.race_readiness(changed, 'apex_lagune', 'old')
        with self.assertRaisesRegex(RuntimeError, 'changed its new race identity'):
            gate.race_readiness(state(identity='another'), 'apex_lagune', 'old', 'new-race')

    def test_same_fresh_race_must_keep_an_advancing_clock(self):
        proof = gate.clock_progress(state(), state(elapsed=2), 'apex_lagune', 'old')
        self.assertEqual(proof['elapsed_gain'], 1)
        for later in (state(), state(elapsed=.5), state(identity='other', elapsed=2)):
            with self.subTest(later=later), self.assertRaises(RuntimeError):
                gate.clock_progress(state(), later, 'apex_lagune', 'old')
        with self.assertRaises(RuntimeError):
            gate.clock_progress(state(countdown=1), state(elapsed=2), 'apex_lagune', 'old')

    def test_existing_or_other_course_log_markers_do_not_prove_a_new_start(self):
        marker = '[Kart] race_world_ready: apex_lagune mode=race'
        self.assertEqual(gate.world_marker('', marker, 'apex_lagune')['after_count'], 1)
        for before, after in ((marker, marker), ('', marker.replace('apex_lagune', 'tiefenrausch')),
                              ('', marker.replace('mode=race', 'mode=cup'))):
            with self.subTest(after=after), self.assertRaises(RuntimeError):
                gate.world_marker(before, after, 'apex_lagune')

    def test_actual_start_wait_uses_only_observed_skip_caption(self):
        session = SimpleNamespace(expected_track='apex_lagune', expected_result_id=None, out=Path('unused'),
                                  read=Mock(side_effect=[state('sonnenhafen', 'old'),
                                      state(elapsed=0, countdown=3.5), state()]))
        with patch.object(TOUR, 'godot_alive', return_value=True), \
             patch.object(TOUR.time, 'sleep'), patch.object(TOUR.probe, 'native_tap') as tap, \
             patch.object(TOUR, '_skip_course_preview') as blind:
            observed = TOUR._wait_reference_race(session, 'old')
        self.assertEqual(observed['track_id'], 'apex_lagune')
        self.assertEqual(session.expected_result_id, 'new-race')
        self.assertEqual(tap.call_args.args[1], 'Tippen zum Überspringen')
        self.assertTrue(tap.call_args.kwargs['exact'])
        blind.assert_not_called()

    def test_actual_start_wait_cannot_accept_a_cached_or_wrong_course(self):
        for snapshot in (state('sonnenhafen', 'old'), state('tiefenrausch')):
            session = SimpleNamespace(expected_track='apex_lagune', out=Path('unused'),
                                      read=Mock(return_value=snapshot))
            with patch.object(TOUR, 'godot_alive', return_value=True), \
                 patch.object(TOUR.time, 'sleep'), \
                 patch.object(TOUR.time, 'monotonic', side_effect=range(100)), \
                 patch.object(TOUR.probe, 'native_tap') as tap, self.assertRaises(RuntimeError):
                TOUR._wait_reference_race(session, 'old', timeout=3)
            tap.assert_not_called()


def fixture_image(path: Path, *, portrait: bool = False) -> None:
    image = Image.new('RGB', (320, 640) if portrait else (640, 320), '#415367')
    drawing = ImageDraw.Draw(image)
    for y in range(0, image.height, 20):
        for x in range(0, image.width, 20):
            drawing.rectangle((x, y, x + 19, y + 19),
                              fill=(80 + (x // 20 * 17) % 170, 80 + (y // 20 * 17) % 170, 150))
    image.save(path)


def touch_fixture(folder: Path, tag: str, label: str) -> dict:
    frames = []
    for index in range(2):
        path = folder / (tag + '-' + str(index) + '.png')
        fixture_image(path)
        identity = gate.file_identity(path)
        frames.append({'source': identity['file'], 'source_bytes': identity['bytes'],
                       'source_sha256': identity['sha256'],
                       'target': {'stable_observed_target': bool(index)}})
    path = folder / (tag + '.json')
    path.write_text(json.dumps({'status': 'TOUCH_SENT', 'label': label,
                               'exact_caption_required': True, 'frames': frames}))
    return gate.file_identity(path)


def station_fixture(folder: Path, track: str) -> dict:
    folder.mkdir(parents=True, exist_ok=True)
    for name, value in [('before.txt', ''), ('after.txt', '[Kart] race_world_ready: ' + track + ' mode=race'),
                        ('fatal.txt', '')]:
        (folder / name).write_text(value)
    screenshots = {}
    for name in ('selection', 'race', 'returned'):
        path = folder / (name + '.png')
        fixture_image(path, portrait=name == 'returned')
        screenshots[name] = gate.file_identity(path)
    return {'status': 'PASS', 'track_id': track, 'scope': 'actual_menu_selection_and_started_race',
            'previous_result_id': 'old-race', 'session_start': state(track, identity='race-' + track),
            'session_running': state(track, identity='race-' + track, elapsed=2),
            'engine_pid_before': '321', 'engine_pid_after': '321',
            'fatal_crashes': 0, 'logcat_before': gate.file_identity(folder / 'before.txt'),
            'logcat_after': gate.file_identity(folder / 'after.txt'),
            'fatal_log': gate.file_identity(folder / 'fatal.txt'),
            'selection_touch': touch_fixture(folder, 'select', dict(gate.COURSES)[track]),
            'start_touch': touch_fixture(folder, 'start', 'START'), 'screenshots': screenshots,
            'hud': {'rendered_frame': gate.race_evidence.rendered_race_frame((folder / 'race.png').read_bytes())},
            'return': {'foreground_is_flutter': True}}


class MandatoryTourEvidenceContracts(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.out = Path(self.temp.name)
        self.tour = {'status': 'PASS', 'reference_courses_required': True,
                     'steps': [{'step': name, 'ok': True} for name in gate.STEPS]}
        self.reports = {}
        for track, _ in gate.COURSES:
            folder = self.out / 'reference-courses' / track
            self.reports[track] = station_fixture(folder, track)
        self.reports['tiefenrausch']['previous_result_id'] = 'race-apex_lagune'
        self.save()

    def save(self):
        (self.out / 'tour-result.json').write_text(json.dumps(self.tour))
        for track, report in self.reports.items():
            (self.out / 'reference-courses' / track / 'reference-course-result.json').write_text(json.dumps(report))

    def test_both_distinct_required_course_reports_are_accepted(self):
        report = gate.verify_tour(self.out)
        self.assertEqual(report['status'], 'PASS')
        self.assertEqual({row['track_id'] for row in report['courses']}, {'apex_lagune', 'tiefenrausch'})
        self.assertIn('device 60 FPS', report['not_tested'])

    def test_optional_skipped_duplicate_or_failed_station_is_rejected(self):
        changes = [lambda: self.tour.update(reference_courses_required=False),
                   lambda: self.tour['steps'].pop(),
                   lambda: self.tour['steps'].append(copy.deepcopy(self.tour['steps'][0])),
                   lambda: self.tour['steps'][0].update(ok=False),
                   lambda: self.tour.update(status='FAIL')]
        original = copy.deepcopy(self.tour)
        for change in changes:
            self.tour = copy.deepcopy(original)
            change()
            self.save()
            with self.subTest(tour=self.tour), self.assertRaises(RuntimeError):
                gate.verify_tour(self.out)

    def test_wrong_identity_crash_frozen_clock_or_unobserved_return_is_rejected(self):
        original = copy.deepcopy(self.reports['apex_lagune'])
        mutations = [lambda value: value.update(status='FAIL'),
                     lambda value: value.update(track_id='tiefenrausch'),
                     lambda value: value.update(previous_result_id='race-apex_lagune'),
                     lambda value: value.update(engine_pid_after='322'),
                     lambda value: value.update(fatal_crashes=1),
                     lambda value: value.update(hud={}),
                     lambda value: value['return'].update(foreground_is_flutter=False),
                     lambda value: value['session_running'].update(elapsed=1)]
        for mutate in mutations:
            report = copy.deepcopy(original)
            mutate(report)
            self.reports['apex_lagune'] = report
            self.save()
            with self.subTest(report=report), self.assertRaises(RuntimeError):
                gate.verify_tour(self.out)

    def test_missing_or_changed_raw_screenshot_and_log_bytes_are_rejected(self):
        folder = self.out / 'reference-courses' / 'apex_lagune'
        for name in ('race.png', 'after.txt', 'select.json'):
            path = folder / name
            original = path.read_bytes()
            path.write_bytes(original + b'changed')
            with self.subTest(name=name), self.assertRaisesRegex(RuntimeError, 'bytes changed'):
                gate.verify_tour(self.out)
            path.write_bytes(original)
        (folder / 'race.png').unlink()
        with self.assertRaisesRegex(RuntimeError, 'file is missing'):
            gate.verify_tour(self.out)

    def test_cli_failure_replaces_any_old_pass_summary(self):
        output = self.out / 'REFERENCE-COURSE-STARTS.json'
        output.write_text('{"status":"PASS"}')
        self.tour['steps'].pop()
        self.save()
        with patch.object(sys, 'argv', ['gate', str(self.out)]):
            self.assertEqual(gate.main(), 1)
        self.assertEqual(json.loads(output.read_text())['status'], 'FAIL')

    def test_existing_ci_job_enables_and_checks_both_stations(self):
        workflow = (ROOT / '.github/workflows/lumo-intelligence-2-0.yml').read_text()
        jobs = workflow.split('\njobs:\n', 1)[1]
        self.assertEqual(len(re.findall(r'^  [a-z][a-z0-9-]*:', jobs, re.M)), 7)
        job = jobs.split('\n  android-tour:\n', 1)[1].split('\n  publish:\n', 1)[0]
        self.assertIn('    needs: apk\n', job)
        runner = job.split('      - uses: reactivecircus/', 1)[1].split('\n      - ', 1)[0]
        self.assertIn("          LUMO_ANDROID_REFERENCE_COURSES: '1'\n", runner)
        self.assertIn('modernization_android_tour.py', runner)
        self.assertIn('kart_reference_evidence.py tour', job)
        self.assertIn('REFERENCE-COURSE-STARTS.json', job)


class ReferenceStationOrchestrationContracts(unittest.TestCase):
    def exercise(self, folder: Path, track: str, *, missing_course=False, fatal=False, changed_pid=False):
        touches, flutter_touches, adb_calls = [], [], []
        pid_reads = 0
        scoped_logs = 0

        def adb(*args, **kwargs):
            nonlocal pid_reads, scoped_logs
            adb_calls.append(args)
            if args[:3] == ('shell', 'pidof', TOUR.PACKAGE + ':lumo_game'):
                pid_reads += 1
                return '322' if changed_pid and pid_reads > 1 else '321'
            if args[0] == 'logcat':
                if '--pid' in args:
                    scoped_logs += 1
                    return '' if scoped_logs == 1 else '[Kart] race_world_ready: ' + track + ' mode=race'
                return ''
            self.fail('Unexpected device operation: ' + str(args))

        def flutter(_out, captions, _tag):
            flutter_touches.append(captions[0])
            return captions[0]

        def native(out, caption, tag, **kwargs):
            touches.append(caption)
            self.assertTrue(kwargs['exact'])
            if missing_course and caption == dict(gate.COURSES)[track]:
                raise RuntimeError('actual course caption unavailable')
            touch_fixture(out, tag + '-surface-readiness', caption)

        def capture(out, tag, **kwargs):
            fixture_image(out / (tag + '.png'))
            return {'file': tag + '.png'}

        def hud(out):
            capture(out, '21_race_hud')
            return {'rendered_frame': gate.race_evidence.rendered_race_frame((out / '21_race_hud.png').read_bytes())}

        def returned(out):
            fixture_image(out / '23_zurueck_in_flutter.png', portrait=True)
            return {'capture': '23_zurueck_in_flutter.png', 'foreground_is_flutter': True}

        with ExitStack() as stack:
            for target, name, replacement in (
                    (TOUR.base, 'adb', adb), (TOUR, 'try_tap', flutter),
                    (TOUR.probe, 'native_tap', native), (TOUR.probe, 'capture', capture),
                    (TOUR, '_previous_kart_race_id', lambda _out: 'old-race'),
                    (TOUR, '_reference_track_list', lambda *_args: rows()),
                    (TOUR, '_wait_reference_race', lambda *_args: state(track)),
                    (TOUR, '_reference_clock_advance', lambda *_args: state(track, elapsed=2)),
                    (TOUR, 'wait_race_hud', hud),
                    (TOUR, 'logcat_fatal', lambda: ['Fatal signal: lumo'] if fatal else [])):
                stack.enter_context(patch.object(target, name, replacement))
            if missing_course or fatal or changed_pid:
                with self.assertRaises(RuntimeError):
                    TOUR._reference_course_station(folder, track, returned)
            else:
                TOUR._reference_course_station(folder, track, returned)
        report = json.loads((folder / 'reference-course-result.json').read_text())
        self.assertTrue((folder / '23_zurueck_in_flutter.png').is_file(), 'Return is attempted even after failure')
        self.assertTrue((folder / 'reference-device-logcat.txt').is_file(), 'Raw runtime diagnostics survive failures')
        self.assertEqual(flutter_touches, ['Spielen', 'Lumo Kart. Fahre mit Lumo um die Wette! Spielen'])
        self.assertTrue(all(call[0] == 'logcat' or call[:2] == ('shell', 'pidof') for call in adb_calls),
                        'This path never writes saves or injects an activity/track option')
        return report, touches

    def test_each_actual_station_function_uses_menu_selection_and_bound_postconditions(self):
        with tempfile.TemporaryDirectory() as root:
            for track, label in gate.COURSES:
                folder = Path(root) / track
                report, touches = self.exercise(folder, track)
                self.assertEqual(report['status'], 'PASS')
                self.assertEqual(touches, ['Strecken', label, 'Rennen starten'])
                gate.require_report(report, folder, track)

    def test_station_failure_cannot_hide_missing_course_crash_or_engine_restart(self):
        with tempfile.TemporaryDirectory() as root:
            for name in ('missing_course', 'fatal', 'changed_pid'):
                folder = Path(root) / name
                report, _ = self.exercise(folder, 'apex_lagune', **{name: True})
                self.assertEqual(report['status'], 'FAIL')
                self.assertTrue(report['errors'])
                with self.assertRaises(RuntimeError):
                    gate.require_report(report, folder, 'apex_lagune')


if __name__ == '__main__':
    unittest.main()
