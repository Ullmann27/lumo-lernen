#!/usr/bin/env python3
"""Private same-project GitLab package transport, with byte verification.

The GitLab job artifact holds ARM64 and evidence. The x86_64 package travels
separately because combining both APKs exceeds the GitLab.com archive limit.
Nothing in this module creates a public release or an acceptance result.
"""
from __future__ import annotations

import hashlib
import http.client
import json
import os
from pathlib import Path
import re
import shutil
import tempfile
from urllib.parse import quote, urljoin, urlsplit
import zipfile

from source_identity import source_commit

PROJECT = '88341389'
API = 'https://gitlab.com/api/v4'


def version_identity(contract: dict) -> tuple[str, int]:
    value = contract.get('version')
    match = re.fullmatch(r'([0-9]+\.[0-9]+\.[0-9]+)\+([1-9][0-9]*)', value) if isinstance(value, str) else None
    if match is None:
        raise RuntimeError('Invalid committed candidate version')
    return match[1], int(match[2])


def candidate_apk_identity(contract: dict) -> tuple[str, str, int]:
    name, code = version_identity(contract)
    return f'Lumo-Lernen-Test-{name}-{code}.apk', name, code

def committed_version(root: Path) -> tuple[str, int]:
    contract = json.loads((root / '.gitlab/ci/source-contract.json').read_text())
    return version_identity(contract)


def digest(path: Path) -> str:
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, 'sha256').hexdigest()


def require_identity() -> None:
    if os.environ.get('CI_PROJECT_ID') != PROJECT:
        raise RuntimeError('Package transport is restricted to the reviewed host project')
    if not os.environ.get('CI_JOB_TOKEN'):
        raise RuntimeError('The current GitLab job token is unavailable')


def transfer(method: str, url: str, *, output: Path | None = None,
             source: Path | None = None) -> int:
    """Follow GET redirects without forwarding the job token to another host."""
    require_identity()
    initial = urlsplit(url)
    if (initial.scheme != 'https' or initial.hostname != 'gitlab.com'
            or initial.port not in (None, 443) or initial.username or initial.password
            or not initial.path.startswith(f'/api/v4/projects/{PROJECT}/packages/generic/')):
        raise RuntimeError('Unreviewed package API destination')
    current = url
    for redirects in range(6):
        parsed = urlsplit(current)
        if parsed.scheme != 'https' or parsed.username or parsed.password:
            raise RuntimeError('Unsafe package redirect')
        headers = {}
        if parsed.netloc == initial.netloc:
            headers['JOB-TOKEN'] = os.environ['CI_JOB_TOKEN']
        if source is not None:
            headers['Content-Length'] = str(source.stat().st_size)
            headers['Content-Type'] = 'application/octet-stream'
        target = parsed.path + (('?' + parsed.query) if parsed.query else '')
        connection = http.client.HTTPSConnection(parsed.hostname, parsed.port, timeout=300)
        body = source.open('rb') if source is not None else None
        try:
            connection.request(method, target, body=body, headers=headers)
            response = connection.getresponse()
            status = response.status
            if status in (301, 302, 303, 307, 308):
                location = response.getheader('Location')
                if method not in ('GET', 'HEAD') or not location or redirects == 5:
                    raise RuntimeError('Unexpected package upload or redirect response')
                current = urljoin(current, location)
                continue
            if status == 200 and output is not None:
                output.parent.mkdir(parents=True, exist_ok=True)
                with output.open('wb') as stream:
                    shutil.copyfileobj(response, stream, 1024 * 1024)
            else:
                response.read(4096)
            return status
        finally:
            if body is not None:
                body.close()
            connection.close()
    raise RuntimeError('Package redirect limit exceeded')


def package_url(name: str, version: str, filename: str) -> str:
    for value in (name, version, filename):
        if not re.fullmatch(r'[A-Za-z0-9_.+-]+', value):
            raise RuntimeError('Invalid reviewed package path segment')
    return f'{API}/projects/{PROJECT}/packages/generic/{quote(name)}/{quote(version)}/{quote(filename)}'


def put_verified(source: Path, url: str) -> dict:
    expected = {'bytes': source.stat().st_size, 'sha256': digest(source)}
    status = transfer('HEAD', url)
    if status == 404:
        if transfer('PUT', url, source=source) != 201:
            raise RuntimeError(f'Private package upload failed for {source.name}')
    elif status != 200:
        raise RuntimeError(f'Private package availability check failed ({status})')
    # Existing objects are never overwritten. A retry must find identical bytes.
    with tempfile.TemporaryDirectory(prefix='lumo-package-check-') as directory:
        check = Path(directory) / source.name
        if transfer('GET', url, output=check) != 200:
            raise RuntimeError('Private package read-back failed')
        if check.stat().st_size != expected['bytes'] or digest(check) != expected['sha256']:
            raise RuntimeError('Existing or uploaded package bytes differ; refusing overwrite')
    return {**expected, 'filename': source.name, 'url': url}


def upload_emulator(root: Path) -> None:
    pipeline = os.environ['CI_PIPELINE_ID']
    commit = source_commit()
    if not pipeline.isdigit() or not re.fullmatch(r'[0-9a-f]{40}', commit):
        raise RuntimeError('Invalid GitLab candidate identity')
    version_name, version_code = committed_version(root)
    directory = root / 'dist/x86_64'
    names = ('Lumo-Lernen-Neu.apk', 'SHA256SUMS.txt', 'BUILD-PROVENANCE.json',
             'APK-VERIFICATION.json', 'SPLIT-APK-IDENTITY.json')
    if not all((directory / name).is_file() for name in names):
        raise RuntimeError('The verified emulator package is incomplete')
    provenance = json.loads((directory / 'BUILD-PROVENANCE.json').read_text())
    if (provenance.get('flutter_source_commit') != commit
            or provenance.get('abis') != ['x86_64']
            or provenance.get('tracked_source_clean') is not True
            or provenance.get('versionName') != version_name
            or type(provenance.get('versionCode')) is not int
            or provenance.get('versionCode') != version_code):
        raise RuntimeError('Emulator provenance does not bind this exact source')
    version = f'{version_name}-{version_code}-p{pipeline}-{commit}'
    rows = []
    for name in names:
        source = directory / name
        url = package_url('lumo-emulator-candidate', version, name)
        rows.append(put_verified(source, url))
    manifest = {'schema_version': 1, 'provider': 'gitlab', 'project_id': PROJECT,
                'pipeline_id': pipeline, 'job_id': os.environ['CI_JOB_ID'],
                'commit': commit, 'acceptance': 'candidate; Android tour still required',
                'package_version': version, 'files': rows}
    (root / 'build-proof/EMULATOR-TRANSPORT.json').write_text(json.dumps(manifest, indent=2) + '\n')


def download_emulator(root: Path) -> None:
    manifest_path = root / 'ci-evidence/apk/build-proof/EMULATOR-TRANSPORT.json'
    manifest = json.loads(manifest_path.read_text())
    if (manifest.get('schema_version') != 1 or manifest.get('provider') != 'gitlab'
            or manifest.get('project_id') != PROJECT
            or manifest.get('pipeline_id') != os.environ['CI_PIPELINE_ID']
            or manifest.get('commit') != source_commit()):
        raise RuntimeError('Emulator transport belongs to another pipeline or source')
    names = {'Lumo-Lernen-Neu.apk', 'SHA256SUMS.txt', 'BUILD-PROVENANCE.json',
             'APK-VERIFICATION.json', 'SPLIT-APK-IDENTITY.json'}
    rows = manifest.get('files', [])
    if len(rows) != len(names) or {row['filename'] for row in rows} != names:
        raise RuntimeError('Invalid emulator package file inventory')
    version_name, version_code = committed_version(root)
    version = f'{version_name}-{version_code}-p{os.environ["CI_PIPELINE_ID"]}-{source_commit()}'
    if manifest.get('package_version') != version:
        raise RuntimeError('Wrong immutable candidate package version')
    for row in rows:
        url = package_url('lumo-emulator-candidate', version, row['filename'])
        if row['url'] != url:
            raise RuntimeError('Unreviewed emulator transport URL')
        target = root / 'candidate/x86_64' / row['filename']
        if transfer('GET', url, output=target) != 200:
            raise RuntimeError('Could not retrieve the same-pipeline emulator package')
        if target.stat().st_size != row['bytes'] or digest(target) != row['sha256']:
            raise RuntimeError('Downloaded emulator package differs from build evidence')


def extract_baseline(archive: Path, destination: Path) -> None:
    with zipfile.ZipFile(archive) as bundle:
        names = bundle.namelist()
        if len(names) != len(set(names)):
            raise RuntimeError('Duplicate baseline archive paths')
        total = 0
        for info in bundle.infolist():
            relative = Path(info.filename)
            if (relative.is_absolute() or '..' in relative.parts or '\\' in info.filename
                    or ((info.external_attr >> 16) & 0o170000) == 0o120000):
                raise RuntimeError('Unsafe baseline archive path')
            total += info.file_size
            if total > 2 * 1024**3:
                raise RuntimeError('Baseline archive exceeds its bounded extraction size')
        bundle.extractall(destination)
    required = ('Lumo-Lernen-Neu.apk', 'BUILD-PROVENANCE.json',
                'APK-VERIFICATION.json', 'SHA256SUMS.txt')
    if not all((destination / name).is_file() for name in required):
        raise RuntimeError('The exact 2082 baseline archive lacks required package evidence')


def download_baseline(root: Path, contract: dict) -> None:
    baseline = contract['baseline']
    archive = root / '.ci-tools' / baseline['filename']
    url = package_url(baseline['package_name'], baseline['package_version'], baseline['filename'])
    if transfer('GET', url, output=archive) != 200:
        raise RuntimeError('Exact 2082 baseline has not been transferred to the private GitLab package path')
    if archive.stat().st_size != baseline['bytes'] or digest(archive) != baseline['sha256']:
        raise RuntimeError('2082 baseline archive differs from the original GitHub artifact')
    extract_baseline(archive, root / 'baseline/x86_64')
    archive.unlink()
    provenance = json.loads((root / 'baseline/x86_64/BUILD-PROVENANCE.json').read_text())
    apk = root / 'baseline/x86_64/Lumo-Lernen-Neu.apk'
    if (provenance.get('flutter_source_commit') != baseline['host_commit']
            or provenance.get('godot', {}).get('revision') != baseline['native_commit']
            or provenance.get('versionCode') != 2082 or provenance.get('abis') != ['x86_64']
            or provenance.get('sha256') != digest(apk)
            or provenance.get('signingCertificateSha256') != contract['signer_sha256']):
        raise RuntimeError('The actual older APK does not match the mandatory update baseline')
