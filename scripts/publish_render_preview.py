#!/usr/bin/env python3
"""Publish only the actual, source-bound portable preview and its evidence."""
from __future__ import annotations
import argparse
import hashlib
import html
import json
from pathlib import Path
import re
import shutil
import tempfile


def digest(path: Path) -> str:
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, 'sha256').hexdigest()


def publish(root: Path, expected: str) -> dict:
    if not re.fullmatch(r'[0-9a-f]{40}', expected):
        raise ValueError('A full source commit is required')
    source = root / 'dist'
    apk = source / 'Lumo-Lernen-Neu.apk'
    proof = json.loads((source / 'BUILD-PROVENANCE.json').read_text())
    evidence = json.loads((source / 'candidates/PORTABLE-BUILD-EVIDENCE.json').read_text())
    if apk.is_symlink() or not apk.is_file() or apk.stat().st_size == 0:
        raise ValueError('Missing regular APK')
    sha = digest(apk)
    if proof.get('sha256') != sha or proof.get('bytes') != apk.stat().st_size:
        raise ValueError('APK/provenance mismatch')
    if proof.get('flutter_source_commit') != expected or proof.get('tracked_source_clean') is not True:
        raise ValueError('Source identity mismatch')
    if proof.get('package') != 'dev.ullmann.lumo.lumo_lernen.coachpreview' or proof.get('abis') != ['arm64-v8a']:
        raise ValueError('Wrong package or ABI')
    if not re.fullmatch(r'[0-9a-fA-F]{64}', proof.get('signingCertificateSha256', '')):
        raise ValueError('Missing verified signer identity')
    if evidence.get('flutter_source_commit') != expected or not evidence.get('candidate_identity'):
        raise ValueError('Portable acceptance evidence does not bind this candidate')
    for name in ('host_suite', 'native_source_suite'):
        if evidence.get('tests', {}).get(name, {}).get('status') != 'passed':
            raise ValueError('Missing completed source suite: '+name)
    if not any(a.get('sha256') == sha and a.get('bytes') == apk.stat().st_size for a in evidence.get('apks', [])):
        raise ValueError('Portable evidence does not identify these APK bytes')
    version_name, version_code = proof.get('versionName'), proof.get('versionCode')
    if (not isinstance(version_name, str) or
            not re.fullmatch(r'[0-9][0-9A-Za-z._+-]{0,63}', version_name) or
            type(version_code) is not int or not 1 <= version_code <= 2100000000):
        raise ValueError('Invalid APK version identity')
    # Keep the existing builder output, but expose a name bound to these exact bytes.
    # A later candidate must never replace a different APK at the same download URL.
    filename = f'Lumo-Lernen-{version_name}-{version_code}-{expected[:12]}-{sha}-arm64-preview.apk'
    # The original portable verifier has already run apksigner, manifest and payload checks.
    # Never promote its preview result into device acceptance or a Play release.
    status = {'project': 'LUMO', 'kind': 'arm64-preview', 'source_commit': expected,
              'apk': filename, 'sha256': sha, 'bytes': apk.stat().st_size,
              'version_name': version_name, 'version_code': version_code,
              'device_acceptance': 'not_verified', 'play_release': False,
              'signing_certificate_sha256': proof['signingCertificateSha256']}
    target = root / 'render-apk-public'
    if target.exists():
        raise ValueError('Publish directory already exists; retain earlier output and use a clean checkout')
    with tempfile.TemporaryDirectory(prefix='.render-publish-', dir=root) as temp:
        staging = Path(temp) / 'public'
        staging.mkdir(mode=0o755)
        for src, name in ((apk, status['apk']), (source / 'BUILD-PROVENANCE.json', 'BUILD-PROVENANCE.json'),
                          (source / 'candidates/PORTABLE-BUILD-EVIDENCE.json', 'PORTABLE-BUILD-EVIDENCE.json')):
            shutil.copyfile(src, staging / name)
        (staging / 'status.json').write_text(json.dumps(status, indent=2)+'\n')
        (staging / 'SHA256SUMS.txt').write_text(f'{sha}  {status["apk"]}\n')
        version = html.escape(version_name)
        (staging / 'index.html').write_text('<!doctype html><html lang="de"><meta charset="utf-8">'
            '<meta name="viewport" content="width=device-width,initial-scale=1"><title>LUMO Test-APK</title>'
            '<main><h1>LUMO '+version+'</h1><p>ARM64-Testversion. Geräteprüfung noch offen.</p>'
            f'<p><a href="{filename}">APK herunterladen</a></p>'
            '<p><a href="BUILD-PROVENANCE.json">Herkunft und Signatur</a> · '
            '<a href="PORTABLE-BUILD-EVIDENCE.json">Tatsächlicher Prüfumfang</a> · '
            '<a href="SHA256SUMS.txt">Prüfsumme</a></p></main></html>')
        for file in staging.iterdir():
            file.chmod(0o644)
        staging.rename(target)
    return status


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--expected-commit', required=True)
    args = parser.parse_args()
    print(json.dumps(publish(Path.cwd(), args.expected_commit), indent=2))
