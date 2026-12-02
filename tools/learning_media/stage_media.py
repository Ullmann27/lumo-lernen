#!/usr/bin/env python3
"""Convert local Higgsfield exports into review-only LUMO WebP candidates."""
import argparse
import hashlib
import io
import json
from pathlib import Path

from PIL import Image, ImageOps

from check_media import MAX_BYTES, SIZE, indexed, safe_asset

FORMATS = {'PNG', 'JPEG', 'WEBP'}
MAX_INPUT = 32 * 1024 * 1024
MAX_PIXELS = 24_000_000


def convert(source):
    if source.stat().st_size > MAX_INPUT:
        raise ValueError('input_byte_limit')
    original = source.read_bytes()
    with Image.open(io.BytesIO(original)) as im:
        if im.format not in FORMATS or getattr(im, 'n_frames', 1) != 1:
            raise ValueError('unsupported_input_format')
        if im.width * im.height > MAX_PIXELS:
            raise ValueError('input_pixel_limit')
        im = ImageOps.exif_transpose(im)
        w, h = im.size
        if w < SIZE[0] or h < SIZE[1]:
            raise ValueError('input_too_small')
        if abs(w * SIZE[1] - h * SIZE[0]) > 2 * max(w, h):
            raise ValueError('input_not_4_to_3')
        if 'A' in im.getbands() or 'transparency' in im.info:
            raise ValueError('transparent_input_requires_review')
        rgb = im.convert('RGB').resize(SIZE, Image.Resampling.LANCZOS)
        for quality in (90, 85, 80, 75, 70, 65):
            buf = io.BytesIO()
            rgb.save(buf, format='WEBP', quality=quality, method=6)
            if buf.tell() <= MAX_BYTES:
                return buf.getvalue(), {'input_sha256': hashlib.sha256(original).hexdigest(),
                                        'input_size': [w, h], 'quality': quality}
    raise ValueError('cannot_fit_budget_without_quality_loss')


def stage(manifest, sources, output):
    items = indexed(manifest['items'])
    unknown = set(sources) - set(items)
    if unknown or not sources:
        raise ValueError(f'empty or unknown input IDs: {sorted(unknown)}')
    if output.exists():
        raise ValueError('staging directory must not exist')
    # Validate and encode the entire batch before creating any output files.
    candidates = []
    for key, name in sources.items():
        item = items[key]
        dest = safe_asset(output, item['asset'])
        data, info = convert(Path(name))
        candidates.append((dest, data, dict(info, id=key, asset=item['asset'],
                           sha256=hashlib.sha256(data).hexdigest(), bytes=len(data),
                           status='review_pending')))
    if len({dest for dest, _, _ in candidates}) != len(candidates):
        raise ValueError('duplicate destination')
    output.mkdir(parents=True, exist_ok=False)
    for dest, data, _ in candidates:
        dest.parent.mkdir(parents=True, exist_ok=True)
        with dest.open('xb') as file:
            file.write(data)
    report = {'schema_version': 1, 'items': [row for _, _, row in candidates],
              'ready_for_production': False}
    (output / 'staging_report.json').write_text(json.dumps(report, indent=2) + '\n', encoding='utf-8')
    return report


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--manifest', type=Path, required=True)
    p.add_argument('--sources', type=Path, required=True, help='JSON object mapping media IDs to local export paths')
    p.add_argument('--output', type=Path, required=True, help='new isolated directory, never the existing repository')
    args = p.parse_args()
    try:
        manifest = json.loads(args.manifest.read_text(encoding='utf-8'))
        sources = json.loads(args.sources.read_text(encoding='utf-8'))
        if not isinstance(sources, dict) or not all(isinstance(v, str) for v in sources.values()):
            raise ValueError('sources must map media IDs to file paths')
        report = stage(manifest, sources, args.output)
    except (OSError, ValueError, TypeError, KeyError) as exc:
        p.exit(2, f'Staging failed: {exc}\n')
    print(json.dumps(report, indent=2))
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
