"""Judge real Android menu/start evidence for the two reference courses.

This module never controls or changes the game. Scroll geometry comes only
from current OCR bounds of the track cards. A saved track name alone cannot
pass: a new race, advancing clock, rendered HUD, source screenshots, live
engine, crash log and return to Flutter must all have been observed.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import math
from pathlib import Path
import re
import unicodedata

import kart_tour_evidence as race_evidence


COURSES = (('apex_lagune', 'Apex-Lagune'), ('tiefenrausch', 'Tiefenrausch'))
STEPS = tuple('reference-course-' + track for track, _ in COURSES)


def demand(condition, message: str) -> None:
    if not condition:
        raise RuntimeError(message)


def normalize(value: str) -> str:
    plain = unicodedata.normalize('NFKD', value).encode('ascii', 'ignore').decode()
    return re.sub(r'[^a-z0-9]', '', plain.lower())


def _bounds(row: dict, width: int, height: int) -> list[float]:
    box = row.get('bounds')
    demand(isinstance(box, (list, tuple)) and len(box) == 4 and all(
        isinstance(value, (int, float)) and not isinstance(value, bool) and math.isfinite(value)
        for value in box), 'Invalid observed track-list bounds')
    x0, y0, x1, y1 = box
    demand(0 <= x0 < x1 <= width and 0 <= y0 < y1 <= height,
           'Observed track-list bounds exceed the current screenshot')
    return list(box)


def track_scroll_observation(frame: dict, lines: list[dict]) -> dict:
    """Find the landscape list from its actual tab, footer and progress rows.

    kart_spatial_menu.gd deliberately hides its title on short screens. Its
    track cards still show "0/3 · 2 Runden ins Ziel" (or the earned next goal),
    while the large preview uses "0 von 3 Zielen". Two separate progress rows
    therefore anchor the real scroll list without assuming its pixel rectangle.
    The gesture begins/ends inside their intersecting observed text columns.
    """
    demand(frame.get('acceptable_for_target_sampling') is True,
           'Cannot scroll an incomplete native surface')
    width, height = frame['pixels']
    demand(width > height > 0, 'Expected the actual landscape track list')
    headers = [row for row in lines if normalize(row['text']) == 'strecken']
    footers = [row for row in lines if normalize(row['text']) in
               ('kartmenu', 'menu', 'start', 'rennenstarten')]
    goals = [row for row in lines if re.match(r'^\s*[0-3]\s*/\s*3(?:\s|[·•.:]|$)', row['text'])]
    demand(headers and footers, 'Actual Strecken tab and menu/start footer are required')
    for row in headers + footers + goals:
        _bounds(row, width, height)
    top = min(row['bounds'][3] for row in headers)
    bottom = min(row['bounds'][1] for row in footers)
    demand(top < bottom, 'Track-list tab/footer ordering is invalid')
    visible = [row for row in goals if top < row['bounds'][1] < row['bounds'][3] < bottom]
    # Multiple OCR masks can describe the same real row, sometimes just its
    # "0/3" prefix. Intersect their current text bounds; never count duplicates
    # as two cards or expand a short caption to an invented card rectangle.
    rows: list[dict] = []
    for row in sorted(visible, key=lambda item: (item['bounds'][1], item['bounds'][0])):
        box = _bounds(row, width, height)
        match = next((item for item in rows if
                      min(box[3], item['bounds'][3]) - max(box[1], item['bounds'][1]) >=
                      min(box[3] - box[1], item['bounds'][3] - item['bounds'][1]) * .5
                      and abs(box[0] - item['bounds'][0]) <= 12
                      and min(box[2], item['bounds'][2]) > max(box[0], item['bounds'][0])), None)
        if match is None:
            rows.append({'bounds': box, 'captions': [row['text']]})
        else:
            old = match['bounds']
            match['bounds'] = [max(box[0], old[0]), max(box[1], old[1]),
                               min(box[2], old[2]), min(box[3], old[3])]
            match['captions'].append(row['text'])
    demand(len(rows) >= 2, 'Two distinct visible track-card progress rows are required')
    rows.sort(key=lambda item: item['bounds'][1])
    left = max(row['bounds'][0] for row in rows)
    right = min(row['bounds'][2] for row in rows)
    x = round((left + right) / 2)
    end = round((rows[0]['bounds'][1] + rows[0]['bounds'][3]) / 2)
    start = round((rows[-1]['bounds'][1] + rows[-1]['bounds'][3]) / 2)
    demand(left < x < right and end < start and
           start - end > max(row['bounds'][3] - row['bounds'][1] for row in rows) * 2,
           'Observed track-card rows do not form one unambiguous scroll column')
    return {'gesture': [x, start, x, end], 'rows': rows,
            'anchor_bounds': [row['bounds'] for row in rows],
            'tab_bounds': [row['bounds'] for row in headers],
            'footer_bounds': [row['bounds'] for row in footers],
            'scope': 'Current progress-row geometry only; target touch and new race are checked separately'}


def race_readiness(state: dict, track: str, previous_id: str | None,
                   observed_id: str | None = None) -> tuple[str | None, bool]:
    demand(track in dict(COURSES), 'Unknown reference-course station')
    identity = state.get('result_id')
    demand(isinstance(identity, str) and bool(identity.strip()), 'Saved race has no result identity')
    if identity == previous_id and observed_id is None:
        return None, False
    demand(identity != previous_id, 'Reference course still uses the previous race')
    demand(observed_id is None or observed_id == identity, 'Reference course changed its new race identity')
    race_evidence.require_race_session(state, track=track, mode='race')
    countdown = state.get('countdown')
    demand(isinstance(countdown, (int, float)) and not isinstance(countdown, bool)
           and math.isfinite(countdown) and state['elapsed'] >= 0,
           'Reference race has an invalid clock')
    return identity, countdown <= 0 and state['elapsed'] >= 1.0


def clock_progress(first: dict, second: dict, track: str, previous_id: str | None) -> dict:
    identity, first_ready = race_readiness(first, track, previous_id)
    _, second_ready = race_readiness(second, track, previous_id, identity)
    demand(first_ready and second_ready, 'The new reference race clock has not started')
    gain = second['elapsed'] - first['elapsed']
    demand(gain > 0, 'The same reference race clock did not advance')
    return {'result_id': identity, 'track_id': track, 'mode': 'race', 'elapsed_gain': gain}


def world_marker(before: str, after: str, track: str) -> dict:
    pattern = re.compile(r'\[Kart\] race_world_ready: ' + re.escape(track) + r' mode=race\b')
    old = [line for line in before.splitlines() if pattern.search(line)]
    new = [line for line in after.splitlines() if pattern.search(line)]
    demand(len(new) > len(old), 'No new world-ready marker for the selected reference course')
    return {'before_count': len(old), 'after_count': len(new), 'marker': new[-1]}


def file_identity(path: Path) -> dict:
    raw = path.read_bytes()
    return {'file': path.name, 'bytes': len(raw), 'sha256': hashlib.sha256(raw).hexdigest()}


def _checked_file(folder: Path, identity: dict) -> Path:
    name = identity.get('file')
    demand(isinstance(name, str) and name and Path(name).name == name,
           'Reference evidence must remain in its station folder')
    path = folder / name
    demand(path.is_file() and not path.is_symlink(), 'Reference evidence file is missing')
    demand(file_identity(path) == identity, 'Reference evidence bytes changed: ' + name)
    return path


def require_report(report: dict, folder: Path, track: str) -> dict:
    demand(report.get('status') == 'PASS' and report.get('track_id') == track,
           'Reference-course station has not passed: ' + track)
    demand(report.get('scope') == 'actual_menu_selection_and_started_race',
           'Reference-course evidence has an unexpected scope')
    progress = clock_progress(report['session_start'], report['session_running'],
                              track, report.get('previous_result_id'))
    before = _checked_file(folder, report['logcat_before']).read_text()
    after = _checked_file(folder, report['logcat_after']).read_text()
    world_marker(before, after, track)
    pid = report.get('engine_pid_before')
    demand(isinstance(pid, str) and bool(re.fullmatch(r'[1-9]\d*', pid)) and
           report.get('engine_pid_after') == pid, 'The native engine did not survive the reference start')
    demand(report.get('fatal_crashes') == 0 and
           _checked_file(folder, report['fatal_log']).read_text() == '',
           'A fatal crash was observed during the reference course')
    for key, captions in (('selection_touch', (dict(COURSES)[track],)),
                          ('start_touch', ('Rennen starten', 'START'))):
        touch = json.loads(_checked_file(folder, report[key]).read_text())
        demand(touch.get('status') == 'TOUCH_SENT' and touch.get('label') in captions and
               touch.get('exact_caption_required') is True, 'Missing observed reference menu touch')
        frames = touch.get('frames', [])
        demand(len(frames) >= 2 and frames[-1].get('target', {}).get('stable_observed_target') is True,
               'Reference menu touch lacks two stable observed target frames')
        for frame in frames[-2:]:
            _checked_file(folder, {'file': frame['source'], 'bytes': frame['source_bytes'],
                                   'sha256': frame['source_sha256']})
    from PIL import Image
    for key in ('selection', 'race', 'returned'):
        path = _checked_file(folder, report['screenshots'][key])
        with Image.open(path) as image:
            width, height = image.size
            demand((height > width) if key == 'returned' else (width > height),
                   'Reference evidence has the wrong observed orientation: ' + key)
            image.verify()
        if key == 'race':
            demand(report.get('hud', {}).get('rendered_frame') ==
                   race_evidence.rendered_race_frame(path.read_bytes()),
                   'Rendered race evidence does not match its actual screenshot')
    demand(report.get('hud', {}).get('rendered_frame') and
           report.get('return', {}).get('foreground_is_flutter') is True,
           'Rendered race HUD or actual Flutter return is missing')
    return progress


def verify_tour(out: Path) -> dict:
    tour = json.loads((out / 'tour-result.json').read_text())
    demand(tour.get('status') == 'PASS' and tour.get('reference_courses_required') is True,
           'The mandatory reference-course Android tour has not passed')
    rows = tour.get('steps', [])
    proofs = []
    previous_station_id = None
    for track, _ in COURSES:
        matches = [row for row in rows if row.get('step') == 'reference-course-' + track]
        demand(len(matches) == 1 and matches[0].get('ok') is True,
               'Missing or failed mandatory reference-course station: ' + track)
        folder = out / 'reference-courses' / track
        report = json.loads((folder / 'reference-course-result.json').read_text())
        if previous_station_id is not None:
            demand(report.get('previous_result_id') == previous_station_id,
                   'Reference-course reports do not belong to the same consecutive tour')
        proofs.append(require_report(report, folder, track))
        previous_station_id = proofs[-1]['result_id']
    return {'status': 'PASS', 'courses': proofs,
            'scope': 'Real Android menu selection, new running race, screenshots, crash check and Flutter return',
            'not_tested': ['complete two-lap races', 'physical Fold 7', 'device 60 FPS', 'audio output']}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('out', type=Path)
    args = parser.parse_args()
    report_path = args.out / 'REFERENCE-COURSE-STARTS.json'
    try:
        report = verify_tour(args.out)
    except Exception as error:
        report = {'status': 'FAIL', 'error': str(error)}
    report_path.write_text(json.dumps(report, indent=2, ensure_ascii=False) + '\n')
    print('[ReferenceCourseStarts]', json.dumps(report, ensure_ascii=False), flush=True)
    return 0 if report['status'] == 'PASS' else 1


if __name__ == '__main__':
    raise SystemExit(main())
