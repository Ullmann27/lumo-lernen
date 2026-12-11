#!/usr/bin/env python3
"""Exercise a source/digest-pinned APK and preserve an actual baseline profile.

Only fictional data in a disposable Android emulator is used. Flutter controls
come from live accessibility; native Godot controls from current screenshot OCR.
No game completion, score, unlock, XML or touch target is injected into the app.
"""
from __future__ import annotations

import argparse
from collections import deque
import csv
import hashlib
from http.client import RemoteDisconnected
import json
import math
import os
from pathlib import Path
import re
import subprocess
import sys
import time
import traceback
import unicodedata
import xml.etree.ElementTree as ET

from PIL import Image, ImageChops
from flutter_surface_readiness import capture_when_ready

# Keep screenshot recognition from oversubscribing the same software-rendered
# emulator host. This changes only the independent OCR reader, not the app.
os.environ.setdefault('OMP_THREAD_LIMIT','1')

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'scripts' / 'probes'))
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'tools' / 'android_qa'))
from rooted_emulator import ensure_rooted_emulator
from intro_dialog import intro_skip_target, tutorial_skip_target, tutorial_visible
from tutorial_games_readiness import TUTORIAL_SKIP, games_page_ready, observed_button
from native_ocr_tiles import observed_matches, read_tiled_word
from native_surface_readiness import inspect_surface, target_observation
import pr207_android_smoke as base
import pr207_android_ui_probe as live

PACKAGE = base.PACKAGE
BASE_DIGEST = os.environ.get('LUMO_BASE_DIGEST', 'd33b9f5f04a013bc1bcafb579758d109f511ff69e9c08bc95b68c34d9b1c6e7e')
SOURCE = os.environ.get('LUMO_EXPECT_SOURCE', '53e294c9a057c0f15012a35c00dcaf666b6f37b4')
GODOT = os.environ.get('LUMO_EXPECT_GODOT', '148decd2b34af7bfb5f1504c166d42411f8e99e1')
EXPECTED_VERSION = int(os.environ.get('LUMO_EXPECT_VERSION', '1502'))
CERT = 'a6b1ef61bf59db4e0794c742aeb3b5506d130f4d21175c9975140e6acdb80702'
base.ui_nodes = live.live_nodes
base.tap_label = live.live_tap_label
_original_live_nodes = live.live_nodes


def digest(path: Path) -> str:
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, 'sha256').hexdigest()


def normalized(value: str) -> str:
    plain = unicodedata.normalize('NFKD', value).encode('ascii', 'ignore').decode()
    return re.sub('[^a-z0-9]', '', plain.lower())


def capture(out: Path, name: str, timeout: float | None = None) -> dict:
    if timeout is None:
        result = base.capture(out, name)
    else:
        # Reuse the existing complete-PNG check, but constrain each actual ADB
        # transfer and incomplete-transfer retry to the caller's total budget.
        deadline = time.monotonic() + timeout
        errors = []
        for attempt in range(4):
            remaining = deadline - time.monotonic()
            if remaining <= 0:
                raise TimeoutError('Current native screenshot capture deadline exceeded')
            try:
                data = subprocess.run(['adb', 'exec-out', 'screencap', '-p'],
                                      stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                                      timeout=min(45, remaining), check=True).stdout
            except subprocess.CalledProcessError as error:
                errors.append({'attempt': attempt + 1, 'return_code': error.returncode,
                               'stderr': (error.stderr or b'').decode('utf-8', errors='replace')})
                (out / (name + '-screencap-recovery.json')).write_text(json.dumps(errors, indent=2))
                if error.returncode != 255 or attempt == 3:
                    raise
                time.sleep(min(1, max(0, deadline - time.monotonic())))
                continue
            if time.monotonic() >= deadline:
                raise TimeoutError('Current native screenshot capture deadline exceeded')
            if base.png_complete(data):
                width, height = base.png_size(data)
                path = out / (name + '.png')
                path.write_bytes(data)
                result = dict(file=path.name, width=width, height=height,
                              sha256=hashlib.sha256(data).hexdigest())
                break
            time.sleep(min(1, max(0, deadline - time.monotonic())))
        else:
            raise RuntimeError('screencap stayed incomplete after 4 transfers')
    print('[AndroidCapture]', result['file'], flush=True)
    return result


def capture_flutter_ready(out: Path, name: str, *, timeout: float = 30) -> dict:
    """Capture a real Flutter page only after its pixels finish rendering."""
    return capture_when_ready(out, name, capture, timeout=timeout)


def device_rotation(out: Path, tag: str, quarter_turns: int) -> None:
    """Turn the disposable device; app state and screenshots stay unmodified."""
    if quarter_turns not in (0, 1):
        raise ValueError('This probe uses upright and landscape device positions')
    before = base.adb('shell', 'wm', 'user-rotation')
    base.adb('shell', 'wm', 'user-rotation', 'lock', str(quarter_turns))
    after = base.adb('shell', 'wm', 'user-rotation')
    (out / f'{tag}-device-rotation.json').write_text(json.dumps({
        'requested_quarter_turns': quarter_turns,
        'before': before, 'after': after,
        'note': 'Actual display size and controls are independently checked by screencap/OCR',
    }, indent=2) + '\n')
    time.sleep(3)


def read_live_nodes(out: Path, name: str) -> list:
    # Retry only a dropped connection to the independent accessibility reader.
    # Keep the app and its data untouched and still require a fresh hierarchy.
    for attempt in range(3):
        try:
            return _original_live_nodes(out, name)
        except (RemoteDisconnected, json.JSONDecodeError) as error:
            record = out / 'ui-reader-recovery.json'
            events = json.loads(record.read_text()) if record.exists() else []
            event = {'read':name, 'attempt':attempt+1,
                     'reason':'accessibility reader returned an incomplete response',
                     'error_type':type(error).__name__, 'retry':attempt < 2,
                     'reader_restarted':False}
            events.append(event)
            record.write_text(json.dumps(events, indent=2)+'\n')
            if attempt == 2:
                raise
            event['reader_restarted'] = live.restart_reader(out)
            record.write_text(json.dumps(events, indent=2)+'\n')
            time.sleep(1)
    raise RuntimeError('Live accessibility retry exhausted')


live.live_nodes = read_live_nodes
base.ui_nodes = read_live_nodes


def recover_launcher_dialog(out: Path, nodes: list[dict], tag: str) -> bool:
    """Recover only an observed Android emulator system-process ANR dialog.

    A real Lumo app ANR must remain a failure. Never clear app data, never
    tap an unobserved coordinate, and stop after at most two recoveries.
    """
    launcher = "Pixel Launcher isn't responding"
    system_ui = "System UI isn't responding"
    dialogs = [name for name in (launcher, system_ui)
               if any(n.get('package') == 'android' and
                      n.get('text') == name for n in nodes)]
    if not dialogs:
        return False
    if len(dialogs) != 1:
        raise RuntimeError('Ambiguous Android emulator system dialog')
    dialog = dialogs[0]
    action = 'Close app' if dialog == launcher else 'Wait'
    records_path = out / 'launcher-recovery.json'
    records = json.loads(records_path.read_text()) if records_path.exists() else []
    if len(records) >= 2:
        raise RuntimeError('Disposable Android emulator repeatedly stopped responding')
    buttons = [n for n in nodes if n.get('package') == 'android'
               and n.get('text') == action and n.get('enabled') == 'true'
               and n.get('clickable') == 'true']
    if len(buttons) != 1:
        raise RuntimeError('Observed Android system dialog lacks one enabled ' + action + ' control')
    bounds = list(map(int, re.findall(r'\d+', buttons[0].get('bounds', ''))))
    if len(bounds) != 4 or bounds[2] <= bounds[0] or bounds[3] <= bounds[1]:
        raise RuntimeError('Android system dialog control has invalid observed bounds')
    evidence = capture(out, tag + '-emulator-system-dialog')
    records.append({'dialog': dialog, 'action': action,
                    'observed_bounds': bounds, 'capture': evidence['file']})
    records_path.write_text(json.dumps(records, indent=2) + '\n')
    x0, y0, x1, y1 = bounds
    base.adb('shell', 'input', 'tap', str((x0 + x1) // 2), str((y0 + y1) // 2))
    time.sleep(2 if dialog == launcher else 4)
    return True


def flutter_tap(out: Path, label: str, tag: str, *,
                scroll_attempts: int = 12, direction_order=(-1, 1),
                min_visible_height_px: int = 1) -> None:
    # Search both ends of the actual responsive scroll view. Named controls are
    # tapped only when their enabled live accessibility bounds have been read.
    if type(scroll_attempts) is not int or not 1 <= scroll_attempts <= 64:
        raise ValueError('Live control search requires a bounded scroll budget')
    if direction_order not in ((-1, 1), (1, -1)):
        raise ValueError('Live control search requires known scroll directions')
    if not isinstance(min_visible_height_px, int) or not 1 <= min_visible_height_px <= 200:
        raise ValueError('Live control requires a bounded minimum visible height')
    settle_waits = 0
    for direction in direction_order:
        # N allowed scroll gestures need N+1 observations: inspect the view
        # reached by the final gesture before declaring the target missing.
        for attempt in range(scroll_attempts + 1):
            nodes = live.live_nodes(out, f'{tag}-{direction}-{attempt}')
            if recover_launcher_dialog(out, nodes, tag):
                continue
            choices = []
            for node in nodes:
                values = (node.get('text', ''), node.get('content-desc', ''))
                if not any(label == v or label in v.split('\n') for v in values):
                    continue
                bounds = list(map(int, re.findall(r'\d+', node.get('bounds', ''))))
                if len(bounds) != 4 or node.get('enabled') == 'false':
                    continue
                x0, y0, x1, y1 = bounds
                # UiAutomator can mark a clipped 1px strip as visible and
                # clickable. A center tap on that strip does NOT hit Flutter's
                # real 48dp button. Do not mistake it for a game launch.
                # Scroll until enough of the actual tappable rectangle is seen.
                if x1 > x0 and y1-y0 >= min_visible_height_px:
                    choices.append(((x1-x0)*(y1-y0), x0, y0, x1, y1,
                                    node.get('clickable') == 'true'))
            if choices:
                area, x0, y0, x1, y1, clickable = min(choices)
                # Flutter withholds tap actions (clickable=false) while its
                # scroll view still glides after the probe's own swipe; a tap
                # then only stops the glide. Recorded twice (Puzzle 37710192252,
                # Rhythm 37712754996). Wait for the settled, tappable control.
                if not clickable and settle_waits < 10:
                    settle_waits += 1
                    time.sleep(.6)
                    continue
                x,y = str((x0+x1)//2),str((y0+y1)//2)
                # A brief real finger press avoids a zero-duration ADB tap
                # disappearing between busy software-rendered Flutter frames.
                base.adb('shell', 'input', 'swipe', x, y, x, y, '120')
                time.sleep(2)
                return
            if attempt == scroll_attempts:
                break
            # The assistant panel occupies the bottom of the window. Scroll
            # inside the actual live content viewport, rather than starting
            # a window-relative swipe on that fixed overlay or the side rail.
            scrolls = []
            for node in nodes:
                if node.get('scrollable') != 'true' or node.get('package') != PACKAGE:
                    continue
                bounds = list(map(int,re.findall(r'\d+',node.get('bounds',''))))
                if len(bounds) == 4:
                    x0,y0,x1,y1 = bounds
                    if x1>x0 and y1>y0:
                        scrolls.append(((x1-x0)*(y1-y0),x0,y0,x1,y1))
            if not scrolls:
                time.sleep(.5)
                continue
            _,x0,y0,x1,y1 = max(scrolls)
            x = (x0+x1)//2
            low,high = y0+(y1-y0)*.2, y1-(y1-y0)*.2
            start,end = (low,high) if direction == -1 else (high,low)
            base.adb('shell', 'input', 'swipe', str(x), str(round(start)),
                     str(x), str(round(end)), '400')
            time.sleep(.4)
    capture(out, tag+'-missing')
    raise RuntimeError('No enabled live Flutter control: '+label)


def gold_caption_boxes(image: Image.Image) -> list[list[int]]:
    """Find observed gold surfaces throughout a frame, without control coordinates."""
    width, height = image.size
    # Bound the connected-component scan even on large captured displays.
    reduction = max(4, math.ceil(max(width, height) / 600))
    small = image.resize((math.ceil(width / reduction), math.ceil(height / reduction)),
                         Image.Resampling.NEAREST)
    red, green, blue = small.split()
    mask = ImageChops.multiply(red.point(lambda value: 255 if value >= 140 else 0),
                              green.point(lambda value: 255 if value >= 80 else 0))
    mask = ImageChops.multiply(mask, ImageChops.subtract(red, green).point(
        lambda value: 255 if value >= 15 else 0))
    mask = ImageChops.multiply(mask, ImageChops.subtract(green, blue).point(
        lambda value: 255 if value >= 25 else 0))
    pixels = bytearray(mask.tobytes())
    small_width, small_height = small.size
    sx, sy = width / small_width, height / small_height
    found = []
    for index in range(len(pixels)):
        if not pixels[index]:
            continue
        pixels[index] = 0
        queue = deque([index])
        x0 = x1 = index % small_width
        y0 = y1 = index // small_width
        area = 0
        while queue:
            cell = queue.popleft()
            x, y = cell % small_width, cell // small_width
            x0, x1, y0, y1 = min(x0, x), max(x1, x), min(y0, y), max(y1, y)
            area += 1
            for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                if 0 <= nx < small_width and 0 <= ny < small_height:
                    neighbour = ny * small_width + nx
                    if pixels[neighbour]:
                        pixels[neighbour] = 0
                        queue.append(neighbour)
        component_width, component_height = x1 - x0 + 1, y1 - y0 + 1
        if (component_width * sx < 32 or component_height * sy < 20
                or component_width * sx < component_height * sy
                or component_height * sy > height / 3
                or area / (component_width * component_height) < .3):
            continue
        box = [max(0, math.floor(x0 * sx) - 8), max(0, math.floor(y0 * sy) - 8),
               min(width, math.ceil((x1 + 1) * sx) + 8),
               min(height, math.ceil((y1 + 1) * sy) + 8)]
        found.append((area, box))
    # Every observed candidate must be read. The shared deadline fails closed
    # instead of hiding a later, spatially separate equal caption.
    return [box for _, box in sorted(found, reverse=True)]


def read_component_caption(source: Path, out: Path, tag: str, wanted: str, command,
                           *, timeout: float = 15, clock=time.monotonic) -> list[dict]:
    """Read actual text blocks missed by whole-frame sparse-text segmentation."""
    started = clock()
    deadline = started + timeout
    before = digest(source)
    with Image.open(source) as original:
        image = original.convert('RGB')
    evidence = {'status': 'READING', 'scope': 'Independent OCR; no gameplay or visibility PASS',
                'source': source.name, 'source_sha256': before, 'surface': list(image.size),
                'wanted': wanted, 'confidence_minimum': 15, 'timeout_seconds': timeout,
                'components': [], 'matches': []}
    journal = out / (tag + '-ocr-components.json')
    try:
        if not wanted or timeout <= 0:
            raise ValueError('An exact requested caption and positive OCR deadline are required')
        boxes = gold_caption_boxes(image)
        evidence['observed_component_boxes'] = boxes
        for index, box in enumerate(boxes):
            remaining = deadline - clock()
            if remaining <= 0:
                raise TimeoutError('Screenshot component OCR deadline exceeded')
            variant = 'gold-component-' + str(index)
            prefix = out / (tag + '-ocr-' + variant)
            # Crop only an observed colour component. Recognition sees its
            # original RGB pixels; the requested caption is never painted in.
            image.crop(box).save(prefix.with_suffix('.png'))
            attempt = {'index': index, 'bounds': box, 'image': prefix.with_suffix('.png').name,
                       'tsv': prefix.with_suffix('.tsv').name, 'psm': 6, 'scale': 1}
            evidence['components'].append(attempt)
            remaining = deadline - clock()
            if remaining <= 0:
                raise TimeoutError('Screenshot component OCR deadline exceeded')
            attempt['output'] = command('tesseract', str(prefix.with_suffix('.png')), str(prefix),
                                        '--psm', '6', '-l', 'deu+eng', 'tsv',
                                        timeout=min(10, remaining))
            with prefix.with_suffix('.tsv').open() as stream:
                matches = observed_matches(csv.DictReader(stream, delimiter='\t', quoting=csv.QUOTE_NONE),
                                           tuple(box), 1, image.size, wanted, normalized, variant)
            attempt['matches'] = matches
            if clock() >= deadline:
                raise TimeoutError('Screenshot component OCR deadline exceeded')
            if matches:
                evidence['matches'].extend(matches)
        if digest(source) != before:
            raise RuntimeError('Current screenshot changed during OCR')
        evidence.update(status='READ', matched=bool(evidence['matches']))
        return evidence['matches']
    except Exception as error:
        evidence.update(status='FAIL', error=str(error))
        raise
    finally:
        evidence['elapsed_seconds'] = round(clock() - started, 6)
        journal.write_text(json.dumps(evidence, indent=2, ensure_ascii=False) + '\n')



def image_lines(out: Path, tag: str, wanted: str = '', source_path: Path | None = None,
                timeout: float = 225, exact: bool = False, *,
                all_caption_regions: bool = False,
                reject_captions: tuple[str, ...] = ()) -> list[dict]:
    if all_caption_regions and (not wanted or not exact):
        raise ValueError('Complete caption-region sampling requires an exact caption')
    deadline = time.monotonic() + timeout
    if source_path is None:
        snapshot = capture(out, tag)
        source = out / snapshot['file']
    else:
        source = source_path
    source_before = digest(source)
    with Image.open(source) as original:
        image = original.convert('RGB')
    result = []
    rejected_captions = {normalized(caption) for caption in reject_captions if caption}
    # White UI letters on dark glass can disappear among the detailed 3D
    # background. A second read separates their contrast, without changing
    # any screenshot used as evidence or inventing a control coordinate.
    contrast = image.convert('L').point(lambda value: 0 if value >= 170 else 255)
    # A bright cyan button outline can be grouped with its white text as one
    # unreadable glyph. Separate neutral bright letters by their colour, using
    # the entire current screenshot and retaining the observed word bounds.
    red, green, blue = image.split()
    darkest = ImageChops.darker(ImageChops.darker(red, green), blue)
    lightest = ImageChops.lighter(ImageChops.lighter(red, green), blue)
    bright = darkest.point(lambda value: 255 if value >= 150 else 0)
    neutral = ImageChops.subtract(lightest, darkest).point(
        lambda value: 255 if value <= 45 else 0)
    white_text = ImageChops.invert(ImageChops.multiply(bright, neutral))
    # The original gold action uses dark navy lettering. White-letter masks
    # cannot read it. Filter that colour across the ENTIRE current screenshot,
    # never an assumed button region, glyph shape or fabricated caption.
    navy_neutral = ImageChops.difference(red, green).point(
        lambda value: 255 if value <= 12 else 0)
    navy_dark = red.point(lambda value: 255 if 18 <= value <= 85 else 0)
    navy_blue = ImageChops.subtract(blue, red).point(
        lambda value: 255 if 20 <= value <= 75 else 0)
    navy_text = ImageChops.invert(ImageChops.multiply(
        ImageChops.multiply(navy_neutral, navy_dark), navy_blue))
    # The German model can miss short UI phrases that the Latin/English model
    # reads correctly. Keep both reads, with independent observed word bounds.
    # On the 2176 px Fold inner surface the gold action's navy letters are about
    # 50 px tall; doubled they exceed what --psm 11 segments, and every variant
    # missed „Weiter“ (run 38690593489, kart API 35). The same mask is read once
    # more at its captured size; its bounds are divided by that scale only.
    variants = [('contrast',contrast,'deu+eng',2),('raw',image,'deu+eng',2),
                ('white-text',white_text,'deu+eng',2),('white-latin',white_text,'eng',2),
                ('navy-latin',navy_text,'eng',2),('navy-latin-1x',navy_text,'eng',1)]
    # Actual a31 learning frames use dark teal (#1d3540) on the gold action.
    # Its green/red difference is outside the Kart navy mask. Read those pixels
    # across the entire unchanged frame, after all existing variants; do not
    # assume a button region or substitute the requested text for OCR output.
    # Retain antialiased edges between teal ink and gold, not just solid core
    # pixels: a core-only mask fragmented these actual 40 px letters.
    teal_dark = red.point(lambda value: 255 if 18 <= value <= 110 else 0)
    teal_blue = blue.point(lambda value: 255 if 40 <= value <= 110 else 0)
    teal_balance = ImageChops.difference(green, blue).point(
        lambda value: 255 if value <= 65 else 0)
    teal_ink = ImageChops.multiply(ImageChops.multiply(teal_dark, teal_blue), teal_balance)
    if teal_ink.getbbox():
        variants.append(('teal-text-1x', ImageChops.invert(teal_ink), 'deu+eng', 1))
    for variant, pixels, language, scale in variants:
        remaining = deadline - time.monotonic()
        if remaining <= 0:
            raise TimeoutError('Current native screenshot OCR deadline exceeded')
        expanded = out / 'ocr-work.png'
        pixels.resize((image.width*scale,image.height*scale)).save(expanded)
        prefix = out / (tag+'-ocr-'+variant)
        base.command('tesseract',str(expanded),str(prefix),'--psm','11',
                     '-l',language,'tsv',timeout=min(45, remaining))
        groups: dict[tuple,list[dict]] = {}
        with prefix.with_suffix('.tsv').open() as stream:
            # Tesseract-TSV ist nie gequotet; ein erkanntes „"“ verschmolz sonst
            # viele Zeilen zu einem Feld mit falschen Koordinaten.
            for word in csv.DictReader(stream,delimiter='\t',quoting=csv.QUOTE_NONE):
                if not word.get('text','').strip() or float(word['conf']) < 15:
                    continue
                key=tuple(word[k] for k in ('page_num','block_num','par_num','line_num'))
                groups.setdefault(key,[]).append(word)
        for words in groups.values():
            words.sort(key=lambda word:int(word['left']))
            spans=[words]
            # Use the exact phrase's own OCR bounds when adjacent toolbar
            # buttons appear in the same text line. Its line midpoint could
            # otherwise land on a different button.
            for start in range(len(words)):
                for end in range(start+1,min(len(words),start+8)+1):
                    span=words[start:end]
                    span_text = normalized(' '.join(word['text'] for word in span))
                    if span_text == wanted or span_text in rejected_captions:
                        spans.append(span)
            for span in spans:
                x0=min(int(word['left']) for word in span)/scale
                y0=min(int(word['top']) for word in span)/scale
                x1=max(int(word['left'])+int(word['width']) for word in span)/scale
                y1=max(int(word['top'])+int(word['height']) for word in span)/scale
                result.append({'text':' '.join(word['text'] for word in span),
                               'bounds':[x0,y0,x1,y1],'variant':variant})
        if rejected_captions:
            # Only an explicitly opted-in, actually observed complete caption
            # rejects this frame. Preserve the existing source/time contract
            # before recording negative evidence; this never accepts a return.
            rejected = [line for line in result
                        if normalized(line['text']) in rejected_captions and
                        0 <= line['bounds'][0] < line['bounds'][2] <= image.width and
                        0 <= line['bounds'][1] < line['bounds'][3] <= image.height]
            if rejected:
                if digest(source) != source_before:
                    raise RuntimeError('Current screenshot changed during OCR')
                if time.monotonic() >= deadline:
                    raise TimeoutError('Current native screenshot OCR deadline exceeded')
                (out / (tag + '-ocr.json')).write_text(
                    json.dumps(result, indent=2, ensure_ascii=False))
                (out / (tag + '-ocr-rejected.json')).write_text(json.dumps({
                    'status': 'REJECTED_FRAME', 'source': source.name,
                    'source_sha256': source_before, 'surface': list(image.size),
                    'variant': variant, 'observed_captions': rejected,
                    'scope': 'Negative current-frame evidence only; no input or positive acceptance',
                }, indent=2, ensure_ascii=False) + '\n')
                raise RuntimeError('Rejected captured Flutter frame: observed caption ' +
                                   rejected[0]['text'])
        if not all_caption_regions and wanted and any(
                wanted == normalized(line['text']) if exact
                else wanted in normalized(line['text']) for line in result):
            break
    if wanted and (all_caption_regions or not any(
            wanted == normalized(line['text']) if exact
            else wanted in normalized(line['text']) for line in result)):
        # Read every observed gold component, including when whole-frame OCR
        # found an instruction containing the requested action word. Keep all
        # distinct physical matches for the caller's ambiguity/role checks.
        remaining = deadline - time.monotonic()
        if remaining <= 0:
            raise TimeoutError('Current native screenshot OCR deadline exceeded')
        result.extend(read_component_caption(source, out, tag, wanted, base.command,
                                             timeout=min(15, remaining)))
    if not all_caption_regions and wanted and not any(
            wanted == normalized(line['text']) if exact
            else wanted in normalized(line['text']) for line in result):
        # The API 36 cover frame has a visible empty ITEM caption which all four
        # whole-frame variants miss among adjacent 3D edges. Read the same full
        # screenshot through systematic overlapping tiles, retaining actual
        # word bounds; never guess a button region or manufacture a label.
        remaining = deadline - time.monotonic()
        if remaining <= 0:
            raise TimeoutError('Current native screenshot OCR deadline exceeded')
        result.extend(read_tiled_word(source, out, tag, wanted, normalized, base.command,
                                     timeout=min(45, remaining)))
    if digest(source) != source_before:
        raise RuntimeError('Current screenshot changed during OCR')
    if time.monotonic() >= deadline:
        raise TimeoutError('Current native screenshot OCR deadline exceeded')
    (out/(tag+'-ocr.json')).write_text(json.dumps(result,indent=2,ensure_ascii=False))
    return result


def standalone_caption_target(lines: list[dict], label: str, *, pixels: list[int]) -> tuple[dict | None, dict]:
    """Separate a complete caption from its word span inside another OCR line."""
    wanted = normalized(label)
    if (len(pixels) != 2 or any(type(value) is not int or value <= 0 for value in pixels)):
        raise RuntimeError('Invalid observed standalone-caption dimensions')

    def rectangle(row):
        box = row.get('bounds')
        if (not isinstance(box, (list, tuple)) or len(box) != 4
                or any(isinstance(value, bool) or not isinstance(value, (int, float))
                       or not math.isfinite(value) for value in box)
                or not 0 <= box[0] < box[2] <= pixels[0]
                or not 0 <= box[1] < box[3] <= pixels[1]):
            raise RuntimeError('Invalid observed standalone-caption bounds')
        return box

    independent, embedded = [], []
    for row in lines:
        if normalized(row['text']) != wanted:
            continue
        box = rectangle(row)
        contexts = []
        for other in lines:
            text = normalized(other['text'])
            if (other.get('variant') != row.get('variant') or text == wanted
                    or wanted not in text):
                continue
            outer = rectangle(other)
            if outer[0] <= box[0] and outer[1] <= box[1] and outer[2] >= box[2] and outer[3] >= box[3]:
                contexts.append(other)
        if contexts:
            embedded.append({'caption': row, 'containing_lines': contexts})
        else:
            independent.append(row)
    selection = {'policy': 'exact caption outside a longer same-variant OCR line',
                 'independent': independent, 'embedded_word_spans': embedded}
    if not independent:
        return None, selection
    for index, left in enumerate(independent):
        a = rectangle(left)
        for right in independent[index + 1:]:
            b = rectangle(right)
            overlap = max(0, min(a[2], b[2]) - max(a[0], b[0])) * max(0, min(a[3], b[3]) - max(a[1], b[1]))
            union = (a[2] - a[0]) * (a[3] - a[1]) + (b[2] - b[0]) * (b[3] - b[1]) - overlap
            if overlap / union < .6:
                raise RuntimeError('Ambiguous distinct standalone caption controls: ' + label)
    # All surviving observations refer to the same physical caption. Choose a
    # deterministic original rectangle, independent of the OCR result order.
    selected = min(independent, key=lambda row: tuple(row['bounds']))
    selection['selected'] = selected
    return selected, selection


def native_tap(out: Path, label: str, tag: str, timeout: float = 120,
               exact: bool = False, missing_caption=None, *,
               orientation: str = 'landscape', standalone_caption: bool = False) -> None:
    """Wait for current full-surface evidence and two observed targets, then press once."""
    if standalone_caption and not exact:
        raise ValueError('Standalone caption selection requires an exact caption')
    wanted = normalized(label)
    anchors = {'rucksack': 'right-toolbar', 'neuespuzzlebeginnen': 'center-panel',
               'gespeichertespuzzlefortsetzen': 'center-panel'}
    started = time.monotonic()
    deadline = started + timeout
    evidence = {'status': 'WAITING', 'label': label, 'timeout_seconds': timeout,
                'exact_caption_required': exact, 'orientation_policy': orientation,
                'scope': 'Observed touch prerequisites; post-action assertions still required',
                'frames': []}
    journal = out / (tag + '-surface-readiness.json')
    previous = None
    previous_missing_frame = None
    attempt = 0
    try:
        while time.monotonic() < deadline:
            name = f'{tag}-{attempt}'
            attempt += 1
            snapshot = capture(out, name, timeout=deadline - time.monotonic())
            source = out / snapshot['file']
            frame = inspect_surface(source, orientation=orientation)
            frame['captured_after_seconds'] = round(time.monotonic() - started, 6)
            evidence['frames'].append(frame)
            if not frame['acceptable_for_target_sampling']:
                previous = None
                previous_missing_frame = None
                time.sleep(min(1.5, max(0, deadline - time.monotonic())))
                continue
            remaining = deadline - time.monotonic()
            if remaining <= 0:
                break
            if standalone_caption:
                lines = image_lines(out, name, wanted, source_path=source, timeout=remaining,
                                    exact=True, all_caption_regions=True)
                selected, selection = standalone_caption_target(lines, label, pixels=frame['pixels'])
                frame['caption_selection'] = selection
                matches = [selected] if selected is not None else []
            else:
                lines = image_lines(out, name, wanted, source_path=source, timeout=remaining,
                                    exact=exact)
                matches = [line for line in lines
                           if (wanted == normalized(line['text']) if exact
                               else wanted in normalized(line['text']))]
            if not matches:
                frame['reasons'].append('actual requested caption not observed')
                previous = None
                if missing_caption is not None:
                    if deadline - time.monotonic() <= 0:
                        break
                    recovery = missing_caption(frame, lines, source, deadline=deadline,
                                               previous_missing_frame=previous_missing_frame)
                    frame['missing_caption_recovery'] = recovery
                    previous_missing_frame = None if recovery.get('status') == 'SWIPE_SENT' else frame
            else:
                previous_missing_frame = None
                selected = min(matches, key=lambda line: len(line['text']))
                observed = target_observation(frame, selected['bounds'], previous,
                                               anchor=anchors.get(wanted, ''))
                frame['target'] = observed
                previous = observed
                if observed['stable_observed_target']:
                    if digest(source) != frame['source_sha256']:
                        raise RuntimeError('Current native screenshot changed during target observation')
                    remaining = deadline - time.monotonic()
                    if remaining <= 0:
                        break
                    x0, y0, x1, y1 = observed['bounds']
                    x, y = str(round((x0+x1)/2)), str(round((y0+y1)/2))
                    evidence['final_observed_bounds'] = observed['bounds']
                    evidence['touch'] = [int(x), int(y)]
                    base.adb('shell', 'input', 'swipe', x, y, x, y, '120',
                             timeout=min(15, remaining))
                    evidence['status'] = 'TOUCH_SENT'
                    time.sleep(min(1.5, max(0, deadline - time.monotonic())))
                    return
            time.sleep(min(1.5, max(0, deadline - time.monotonic())))
        raise TimeoutError('Current native surface/target did not settle before touch: ' + label)
    except Exception as error:
        evidence.update(status='FAIL', error=str(error))
        raise
    finally:
        evidence['elapsed_seconds'] = round(time.monotonic() - started, 6)
        journal.write_text(json.dumps(evidence, indent=2, ensure_ascii=False) + '\n')


def native_text(out: Path, label: str, tag: str, tap: bool = False, settle: bool = False,
                exact: bool = False, *, orientation: str = 'landscape',
                standalone_caption: bool = False) -> None:
    # All native presses need this guard, including Puzzle's previously
    # settle=False first start. Keep the existing keyword for callers.
    if tap:
        if standalone_caption:
            return native_tap(out, label, tag, exact=exact, orientation=orientation,
                              standalone_caption=True)
        return native_tap(out, label, tag, exact=exact, orientation=orientation)
    if standalone_caption:
        raise ValueError('Standalone caption selection is reserved for an exact press')
    wanted = normalized(label)
    for attempt in range(10):
        lines = image_lines(out, f'{tag}-{attempt}', wanted, exact=exact)
        matches = [line for line in lines
                   if (wanted == normalized(line['text']) if exact
                       else wanted in normalized(line['text']))]
        if matches:
            return
        time.sleep(2)
    raise RuntimeError('Current native screenshot lacks '+label)


def flutter_return_capture(out: Path, tag: str) -> dict:
    """Do not label a compositor's last Godot buffer as a Flutter return."""
    foreground = ''
    for _ in range(15):
        try:
            foreground = base.foreground()
        except RuntimeError:
            foreground = ''
        if PACKAGE in foreground and 'LumoGameActivity' not in foreground:
            break
        time.sleep(1)
    else:
        raise RuntimeError('Flutter activity did not resume after the native game')
    # A resumed component alone does not prove a new frame was rendered.
    # Observe an exact current Flutter navigation caption, not the native
    # pause action "Zur Spieleauswahl" or a saved accessibility snapshot.
    native_text(out, 'Spielen', tag+'-flutter-visible', exact=True)
    shot = capture(out, tag)
    (out/(tag+'-flutter-return.json')).write_text(json.dumps({
        'status': 'PASS', 'foreground': foreground,
        'exact_visible_caption': 'Spielen', 'capture': shot,
        'scope': 'Observed current Flutter frame after private game exit',
    }, indent=2, ensure_ascii=False)+'\n')
    return shot


def enter(out: Path, title: str, header: str, tag: str, launch_label: str = '') -> None:
    flutter_tap(out, launch_label or title+' spielen', tag+'-launch')
    for _ in range(60):
        # Android has no resumed activity during the real portrait/landscape
        # transition. Wait for the requested native foreground, keeping the
        # process/header checks below; do not abort on that transient gap.
        try:
            foreground = base.foreground()
        except RuntimeError:
            foreground = ''
        if 'LumoGameActivity' in foreground:
            break
        time.sleep(1)
    else:
        raise RuntimeError('Private game activity did not launch: '+title)
    if not base.adb('shell','pidof',PACKAGE+':lumo_game',check=False):
        raise RuntimeError('Native game process missing')
    time.sleep(4)
    native_text(out, header, tag+'-header')


def leave(out: Path, tag: str, already_menu: bool = False, return_label: str = '', *,
          orientation: str = 'landscape') -> None:
    if not already_menu:
        base.adb('shell','input','keyevent','KEYCODE_BACK')
        time.sleep(1)
    if return_label:
        native_text(out,return_label,tag+'-pause',tap=True,exact=True,orientation=orientation)
    else:
        native_text(out,'Zur Spielewelt',tag+'-pause',tap=True,orientation=orientation)
    for _ in range(15):
        if not base.adb('shell','pidof',PACKAGE+':lumo_game',check=False):
            break
        time.sleep(1)
    else:
        raise RuntimeError('Private game process did not stop after returning')
    if 'LumoGameActivity' in base.foreground():
        raise RuntimeError('Game activity is still foreground')
    capture(out,tag+'-returned-to-app')


def prefs(out: Path, tag: str) -> dict:
    raw = base.adb('exec-out','cat',f'/data/user/0/{PACKAGE}/shared_prefs/FlutterSharedPreferences.xml')
    (out/(tag+'-preferences.xml')).write_text(raw)
    return {node.get('name'):node.text for node in ET.fromstring(raw)}


def wallet(out: Path, tag: str) -> dict:
    raw = prefs(out,tag).get('flutter.lumo_reward_wallet_v1','{}')
    return json.loads(raw)


def saves(out: Path, kind: str, tag: str) -> dict[str,dict]:
    paths = base.adb('shell','find',f'/data/user/0/{PACKAGE}',
                     '-maxdepth','8','-type','f','-name',f'lumo_{kind}_*.json').splitlines()
    result = {}
    for path in paths:
        name = Path(path).name
        if not re.fullmatch(r'lumo_'+kind+r'_p_[a-f0-9]{32}(?:_[1-6])?\.json',name):
            raise RuntimeError('Save identity is not an opaque per-profile key: '+name)
        data = json.loads(base.adb('exec-out','cat',path))
        result[name] = data
        (out/(tag+'-'+name)).write_text(json.dumps(data,indent=2))
    if not result:
        raise RuntimeError('No durable native save for '+kind)
    return result


def package_identity(out: Path, tag: str) -> dict:
    raw = base.adb('shell','dumpsys','package',PACKAGE)
    (out/(tag+'-package.txt')).write_text(raw)
    uid_output = base.adb('shell','cmd','package','list','packages','-U',PACKAGE)
    (out/(tag+'-package-uid.txt')).write_text(uid_output)
    uid = re.search(r'^package:'+re.escape(PACKAGE)+r'\s+uid:(\d+)',uid_output,re.M)
    if not uid:
        raise RuntimeError('Installed package UID missing from PackageManager')
    result = {'userId':uid.group(1)}
    for key in ('firstInstallTime','versionCode','versionName'):
        match = re.search(r'\b'+key+r'=([^\n]+)',raw)
        if not match:
            raise RuntimeError('Installed package metadata missing '+key)
        result[key] = match[1].strip()
    return result


def ime_character(out: Path, char: str, tag: str, ime_package: str) -> None:
    """Tap a freshly observed software key, including an observed Shift key."""
    shifted = False
    for attempt in range(20):
        nodes = live.live_nodes(out, f'{tag}-keyboard-{attempt}')
        keys = [n for n in nodes if n.get('package') == ime_package and
                n.get('clickable') == 'true' and n.get('enabled') == 'true']
        matches = [n for n in keys if n.get('content-desc') == char]
        action = char
        if not matches and not shifted and any(
                n.get('content-desc') == char.swapcase() for n in keys):
            matches = [n for n in keys if n.get('content-desc') == 'Shift']
            action = 'Shift'
        if len(matches) > 1:
            raise RuntimeError('Ambiguous visible IME key: '+action)
        if not matches:
            time.sleep(.5)
            continue
        bounds = list(map(int, re.findall(r'-?\d+', matches[0].get('bounds', ''))))
        if len(bounds) != 4:
            raise RuntimeError('Observed IME key has no touch bounds')
        x0,y0,x1,y1 = bounds
        if min(x0,y0) < 0 or x1 <= x0 or y1 <= y0:
            raise RuntimeError('Observed IME key is outside the display')
        record = out / 'profile-ime-taps.json'
        events = json.loads(record.read_text()) if record.exists() else []
        events.append({'requested_character':char, 'tapped_label':action,
                       'package':ime_package, 'observed_bounds':bounds})
        record.write_text(json.dumps(events, indent=2)+'\n')
        base.adb('shell','input','tap',str((x0+x1)//2),str((y0+y1)//2))
        if action == char:
            return
        shifted = True
        time.sleep(.5)
    raise RuntimeError('Visible IME key was not available: '+char)


def dismiss_intro_if_visible(out: Path, nodes: list[dict], tag: str) -> bool:
    """Tap the observed intro button once; callers must still observe home."""
    if intro_skip_target(nodes, PACKAGE) is None:
        return False
    capture(out, tag + '-intro-before-skip')
    target = intro_skip_target(live.live_nodes(out, tag + '-intro-confirm'), PACKAGE)
    if target is None:
        return False
    x, y = map(str, target)
    base.adb('shell', 'input', 'swipe', x, y, x, y, '120')
    print('[IntroNavigation] Observed Lumo intro and pressed Skip', flush=True)
    time.sleep(2)
    return True


def finish_tutorial_if_visible(out: Path, tag: str, wait: float = 12) -> bool:
    """End the guided first-run tutorial through its own two real controls.

    Only a profile created in a current APK gets the tutorial; older APKs never
    show it, so the bounded wait simply expires. Run 48555166316 stayed inside
    the open "Tutorial überspringen?" question for the whole tour.
    """
    deadline = time.monotonic() + wait
    seen, clear, attempt = False, 0, 0
    while time.monotonic() < deadline:
        found = tutorial_skip_target(live.live_nodes(out, f'{tag}-{attempt}'), PACKAGE)
        attempt += 1
        if found is None:
            clear += 1
            if seen and clear >= 2:
                print('[TutorialNavigation] Guided tutorial ended; home is free', flush=True)
                return True
            time.sleep(1)
            continue
        clear = 0
        if not seen:
            capture(out, tag + '-tutorial-before-skip')
            seen = True
            deadline = time.monotonic() + 30
        kind, (x, y) = found
        base.adb('shell', 'input', 'swipe', str(x), str(y), str(x), str(y), '120')
        print(f'[TutorialNavigation] Observed guided tutorial and pressed {kind}', flush=True)
        time.sleep(2)
    if seen:
        capture(out, tag + '-tutorial-still-open')
        raise RuntimeError('Guided tutorial stayed open after its own skip controls')
    return False


def onboard(out: Path) -> dict:
    flutter_tap(out,"Los geht's!",'onboard-welcome')
    nodes = live.live_nodes(out,'onboard-name')
    fields = [n for n in nodes if n.get('class') == 'android.widget.EditText'
              and n.get('package') == PACKAGE]
    if len(fields) != 1:
        raise RuntimeError('One observed profile name field is required')
    # Flutter's virtual EditText does not accept Android ACTION_SET_TEXT here.
    # Use the observed field and real key input, confirming each character in
    # fresh accessibility before closing the IME on the slow Mesa emulator.
    bounds = list(map(int,re.findall(r'\d+',fields[0].get('bounds',''))))
    if len(bounds) != 4:
        raise RuntimeError('Observed profile field has no touch bounds')
    x0,y0,x1,y1 = bounds
    base.adb('shell','input','tap',str((x0+x1)//2),str((y0+y1)//2))
    time.sleep(2)
    android_sdk = int(base.adb('shell', 'getprop', 'ro.build.version.sdk'))
    ime_package = base.adb('shell', 'settings', 'get', 'secure',
                           'default_input_method').split('/', 1)[0]
    prefix = ''
    for char in 'LumoTest':
        # On API 36 the raw adb hardware-key path duplicated the first letter
        # in two recorded baseline runs. Use the actual visible software
        # keyboard and retain exact per-character/profile persistence checks.
        if android_sdk >= 36:
            ime_character(out, char, f'onboard-char-{len(prefix)+1}', ime_package)
        else:
            base.adb('shell','input','text',char)
        prefix += char
        for attempt in range(20):
            nodes = live.live_nodes(out,f'onboard-name-written-{len(prefix)}-{attempt}')
            if any(n.get('class') == 'android.widget.EditText' and
                   n.get('text') == prefix for n in nodes):
                break
            time.sleep(.5)
        else:
            raise RuntimeError('Real profile typing did not reach '+prefix)
    time.sleep(1)
    # Close only an IME that is actually in the current accessibility tree.
    # An unconditional Android Back left the app when typing had already
    # dismissed the keyboard (recorded run 37762147009, treasure/API35).
    keyboard_nodes = live.live_nodes(out, 'onboard-ime-before-dismiss')
    if any(n.get('package') == ime_package for n in keyboard_nodes):
        base.adb('shell','input','keyevent','KEYCODE_BACK')
        time.sleep(1)
    base.tap_label(out,'Weiter','onboard-name-next')
    base.tap_label(out,'Weiter','onboard-age-next')
    base.tap_label(out,'Profil speichern','onboard-grade-save')
    intro_skipped = False
    tutorial_seen = False
    tutorial_actions = set()
    home_reads = 0
    for attempt in range(40):
        tag = f'onboard-home-{attempt}'
        nodes = live.live_nodes(out, tag)
        if not intro_skipped and dismiss_intro_if_visible(out, nodes, tag):
            intro_skipped = True
            home_reads = 0
            continue
        if tutorial_visible(nodes, PACKAGE) or observed_button(
                nodes, PACKAGE, TUTORIAL_SKIP):
            tutorial_seen = True
            home_reads = 0
            target = tutorial_skip_target(nodes, PACKAGE)
            if target is not None:
                kind, _ = target
                if kind not in tutorial_actions:
                    capture(out, f'onboard-tutorial-before-{kind}')
                # Recheck the exact control after the capture, before using
                # its coordinates. No fallback tap on obscured home controls.
                fresh = tutorial_skip_target(
                    live.live_nodes(out, tag + '-tutorial-target'), PACKAGE)
                if fresh is not None and fresh[0] == kind:
                    _, (x, y) = fresh
                    base.adb('shell', 'input', 'swipe',
                             str(x), str(y), str(x), str(y), '120')
                    tutorial_actions.add(kind)
                    time.sleep(2)
                    continue
            time.sleep(1)
            continue
        if 'LumoTest' in base.accessible_text(nodes):
            home_reads += 1
            if home_reads >= 2:
                break
        else:
            home_reads = 0
        time.sleep(1)
    else:
        if tutorial_seen:
            capture(out, 'onboard-tutorial-still-open')
            raise RuntimeError('Guided tutorial did not clear through its own controls')
        raise RuntimeError('Saved full profile name missing from actual home UI')
    # Bounded second look with the original helper: a tutorial that appears
    # only after the home name was read is still ended through its own controls.
    tutorial_finished = ('confirm' in tutorial_actions
                         or finish_tutorial_if_visible(out, 'onboard-tutorial'))
    home = capture_flutter_ready(out,'07_home_after_onboarding')
    # One accessibility read 2 s after the tap missed a still-building games
    # page (run 38909874763, same app that passed in run 38892673870). Wait
    # boundedly for a real games entry; the current navigation says "Spielen".
    for label in ('Spiele', 'Spielen'):
        try:
            base.tap_label(out, label, 'home-to-games' + ('' if label == 'Spiele' else '-spielen'))
        except RuntimeError:
            continue
        for attempt in range(10):
            nodes = live.live_nodes(out, f'onboard-games-{label}-{attempt}')
            if games_page_ready(nodes, PACKAGE):
                games = capture(out,'08_games_after_navigation')
                return {'status':'PASS','profile_name':'LumoTest','captures':[home,games],
                        'games_label':label, 'intro_skipped_via_observed_control': intro_skipped,
                        'tutorial_finished_via_observed_control': tutorial_finished}
            time.sleep(1)
    capture(out,'08_games_after_navigation')
    raise RuntimeError('Actual games entry missing after onboarding')


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--baseline',type=Path)
    parser.add_argument('--candidate',type=Path)
    parser.add_argument('--ocr-fixture',type=Path)
    parser.add_argument('--ocr-label',action='append')
    parser.add_argument('--game-scope',choices=('all','build','puzzle','rhythm','treasure','kart'),default='all')
    parser.add_argument('--out',type=Path,required=True)
    args = parser.parse_args()
    out = args.out
    out.mkdir(parents=True,exist_ok=True)
    if args.ocr_fixture:
        for label in args.ocr_label or ('LUMO BAUWELT','Bauziele','Mein Bauwerk testen'):
            wanted=normalized(label)
            lines=image_lines(out,'fixture-'+wanted,wanted,args.ocr_fixture)
            matches=[line for line in lines if wanted in normalized(line['text'])]
            if not matches:
                raise RuntimeError('Actual APK screenshot OCR regression: '+label)
            print('[OCRPreflight] PASS:',label,min(matches,key=lambda line:len(line['text'])),flush=True)
        return 0
    if args.baseline is None or args.candidate is None:
        parser.error('--baseline and --candidate are required for actual Android play')
    selected=['build','puzzle','rhythm','treasure','kart'] if args.game_scope=='all' else [args.game_scope]
    result = {'tested_games':selected,'status':'RUNNING','source':SOURCE,'godot':GODOT,
              'harness':base.command('git','rev-parse','HEAD'),
              'scope':'Actual Android APK update, native scene launches, pause/back, saves and reward replay',
              'not_tested':['physical Samsung/Fold','60 FPS','reference-video pixel parity',
                            'full native treasure journey','full rhythm song with taps','full puzzle completion']}
    try:
        if digest(args.baseline) != BASE_DIGEST:
            raise RuntimeError('Baseline APK digest mismatch')
        provenance = json.loads((args.candidate.parent/'BUILD-PROVENANCE.json').read_text())
        if (provenance['flutter_source_commit'] != SOURCE or
            provenance['tracked_source_clean'] is not True or
            provenance['godot']['revision'] != GODOT or
            provenance['signingCertificateSha256'] != CERT or
            provenance['versionCode'] != EXPECTED_VERSION or
            provenance['sha256'] != digest(args.candidate)):
            raise RuntimeError('Candidate provenance mismatch')
        result['apk_sha256'] = digest(args.candidate)
        result['emulator_root_readiness'] = ensure_rooted_emulator(base.adb, out)
        result['android_sdk'] = int(base.adb('shell', 'getprop', 'ro.build.version.sdk'))
        expected_sdk = os.environ.get('LUMO_EXPECT_ANDROID_API')
        if expected_sdk and result['android_sdk'] != int(expected_sdk):
            raise RuntimeError('Emulator Android API does not match the requested test')
        base.display(1080,2400,480)
        baseline_install = base.adb('install','-r','--no-streaming',str(args.baseline),timeout=180)
        if 'Success' not in baseline_install:
            raise RuntimeError('Baseline installation failed')
        (out/'baseline-install.txt').write_text(baseline_install)
        base.launch(out,'baseline')
        result['onboarding'] = onboard(out)
        before_package = package_identity(out,'baseline')
        before_profile = prefs(out,'baseline').get('flutter.lumo_active_profile')
        if not before_profile or 'LumoTest' not in before_profile:
            raise RuntimeError('Baseline profile was not actually persisted')
        base.adb('shell','am','force-stop',PACKAGE)
        update = base.adb('install','-r','--no-streaming',str(args.candidate),timeout=180)
        (out/'update-install.txt').write_text(update)
        after_package = package_identity(out,'updated')
        if ('Success' not in update or not after_package['versionCode'].startswith(str(EXPECTED_VERSION)) or
            after_package['userId'] != before_package['userId'] or
            after_package['firstInstallTime'] != before_package['firstInstallTime']):
            raise RuntimeError('In-place update with unchanged installation identity failed')
        base.adb('shell','svc','wifi','disable')
        base.adb('shell','svc','data','disable')
        base.adb('shell','cmd','connectivity','airplane-mode','enable')
        if base.adb('shell','settings','get','global','airplane_mode_on') != '1':
            raise RuntimeError('Offline mode not confirmed')
        base.adb('logcat','-c')
        base.launch(out,'updated-offline')
        if prefs(out,'updated').get('flutter.lumo_active_profile') != before_profile:
            raise RuntimeError('Actual old profile changed during update')
        if 'LumoTest' not in base.accessible_text(live.live_nodes(out,'updated-profile')):
            raise RuntimeError('Old profile missing from updated home UI')
        capture(out,'01_updated_profile')
        flutter_tap(out,'Spielen','updated-games')
        base.display(1920,1080,240)
        capture(out,'02_updated_games_landscape')
        # Keep the emulator's natural surface portrait for sensor-landscape:
        # Android rotates 1080x1920 into the game's actual 1920x1080 surface.
        base.display(1080,1920,300)
        start_wallet = wallet(out,'before-build')
        result['update'] = {'status':'PASS','before':before_package,'after':after_package,
                            'profile_retained':True,'offline':True}

        first_wallet=start_wallet

        if 'build' in selected:
            enter(out,'Bauwelt','LUMO BAUWELT','02_build')
            native_text(out,'Bauziele','build-goals',tap=True)
            native_text(out,'Ein Zuhause bauen','build-house-goal',tap=True)
            native_text(out,'Mein Bauwerk testen','build-test-house',tap=True)
            # The durable goal-card state stays legible on dark glass; the
            # transient white toast can overlap the detailed landscape.
            # Persisted completion and exact wallet deltas are checked below.
            native_text(out,'Schon geschafft','build-house-passed')
            capture(out,'03_build_house_passed')
            leave(out,'build-exit')
            stored_build = saves(out,'build','build-saved')
            if not any('house' in data.get('completed',[]) for data in stored_build.values()):
                raise RuntimeError('Completed house was not in the persisted build state')
            first_wallet = wallet(out,'after-build')
            if (first_wallet.get('stars',0)-start_wallet.get('stars',0) != 3 or
                first_wallet.get('xp',0)-start_wallet.get('xp',0) != 24):
                raise RuntimeError('Completed native build reward was not exactly 3 stars / 24 XP')
            enter(out,'Bauwelt','LUMO BAUWELT','04_build_resume')
            native_text(out,'Schon geschafft','build-resumed-goal')
            native_text(out,'Mein Bauwerk testen','build-repeat-test',tap=True)
            leave(out,'build-repeat-exit')
            if wallet(out,'after-build-replay') != first_wallet:
                raise RuntimeError('Replaying the saved build goal duplicated a reward')
            result['build'] = {'status':'PASS','reward_stars':3,'reward_xp':24,
                                'save_and_relaunch':True,'replay_deduplicated':True}

        if 'puzzle' in selected:
            enter(out,'Puzzle-Atelier','LUMOS PUZZLE','05_puzzle')
            native_text(out,'Neues Puzzle beginnen','puzzle-start',tap=True)
            # The selection screen also has an Ein Tipp toolbar. Observe the
            # real started model before pressing it; a missed start must fail.
            native_text(out,'0 / 12 Teile · 0 Tipps','puzzle-started-state')
            started_puzzle = next(iter(saves(out,'puzzle','puzzle-started').values()))
            if started_puzzle.get('count') != 12 or len(started_puzzle.get('pieces', [])) != 12:
                raise RuntimeError('Actual puzzle start did not create and save 12 pieces')
            native_text(out,'Ein Tipp','puzzle-hint',tap=True)
            capture(out,'06_puzzle_playing')
            leave(out,'puzzle-exit')
            stored_puzzle = saves(out,'puzzle','puzzle-saved')
            original = next(iter(stored_puzzle.values()))
            if original.get('count') != 12 or original.get('hints') != 1:
                raise RuntimeError('Real puzzle choice or hint was not saved')
            enter(out,'Puzzle-Atelier','LUMOS PUZZLE','07_puzzle_resume')
            native_text(out,'Gespeichertes Puzzle fortsetzen','puzzle-continue',tap=True)
            leave(out,'puzzle-resumed-exit')
            restored = next(iter(saves(out,'puzzle','puzzle-resumed').values()))
            if any(restored.get(key) != original.get(key)
                   for key in ('count','motif','result_id','hints','pieces')):
                raise RuntimeError('Puzzle resumed a different stored state')
            result['puzzle'] = {'status':'PASS','parts':12,'hints':1,'save_and_relaunch':True}

        if 'rhythm' in selected:
            enter(out,'Rhythm Party','LUMO STERNENRHYTHMUS','08_rhythm')
            native_text(out,'Los geht','rhythm-start',tap=True)
            time.sleep(7)
            capture(out,'09_rhythm_notes')
            leave(out,'rhythm-exit')
            result['rhythm'] = {'status':'PASS','actual_song_started':True,'pause_return':True}

        if 'treasure' in selected:
            enter(out,'Schatzsuche','LUMOS STERNENSCHATZ','10_treasure')
            native_text(out,'Rucksack','treasure-inventory',tap=True,settle=True)
            native_text(out,'Dein Abenteuer','treasure-inventory-visible')
            capture(out,'11_treasure_inventory')
            native_text(out,'Weiter erkunden','treasure-inventory-close',tap=True)
            leave(out,'treasure-exit')
            treasure = next(iter(saves(out,'treasure','treasure-saved').values()))
            enter(out,'Schatzsuche','LUMOS STERNENSCHATZ','12_treasure_resume')
            leave(out,'treasure-resumed-exit')
            resumed = next(iter(saves(out,'treasure','treasure-resumed').values()))
            if any(resumed.get(key) != treasure.get(key) for key in ('chapter','result_id')):
                raise RuntimeError('Treasure chapter or identity changed on relaunch')
            result['treasure'] = {'status':'PASS','inventory_visible':True,'save_and_relaunch':True}

        if 'kart' in selected:
            # The real production wordmark is two independently rendered
            # lines, not the obsolete single-line "LUMO / KART" caption.
            # Observe the actual mode card, then retain untouched screenshots.
            enter(out,'Lumo Kart','Einzelrennen','14_kart',launch_label='Losfahren')
            native_text(out,'Weiter','kart-phone-menu-ready')
            capture(out,'14_kart_phone_menu')
            if os.environ.get('LUMO_FOLD_PROBE') == '1':
                base.display(1812,2176,420)
                device_rotation(out, 'kart-menu-fold-landscape', 1)
                for label in ('Einzelrennen','Zeitfahren','Sternen-Cup','Freies Training','Weiter'):
                    native_text(out,label,'kart-fold-menu-'+normalized(label))
                menu_fold = capture(out,'14_kart_fold_menu')
                if menu_fold['width'] != 2176 or menu_fold['height'] != 1812:
                    raise RuntimeError('Actual Kart menu did not use the Fold inner surface')
                base.display(1080,1920,300)
                native_text(out,'Weiter','kart-menu-phone-restored')
                result['fold_menu'] = {'status':'PASS','surface':[2176,1812],
                                       'observed_mode_cards_and_continue':True,
                                       'scope':'Android emulator; not a physical Samsung device'}
            for step in range(4):
                native_text(out,'Weiter',f'kart-setup-{step+1}',tap=True)
            native_text(out,'Rennen starten','kart-start-race',tap=True)
            # Read all five controls on the actual 1920x1080 phone surface.
            # The tiny 640x320 surface is captured separately below: text OCR
            # is not a dependable visibility assertion for its small icons.
            for label in ('GAS','BREMSE','DRIFT','SPEED','ITEM'):
                native_text(out,label,'kart-phone-'+normalized(label))
            # The track flyover can still be running on a slow software GPU.
            # Capture the real chase view only after its actual race HUD appears.
            native_text(out,'RUNDE','kart-phone-race-hud')
            phone=capture(out,'15_kart_phone_race')
            if phone['width'] != 1920 or phone['height'] != 1080:
                raise RuntimeError('Native Kart did not use the 1920x1080 phone surface')
            if os.environ.get('LUMO_FOLD_PROBE') == '1':
                base.display(1812,2176,420)
                # Android 16 ignores sensorLandscape for non-game applications
                # on sw600dp displays. Resizing is not a physical device turn.
                # Turn the emulator explicitly, then keep all strict screenshot
                # size and actual control-visibility assertions below.
                device_rotation(out, 'kart-fold-landscape', 1)
                for label in ('GAS','BREMSE','DRIFT','SPEED','ITEM'):
                    native_text(out,label,'kart-fold-'+normalized(label))
                fold = capture(out,'17_kart_fold_open')
                if fold['width'] != 2176 or fold['height'] != 1812:
                    raise RuntimeError('Inner-display surface did not rotate to 2176x1812')
                base.display(904,2316,420)
                for label in ('GAS','BREMSE','DRIFT','SPEED','ITEM'):
                    native_text(out,label,'kart-cover-'+normalized(label))
                capture(out,'18_kart_fold_cover')
                base.display(1080,1920,300)
                native_text(out,'GAS','kart-phone-again')
                result['fold_resize'] = {'status':'PASS', 'inner_surface':[2176,1812],
                                         'five_action_labels_visible':True,
                                         'cover_resize_and_return':True,
                                         'explicit_device_rotation':True,
                                         'scope':'Android emulator surfaces; no physical hinge/FPS claim'}
            base.display(320,640,160)
            native_text(out,'Pause','kart-compact-hud')
            compact=capture(out,'19_kart_compact_race')
            if compact['width'] != 640 or compact['height'] != 320:
                raise RuntimeError('Compact native Kart did not rotate to 640x320')
            base.display(1080,1920,300)
            native_text(out,'GAS','kart-phone-restored')
            base.adb('shell','input','keyevent','KEYCODE_BACK')
            native_text(out,'Spiele','kart-compact-return',tap=True)
            for _ in range(30):
                if not base.adb('shell','pidof',PACKAGE+':lumo_game',check=False):
                    break
                time.sleep(1)
            else:
                raise RuntimeError('Kart private process remained after return')
            returned = flutter_return_capture(out,'16_kart_returned_to_app')
            result['kart']={'status':'PASS','actual_setup_steps':5,
                            'phone_surface':[1920,1080], 'compact_surface':[640,320],
                            'five_action_labels_on_phone':True,
                            'compact_hud_and_capture':True,'pause_return':True,
                            'flutter_return_frame_confirmed':True,
                            'flutter_return_capture':returned}
        if wallet(out,'after-unfinished-games') != first_wallet:
            raise RuntimeError('An unfinished creative game incorrectly awarded a reward')

        base.adb('shell','am','force-stop',PACKAGE)
        device_rotation(out, 'final-phone-upright', 0)
        base.display(1080,2400,480)
        base.launch(out,'final-restart')
        if prefs(out,'final').get('flutter.lumo_active_profile') != before_profile:
            raise RuntimeError('Profile missing after native games and full app restart')
        if wallet(out,'final-wallet') != first_wallet:
            raise RuntimeError('Native rewards changed after a full app restart')
        capture(out,'13_final_phone_restart')
        crashes = base.adb('logcat','-d','-b','crash',check=False)
        (out/'crash-buffer.txt').write_text(crashes)
        if PACKAGE in crashes:
            raise RuntimeError('App or its native game process appears in crash buffer')
        result['status'] = 'PASS'
        print('[CreativeAndroid] PASS: in-place update, profile, selected native game, save/reward guards; scope='+args.game_scope,flush=True)
        return 0
    except Exception as error:
        result.update(status='FAIL',error=str(error),traceback=traceback.format_exc())
        try:
            capture(out,'failure')
        except Exception:
            pass
        print('[CreativeAndroid] FAIL:',error,flush=True)
        return 1
    finally:
        (out/'result.json').write_text(json.dumps(result,indent=2,ensure_ascii=False)+'\n')
        (out/'logcat.txt').write_text(base.adb('logcat','-d',check=False))


if __name__ == '__main__':
    raise SystemExit(main())
