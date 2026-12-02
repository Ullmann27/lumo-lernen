#!/usr/bin/env python3
"""Validate candidate LUMO scene media; never promote files automatically."""
import argparse
import hashlib
import json
import re
from datetime import date
from pathlib import Path, PurePosixPath
from urllib.parse import urlparse

from PIL import Image, UnidentifiedImageError

MAX_BYTES = 160 * 1024
SIZE = (768, 576)


def safe_asset(root, relative):
    p = PurePosixPath(relative)
    if p.is_absolute() or '..' in p.parts or '\\' in relative or p.suffix != '.webp':
        raise ValueError(f'Unsafe asset path: {relative}')
    if not (relative.startswith('assets/lumo_design/task_objects/story3d_') or
            relative.startswith('assets/lumo_design/quest_scenes/')):
        raise ValueError(f'Unexpected asset directory: {relative}')
    resolved = (root / relative).resolve()
    if not resolved.is_relative_to(root.resolve()):
        raise ValueError(f'Asset escapes root: {relative}')
    return resolved


def indexed(records):
    result = {}
    for record in records:
        key = record['id']
        if not isinstance(key, str) or not key or key in result:
            raise ValueError(f'Invalid or duplicate media ID: {key!r}')
        result[key] = record
    return result


def evidence_issues(evidence, digest):
    if evidence is None:
        return ['provenance_missing']
    issues = []
    if evidence.get('sha256') != digest:
        issues.append('sha256_mismatch')
    for field in ('tool', 'tool_version', 'prompt', 'rights_basis', 'reviewer'):
        if not isinstance(evidence.get(field), str) or not evidence[field].strip():
            issues.append(f'{field}_missing')
    url = urlparse(str(evidence.get('rights_source_url', '')))
    if url.scheme != 'https' or not url.netloc:
        issues.append('rights_source_url_invalid')
    try:
        day = date.fromisoformat(evidence.get('created_on', ''))
        if day > date.today():
            issues.append('created_on_in_future')
    except (TypeError, ValueError):
        issues.append('created_on_invalid')
    for field in ('count_safe', 'style_match', 'rights_reviewed'):
        if evidence.get(field) is not True:
            issues.append(f'{field}_not_confirmed')
    return issues


def inspect(root, item, evidence, reference_blobs=None):
    asset = safe_asset(root, item['asset'])
    result = {'id': item['id'], 'asset': item['asset']}
    if not asset.is_file():
        return dict(result, status='missing', issues=['asset_missing'])
    try:
        byte_count = asset.stat().st_size
        if byte_count > MAX_BYTES:
            return dict(result, status='invalid', bytes=byte_count, issues=['byte_budget_exceeded'])
        data = asset.read_bytes()
        digest = hashlib.sha256(data).hexdigest()
        result.update(bytes=len(data), sha256=digest)
        issues = []
        with Image.open(asset) as im:
            result['size'] = list(im.size)
            if im.format != 'WEBP':
                issues.append('not_webp')
            if im.size != SIZE:
                issues.append('unexpected_dimensions')
            if getattr(im, 'n_frames', 1) != 1:
                issues.append('animated_image_not_allowed')
            if not issues:
                im.verify()
        if not issues:
            with Image.open(asset) as im:
                im.load()
        if issues:
            return dict(result, status='invalid', issues=issues)
    except (OSError, ValueError, UnidentifiedImageError, Image.DecompressionBombError):
        return dict(result, status='invalid', issues=['image_decode_failed'])
    issues = evidence_issues(evidence, digest)
    if item.get('requires_identity_review') or reference_blobs:
        if not reference_blobs or (evidence or {}).get('input_reference_blobs') != reference_blobs:
            issues.append('original_reference_inputs_unconfirmed')
        if (evidence or {}).get('original_identity_reviewed') is not True:
            issues.append('original_identity_not_reviewed')
    return dict(result, status='review_pending' if issues else 'evidence_complete', issues=issues)


def audit(root, manifest, provenance):
    planned = indexed(manifest['items'])
    evidence = indexed(provenance['items'])
    unknown = sorted(set(evidence) - set(planned))
    paths = [item['asset'] for item in planned.values()]
    if len(set(paths)) != len(paths):
        raise ValueError('Duplicate asset path')
    policy = manifest.get('identity_policy', {})
    reference_blobs = {}
    if policy.get('required'):
        for ref in policy['reference_files']:
            path, blob = ref['path'], ref['git_blob_sha']
            if path in reference_blobs or not re.fullmatch(r'[0-9a-f]{40}', blob):
                raise ValueError('Invalid or duplicate original character reference')
            reference_blobs[path] = blob
        if not reference_blobs or any(
                set(item.get('reference_files', ())) != reference_blobs.keys()
                for item in planned.values()):
            raise ValueError('Media prompts must use the pinned original character references')
    rows = [inspect(root, item, evidence.get(key), reference_blobs) for key, item in planned.items()]
    counts = {status: sum(row['status'] == status for row in rows) for status in
              ('missing', 'invalid', 'review_pending', 'evidence_complete')}
    return {'counts': counts, 'unknown_provenance_ids': unknown, 'items': rows,
            'ready_for_manual_acceptance': bool(rows) and not unknown and counts['evidence_complete'] == len(rows)}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--root', type=Path, default=Path.cwd())
    parser.add_argument('--manifest', type=Path, required=True)
    parser.add_argument('--provenance', type=Path, required=True)
    parser.add_argument('--require-ready', action='store_true')
    parser.add_argument('--output', type=Path)
    args = parser.parse_args()
    try:
        manifest = json.loads(args.manifest.read_text(encoding='utf-8'))
        provenance = json.loads(args.provenance.read_text(encoding='utf-8'))
        report = audit(args.root, manifest, provenance)
        rendered = json.dumps(report, ensure_ascii=False, indent=2) + '\n'
        if args.output:
            args.output.write_text(rendered, encoding='utf-8')
        print(rendered, end='')
    except (OSError, ValueError, TypeError, KeyError) as exc:
        parser.exit(2, f'Media audit error: {exc}\n')
    if report['counts']['invalid'] or report['unknown_provenance_ids']:
        return 1
    return int(args.require_ready and not report['ready_for_manual_acceptance'])


if __name__ == '__main__':
    raise SystemExit(main())
