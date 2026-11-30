#!/usr/bin/env python3
"""Verify, or explicitly transport, one already-built LUMO test APK.

No build, authentication flow, family update, clobber, or automatic retry exists
in this program. The default command performs local checks only.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import threading
from datetime import datetime, timezone
from typing import BinaryIO
import urllib.parse
import uuid
import zipfile


BASE = Path('/workspace/library-files/lumo-production-a5882150')
HOST = BASE / 'host'
TOOLCHAIN = BASE / 'toolchain'
WORK = Path(__file__).resolve().parent
REPOSITORY = 'Ullmann27/lumo-lernen'
HOST_COMMIT = 'a834dc6d143f4890c7716a3dfc3185649a8e9687'
HOST_TREE = '5b9869f70eb80cd98208ea010d9fbdea1d6e09ec'
TAG = 'lumo-test-0.15.23-2109-local-a834dc6'
TITLE = 'LUMO 0.15.23 (2109) — Testkandidat — NOT_RELEASE'
APK_NAME = 'Lumo-Lernen-Neu.apk'
APK_BYTES = 738343334
APK_SHA256 = '3746b88d30ba0607ca48017aff4b63d761fa7660932f23e1550d5f91940669b2'
SIGNER = 'a6b1ef61bf59db4e0794c742aeb3b5506d130f4d21175c9975140e6acdb80702'
PACKAGE = 'dev.ullmann.lumo.lumo_lernen.coachpreview'
VERSION = '0.15.23'
VERSION_CODE = 2109
ABI = ['arm64-v8a']
CHUNK = 1024 * 1024
GODOT = {
    'repository': 'https://github.com/Ullmann27/lumo-godot.git',
    'revision': 'bd7f66bcf20ebe05fcdadf5e751acaf7a90785cf',
    'tree': '878d95dc966481adec9500482b057a6ba2e3e234',
    'engine': '4.6.3',
    'engine_version_full': '4.6.3.stable.official.7d41c59c4',
    'engine_binary_sha256': 'f64d4ed19fc9df9440321653fcc80df8c6e365ba7b6de0a29e2cfa9fa71bfeb3',
    'pck_sha256': 'a155e1b96061db709e8ec14d89d1129b23244b7084675eb3e881e311ffed52d4',
    'bytes': 479104212,
    'acceptance_status': 'test-candidate-full-acceptance-blocked',
    'release_accepted': False,
}
REPORTS = {
    'APK-VERIFICATION.json': (4147, '2e5990f207142d51b8551b6287b9895661e41c065dc2ec09415768317a0d624f'),
    'BUILD-PROVENANCE.json': (9957, '88d4081094c65c795646d9fa5327d3b5cf234dba05fcea5c71b91f87a23fd293'),
    'SHA256SUMS.txt': (86, 'e6a2b9e5acb7f9fc95118996bded576bc7914f2275dbfa430c764975cd7bd4d8'),
    'LAUNCHER-RESOURCES.json': (5334, '81f394b1d7a1a7b8d4ec844c044ec15672e282fce4a9b143e90fd4ea57aeb160'),
}
VERIFIER_BLOB = '2267e553326a4034677a3a94c17fda71d7e543e0'
OPEN_GATES = {
    'full_product_release': 'NOT_RELEASE; not accepted',
    'request_manifests': 'STALE_REQUEST: source retains requests 88/32 at 2108; intelligence native pin fcf371340b027d232197c82fdc7765d93cc39575 differs from this APK',
    'android_runtime': 'Installation, startup, tour and physical-device behavior not accepted for these exact bytes',
    'upgrade_and_data': 'Upgrade of the existing installation to 2109, profile/save/reward persistence, backup and restore not accepted for these exact bytes; installed starting version is not established',
    'dual_provider_acceptance': 'Complete source-bound GitHub AND GitLab acceptance not established',
    'native_product_acceptance': 'Complete bd7f66 geometry/visual/product acceptance not granted',
    'device_performance_and_audio': 'Physical-device 60 FPS and listening/touch acceptance not established',
}


class TransportError(RuntimeError):
    """A fail-closed transport or local identity check failed."""


def require(condition: bool, message: str) -> None:
    if not condition:
        raise TransportError(message)


def utc_now() -> str:
    return datetime.now(timezone.utc).isoformat(timespec='seconds')


def stream_identity(stream: BinaryIO, expected_bytes: int, expected_sha: str) -> dict:
    digest = hashlib.sha256()
    count = 0
    while True:
        block = stream.read(CHUNK)
        if not block:
            break
        count += len(block)
        require(count <= expected_bytes, 'Byte stream exceeds the fixed original size')
        digest.update(block)
    actual = digest.hexdigest()
    require(count == expected_bytes, f'Byte count mismatch: expected {expected_bytes}, observed {count}')
    require(actual == expected_sha, 'SHA-256 mismatch against the immutable original')
    return {'bytes': count, 'sha256': actual}


def file_identity(path: Path, size: int, digest: str) -> dict:
    require(path.is_file() and not path.is_symlink(), f'Missing or symlinked original: {path.name}')
    require(path.stat().st_size == size, f'Original size mismatch: {path.name}')
    with path.open('rb') as stream:
        return stream_identity(stream, size, digest)


def fingerprint(path: Path) -> list[int]:
    stat = path.stat()
    return [stat.st_dev, stat.st_ino, stat.st_size, stat.st_mtime_ns, stat.st_ctime_ns]


def command(args: list[str], *, env: dict | None = None, timeout: int = 120) -> bytes:
    result = subprocess.run(args, cwd=WORK, env=env, capture_output=True, timeout=timeout, check=False)
    require(result.returncode == 0, f'{Path(args[0]).name} failed with exit {result.returncode}; no retry performed')
    require(len(result.stdout) <= 4 * CHUNK, 'Unexpectedly large command response')
    return result.stdout


def source_identity(host: Path = HOST) -> dict:
    env = dict(os.environ, GIT_OPTIONAL_LOCKS='0')
    prefix = ['git', '--no-optional-locks', '-C', str(host)]
    commit = command(prefix + ['rev-parse', 'HEAD'], env=env).decode().strip()
    tree = command(prefix + ['rev-parse', 'HEAD^{tree}'], env=env).decode().strip()
    require(commit == HOST_COMMIT and tree == HOST_TREE, 'Host checkout is not the fixed original source')
    dirty = command(prefix + ['status', '--porcelain=v1', '--untracked-files=no'], env=env)
    require(not dirty.strip(), 'Original tracked host sources have changed')
    pin = json.loads((host / 'config/godot-source.json').read_text())
    require(pin == {key: GODOT[key] for key in ('repository', 'revision', 'engine')}, 'Host native source pin changed')
    version = re.findall(r'^version:\s*(\S+)\s*$', (host / 'pubspec.yaml').read_text(), re.MULTILINE)
    require(version == [f'{VERSION}+{VERSION_CODE}'], 'Host version does not match the original APK')
    return {'commit': commit, 'tree': tree, 'tracked_source_clean': True}


def validate_report_values(verification: dict, provenance: dict, launcher: dict) -> None:
    expected = {
        'package': PACKAGE, 'versionName': VERSION, 'versionCode': VERSION_CODE,
        'minSdk': 24, 'targetSdk': 36, 'abis': ABI, 'bytes': APK_BYTES,
        'sha256': APK_SHA256, 'signingCertificateSha256': SIGNER, 'godot': GODOT,
        'elf16KiBAligned': True, 'resourcesArscAligned': True,
    }
    for key, value in expected.items():
        require(verification.get(key) == value, f'Original verification field mismatch: {key}')
    require(all(provenance.get(key) == value for key, value in verification.items()), 'Provenance disagrees with original verification')
    require(provenance.get('flutter_source_commit') == HOST_COMMIT, 'False Flutter source provenance')
    require(provenance.get('tracked_source_clean') is True, 'Build provenance is not source-clean')
    require(provenance.get('launcher') == launcher, 'Launcher evidence is not bound to build provenance')


def original_reports(host: Path = HOST) -> dict:
    identities = {name: file_identity(host / 'dist' / name, size, sha)
                  for name, (size, sha) in REPORTS.items()}
    values = {name: json.loads((host / 'dist' / name).read_text())
              for name in REPORTS if name.endswith('.json')}
    validate_report_values(values['APK-VERIFICATION.json'], values['BUILD-PROVENANCE.json'], values['LAUNCHER-RESOURCES.json'])
    require((host / 'dist/SHA256SUMS.txt').read_text() == f'{APK_SHA256}  {APK_NAME}\n', 'Original checksum sidecar changed')
    return identities


def package_contents(apk: Path) -> dict:
    with zipfile.ZipFile(apk) as archive:
        names = archive.namelist()
        require(len(names) == len(set(names)), 'Duplicate ZIP entries are not accepted')
        abis = sorted({name.split('/')[1] for name in names if name.startswith('lib/') and name.endswith('.so')})
        require(abis == ABI, 'APK contains a different or mixed native ABI set')
        info = archive.getinfo('assets/lumo_game_source.json')
        require(info.file_size < 16384, 'Embedded source manifest is unexpectedly large')
        embedded = json.loads(archive.read(info))
        require(embedded == GODOT, 'Embedded PCK source manifest differs from the fixed original')
        pck = archive.getinfo('assets/lumo_game.pck')
        require(pck.file_size == GODOT['bytes'], 'Embedded PCK size differs')
        with archive.open(pck) as stream:
            result = stream_identity(stream, GODOT['bytes'], GODOT['pck_sha256'])
    return {'abis': abis, 'godot': embedded, 'pck': result}


def parse_badging(output: str) -> dict:
    package = re.findall(r"^package: name='([^']+)' versionCode='([0-9]+)' versionName='([^']*)'", output, re.MULTILINE)
    minimum = re.findall(r"^sdkVersion:'([0-9]+)'$", output, re.MULTILINE)
    target = re.findall(r"^targetSdkVersion:'([0-9]+)'$", output, re.MULTILINE)
    native = re.findall(r'^native-code: (.+)$', output, re.MULTILINE)
    require(len(package) == len(minimum) == len(target) == len(native) == 1, 'aapt did not return unambiguous package/version/SDK/ABI metadata')
    name, code, version = package[0]
    result = {'package': name, 'versionCode': int(code), 'versionName': version,
              'minSdk': int(minimum[0]), 'targetSdk': int(target[0]),
              'abis': re.findall(r"'([^']+)'", native[0])}
    require(result == {'package': PACKAGE, 'versionCode': VERSION_CODE, 'versionName': VERSION,
                       'minSdk': 24, 'targetSdk': 36, 'abis': ABI}, 'Actual APK manifest/ABI does not match the original identity')
    return result


def verify_signature_and_manifest(apk: Path, host: Path = HOST, toolchain: Path = TOOLCHAIN) -> dict:
    # Invoke the original source-pinned apksig verifier directly. It checks the
    # real signatures and all signer schemes against the fixed public digest;
    # exporting a signing key/certificate or reading authentication is unneeded.
    verifier = host / 'scripts/LumoApkCertificateVerifier.java'
    data = verifier.read_bytes()
    blob = hashlib.sha1(b'blob ' + str(len(data)).encode() + b'\0' + data).hexdigest()
    require(blob == VERIFIER_BLOB, 'Original APK signature verifier source changed')
    build_tools = toolchain / 'sdk/build-tools/36.0.0'
    java = toolchain / 'jdk17/bin/java'
    jar = build_tools / 'lib/apksigner.jar'
    aapt = build_tools / 'aapt'
    require(all(path.is_file() for path in (java, jar, aapt)), 'Required existing JDK17/BuildTools36 verification tools are missing')
    env = dict(os.environ)
    for name in ('JAVA_TOOL_OPTIONS', '_JAVA_OPTIONS', 'JDK_JAVA_OPTIONS', 'CLASSPATH'):
        env.pop(name, None)
    output = command([str(java), '-Xmx256m', '-cp', str(jar), str(verifier), str(apk), SIGNER], env=env, timeout=300).decode().strip()
    require(output == f'Verified stable APK signing certificate (SHA-256): {SIGNER}', 'Original APK verifier did not confirm the fixed signer')
    badging = command([str(aapt), 'dump', 'badging', str(apk)], timeout=90).decode('utf-8')
    return {'signingCertificateSha256': SIGNER, 'manifest': parse_badging(badging),
            'verifier_source_git_blob': blob, 'java': str(java), 'apksigner_jar': str(jar), 'aapt': str(aapt)}


def asset_expectations(host: Path = HOST) -> dict:
    values = {APK_NAME: (APK_BYTES, APK_SHA256), **REPORTS}
    return {name: {'path': str(host / 'dist' / name), 'bytes': size, 'sha256': sha}
            for name, (size, sha) in values.items()}


def local_preflight() -> dict:
    started = utc_now()
    print('Checking the fixed source and original reports.', flush=True)
    source = source_identity()
    reports = original_reports()
    assets = asset_expectations()
    initial = {name: fingerprint(Path(value['path'])) for name, value in assets.items()}
    apk = HOST / 'dist' / APK_NAME
    print('Streaming original APK and embedded PCK hashes; no artifact copy.', flush=True)
    actual = file_identity(apk, APK_BYTES, APK_SHA256)
    contents = package_contents(apk)
    print('Verifying actual APK signatures and compiled Android metadata.', flush=True)
    signed = verify_signature_and_manifest(apk)
    require(source_identity() == source, 'Source changed during verification')
    require({name: fingerprint(Path(value['path'])) for name, value in assets.items()} == initial, 'An original artifact changed during verification')
    return {'schema': 1, 'kind': 'original-test-artifact-transport-preflight',
            'started_at': started, 'completed_at': utc_now(), 'status': 'LOCAL_PREFLIGHT_PASS',
            'transport_source_sha256': hashlib.sha256(Path(__file__).read_bytes()).hexdigest(),
            'remote_mutation_performed': False, 'release_accepted': False,
            'repository': REPOSITORY, 'tag': TAG, 'host': source, 'apk': actual,
            'contents': contents, 'signature_and_manifest': signed, 'reports': reports,
            'assets': assets, 'file_fingerprints': initial, 'open_gates': OPEN_GATES}


def release_notes() -> str:
    return f'''# NOT_RELEASE — ausdrücklich gekennzeichneter Testdownload

Diese unveränderte, bereits gebaute ARM64-APK wird auf ausdrücklichen Nutzerauftrag als Testkandidat bereitgestellt. Eine vollständige Produktfreigabe folgt daraus nicht. Dieser separate `lumo-test-`-Tag gehört nicht zum `coachpreview-build-`-Familienupdatekanal; es wird kein Latest-Release gesetzt.

## Identität der Originaldatei

- Host: `{HOST_COMMIT}`; Tree `{HOST_TREE}`.
- Native Godot-Quelle: `{GODOT['revision']}`; Tree `{GODOT['tree']}`.
- Paket: `{PACKAGE}`; Version `{VERSION}` / `{VERSION_CODE}`; ausschließlich `arm64-v8a`.
- Originaldatei: `{APK_NAME}`; `{APK_BYTES}` Bytes.
- APK SHA-256: `{APK_SHA256}`.
- PCK SHA-256: `{GODOT['pck_sha256']}`; `{GODOT['bytes']}` Bytes.
- Signaturzertifikat SHA-256: `{SIGNER}`.

Die vier beigefügten Originalberichte stammen unverändert aus diesem Bau. Der Transport prüft die echte APK-Signatur, die kompilierten Paketdaten, die APK- und PCK-Bytes sowie diese Berichte erneut. Vor Veröffentlichung müssen sämtliche hochgeladenen Assets vollständig zurückgelesen und bytegenau bestätigt werden.

## Offene Abnahmen — keine PASS-Behauptung

- **STALE_REQUEST:** Die ursprünglichen Bauaufträge 88/32 stehen im Hoststand weiterhin auf 2108; der Intelligence-Auftrag enthält noch Native `fcf371340b027d232197c82fdc7765d93cc39575`. Sie bestätigen diese 2109-APK nicht. Die Aufträge und `publish:false` bleiben unverändert.
- Reale Android-Installation, Start und vollständige App-Tour dieser Bytes sind nicht abgenommen.
- Upgrade der bestehenden Installation auf 2109, Profile, Spielstände, Belohnungen sowie Sicherung und Wiederherstellung sind nicht abgenommen. Die tatsächlich installierte Ausgangsversion ist hier nicht belegt.
- Vollständige, exakt quellgebundene GitHub- **und** GitLab-Abnahme ist nicht belegt. Frühere Ergebnisse ersetzen diesen Nachweis nicht.
- Die vollständige native Geometrie-, Bild- und Produktfreigabe für `bd7f66` ist nicht erteilt.
- Reale Geräteperformance einschließlich 60 FPS, hörbare Wiedergabe und Touch-Bedienung sind nicht bestätigt. Die Paketprüfung der Sprachdateien ist kein Hörtest.

Alle bestehenden vollständigen Release-Gates bleiben unverändert. Dieser Download ist keine Empfehlung für ein ungeprüftes Familienupdate und keine neue APK-Variante. Die Ausnahme für einen wahrheitsgetreu gekennzeichneten Testkandidaten steht in der nativen [AGENTS.md](https://github.com/Ullmann27/lumo-godot/blob/{GODOT['revision']}/AGENTS.md).
'''


def validate_tag(tag: str) -> None:
    require(tag == TAG and not tag.startswith('coachpreview-build-'), 'Only the fixed isolated test tag is permitted')


def validate_release(release: dict, assets: dict, *, draft: bool, notes: str, release_id: int | None = None) -> dict:
    validate_tag(release.get('tag_name', ''))
    require(type(release.get('id')) is int and release['id'] > 0, 'Release ID missing')
    require(release_id is None or release['id'] == release_id, 'Release identity changed')
    require(release.get('target_commitish') == HOST_COMMIT, 'Release targets a different source')
    require(release.get('draft') is draft and release.get('prerelease') is True, 'Release is not the expected test draft/prerelease')
    require(release.get('name') == TITLE and release.get('body') == notes, 'Test title or limitations were changed')
    # GitHub can use an untagged-* URL while a new release is still a draft.
    # Immutable release/asset IDs bind that phase; only the published URL is a
    # deliverable and must match the exact fixed tag.
    page = urllib.parse.urlsplit(release.get('html_url', ''))
    require(page.scheme == 'https' and page.netloc == 'github.com'
            and page.path.startswith(f'/{REPOSITORY}/releases/') and not page.query and not page.fragment,
            'Unexpected release URL')
    if not draft:
        require(release['html_url'] == f'https://github.com/{REPOSITORY}/releases/tag/{TAG}', 'Published release URL does not match the fixed test tag')
    remote = release.get('assets')
    require(isinstance(remote, list) and len(remote) == len(assets), 'Partial upload or unexpected additional assets')
    result = {}
    ids = set()
    for value in remote:
        name = value.get('name')
        require(name in assets and name not in result, 'Unexpected or duplicate remote asset')
        expected = assets[name]
        require(type(value.get('id')) is int and value['id'] > 0 and value['id'] not in ids, 'Missing or duplicate asset ID')
        require(value.get('state') == 'uploaded' and value.get('size') == expected['bytes'], 'Incomplete remote asset or wrong size')
        public_url = f'https://github.com/{REPOSITORY}/releases/download/{TAG}/{name}'
        if not draft:
            require(value.get('browser_download_url') == public_url, 'Unexpected public download URL')
        result[name] = {'id': value['id'], 'bytes': expected['bytes'], 'sha256': expected['sha256'],
                        'url': public_url}
        ids.add(value['id'])
    return result


class Checkpoint:
    """A persistent write-intent lock. Never resumes or overwrites old attempts."""

    def __init__(self, path: Path, preflight_path: Path):
        self.path = path
        self.data = {'schema': 1, 'created_at': utc_now(), 'repository': REPOSITORY,
                     'tag': TAG, 'host_commit': HOST_COMMIT, 'apk_sha256': APK_SHA256,
                     'preflight_report': str(preflight_path), 'events': [], 'status': 'PREPARED'}
        try:
            with path.open('x', encoding='utf-8') as stream:
                os.chmod(path, 0o600)
                json.dump(self.data, stream, indent=2)
                stream.write('\n')
                stream.flush()
                os.fsync(stream.fileno())
        except FileExistsError as error:
            raise TransportError('A previous upload checkpoint exists; manual read-only reconciliation is required, no retry') from error

    def record(self, phase: str, **values) -> None:
        self.data['status'] = phase
        self.data.update(values)
        self.data['events'].append({'phase': phase, 'at': utc_now()})
        with tempfile.NamedTemporaryFile(mode='w', encoding='utf-8', prefix='.checkpoint-', dir=self.path.parent, delete=False) as stream:
            temporary = Path(stream.name)
            json.dump(self.data, stream, indent=2)
            stream.write('\n')
            stream.flush()
            os.fsync(stream.fileno())
        os.replace(temporary, self.path)
        directory = os.open(self.path.parent, os.O_RDONLY | os.O_DIRECTORY)
        try:
            os.fsync(directory)
        finally:
            os.close(directory)


class GitHub:
    def __init__(self):
        self.env = dict(os.environ, GH_HOST='github.com', GH_PROMPT_DISABLED='1', GH_PAGER='cat', NO_COLOR='1')
        # Never request debug HTTP headers or consult an interactive browser.
        self.env.pop('GH_DEBUG', None)
        self.gh = '/usr/bin/gh'
        self.release_id = None

    def auth_and_repository(self) -> None:
        command([self.gh, 'auth', 'status', '--hostname', 'github.com'], env=self.env)
        actor = self.api('user')
        require(actor.get('login') == 'Ullmann27', 'Authenticated GitHub account is not the intended owner Ullmann27')
        repo = self.api(f'repos/{REPOSITORY}')
        require(repo.get('full_name') == REPOSITORY and repo.get('owner', {}).get('login') == 'Ullmann27', 'Unexpected repository owner')
        require(repo.get('private') is False and repo.get('archived') is False and repo.get('disabled') is False, 'Expected active public repository is unavailable')
        require(repo.get('permissions', {}).get('push') is True, 'Authenticated account lacks repository write permission')
        commit = self.api(f'repos/{REPOSITORY}/git/commits/{HOST_COMMIT}')
        require(commit.get('sha') == HOST_COMMIT and commit.get('tree', {}).get('sha') == HOST_TREE, 'Remote source commit/tree mismatch')

    def api(self, endpoint: str, *, missing_ok: bool = False) -> dict | None:
        result = subprocess.run([self.gh, 'api', '--hostname', 'github.com', '--method', 'GET', '--include',
                                 '-H', 'Accept: application/vnd.github+json', endpoint],
                                cwd=WORK, env=self.env, capture_output=True, timeout=120, check=False)
        require(len(result.stdout) <= 4 * CHUNK, 'Unexpectedly large API metadata')
        raw = result.stdout.replace(b'\r\n', b'\n')
        header, separator, body = raw.partition(b'\n\n')
        status = re.match(rb'HTTP/\S+ (\d{3})(?: |\n|$)', header)
        require(status is not None and separator, 'API response lacked a verified HTTP status; no absence inferred')
        code = int(status.group(1))
        if missing_ok and code == 404:
            require(result.returncode in (0, 1), 'Metadata command failed after a 404 response; no absence inferred')
            return None
        require(result.returncode == 0 and code == 200, f'GitHub metadata read failed (HTTP {code}); no retry or absence inferred')
        value = json.loads(body)
        require(isinstance(value, dict), 'Expected one API metadata object')
        return value

    def ensure_absent(self) -> None:
        # REST's /releases/tags endpoint only finds published releases. Match
        # gh 2.46's official FetchRelease approach for pending draft tags.
        require(self.lookup_release_id() is None, 'The test release or draft already exists; never overwrite or reuse it')
        self.ensure_tag_absent()

    def ensure_tag_absent(self) -> None:
        require(self.api(f'repos/{REPOSITORY}/git/ref/tags/{TAG}', missing_ok=True) is None, 'The test Git tag already exists; never replace or reuse it')

    def lookup_release_id(self) -> int | None:
        query = '''query OriginalTestRelease($owner: String!, $name: String!, $tagName: String!) {
          repository(owner: $owner, name: $name) {
            nameWithOwner
            release(tagName: $tagName) { databaseId tagName isDraft }
          }
        }'''
        output = command([self.gh, 'api', '--hostname', 'github.com', 'graphql',
                          '-f', 'query=' + query, '-f', 'owner=Ullmann27',
                          '-f', 'name=lumo-lernen', '-f', 'tagName=' + TAG], env=self.env)
        value = json.loads(output)
        require(isinstance(value, dict) and not value.get('errors'), 'GraphQL release lookup failed; no absence inferred')
        repo = value.get('data', {}).get('repository')
        require(isinstance(repo, dict) and repo.get('nameWithOwner') == REPOSITORY
                and 'release' in repo, 'GraphQL repository/release binding is missing')
        release = repo['release']
        if release is None:
            return None
        require(isinstance(release, dict) and release.get('tagName') == TAG
                and type(release.get('isDraft')) is bool
                and type(release.get('databaseId')) is int and release['databaseId'] > 0,
                'GraphQL release identity is invalid')
        return release['databaseId']

    def create_draft(self, notes_path: Path) -> None:
        # No assets here: gh release create/upload use automatic asset retries.
        # Each original file instead gets one explicit raw API POST below.
        command([self.gh, 'release', 'create', TAG,
                 '--repo', REPOSITORY, '--target', HOST_COMMIT, '--draft', '--prerelease',
                 '--latest=false', '--title', TITLE, '--notes-file', str(notes_path)], env=self.env, timeout=180)

    def upload_asset_once(self, release_id: int, name: str, asset: dict) -> dict:
        require(name in asset_expectations() and asset == asset_expectations()[name], 'Only a fixed original asset may be uploaded')
        require(type(release_id) is int and release_id > 0, 'Verified draft release ID is required')
        endpoint = f'https://uploads.github.com/repos/{REPOSITORY}/releases/{release_id}/assets?name=' + urllib.parse.quote(name, safe='')
        content_type = ('application/vnd.android.package-archive' if name == APK_NAME
                        else 'application/json' if name.endswith('.json') else 'text/plain')
        response = command([self.gh, 'api', '--hostname', 'github.com', '--method', 'POST', '--include',
                            '-H', 'Content-Type: ' + content_type,
                            '-H', 'Content-Length: ' + str(asset['bytes']),
                            '--input', asset['path'], endpoint], env=self.env, timeout=3600)
        raw = response.replace(b'\r\n', b'\n')
        header, separator, body = raw.partition(b'\n\n')
        status = re.match(rb'HTTP/\S+ (\d{3})(?: |\n|$)', header)
        require(status is not None and separator and int(status.group(1)) == 201,
                'Asset POST did not confirm HTTP 201; stop without retry')
        result = json.loads(body)
        require(isinstance(result, dict), 'Asset POST returned malformed metadata; stop without retry')
        return result

    def release(self) -> dict:
        if self.release_id is None:
            self.release_id = self.lookup_release_id()
        require(self.release_id is not None, 'Created draft is not readable; stop for read-only reconciliation')
        return self.api(f'repos/{REPOSITORY}/releases/{self.release_id}')

    def authenticated_readback(self, asset: dict) -> dict:
        with tempfile.TemporaryFile() as errors:
            process = subprocess.Popen([self.gh, 'api', '--hostname', 'github.com', '--method', 'GET',
                                        '-H', 'Accept: application/octet-stream',
                                        f"repos/{REPOSITORY}/releases/assets/{asset['id']}"],
                                       cwd=WORK, env=self.env, stdout=subprocess.PIPE, stderr=errors)
            timer = threading.Timer(1800, process.kill)
            timer.daemon = True
            timer.start()
            try:
                result = stream_identity(process.stdout, asset['bytes'], asset['sha256'])
                require(process.wait(timeout=15) == 0, 'Authenticated asset download failed; draft remains unpublished')
                return result
            finally:
                timer.cancel()
                if process.poll() is None:
                    process.kill()
                    process.wait()
                process.stdout.close()

    def publish_test(self, release_id: int) -> None:
        require(type(release_id) is int and release_id > 0, 'Verified draft release ID is required for publication')
        # Bind the PATCH to the previously verified ID, without resolving TAG
        # again as gh release edit would. The string make_latest=false is the
        # release API's documented enum, while draft/prerelease are booleans.
        response = command([self.gh, 'api', '--hostname', 'github.com', '--method', 'PATCH', '--include',
                            f'repos/{REPOSITORY}/releases/{release_id}',
                            '-F', 'draft=false', '-F', 'prerelease=true', '-f', 'make_latest=false',
                            '-f', 'tag_name=' + TAG, '-f', 'target_commitish=' + HOST_COMMIT],
                           env=self.env, timeout=180)
        raw = response.replace(b'\r\n', b'\n')
        header, separator, body = raw.partition(b'\n\n')
        status = re.match(rb'HTTP/\S+ (\d{3})(?: |\n|$)', header)
        require(status is not None and separator and int(status.group(1)) == 200,
                'Publication PATCH did not confirm HTTP 200; stop without retry')
        value = json.loads(body)
        require(isinstance(value, dict) and value.get('id') == release_id,
                'Publication PATCH did not confirm the verified release ID')

    def confirm_tag_and_not_latest(self, release_id: int) -> None:
        reference = self.api(f'repos/{REPOSITORY}/git/ref/tags/{TAG}')
        require(reference.get('ref') == f'refs/tags/{TAG}', 'Published Git tag identity mismatch')
        obj = reference.get('object', {})
        for _ in range(5):
            if obj.get('type') != 'tag':
                break
            obj = self.api(f"repos/{REPOSITORY}/git/tags/{obj['sha']}").get('object', {})
        require(obj.get('type') == 'commit' and obj.get('sha') == HOST_COMMIT, 'Published tag targets a different commit')
        latest = self.api(f'repos/{REPOSITORY}/releases/latest', missing_ok=True)
        require(latest is None or latest.get('id') != release_id, 'Test release unexpectedly became Latest')

    def anonymous_readback(self, asset: dict) -> dict:
        # --disable is first: no curlrc can inject cookies, auth or other URLs.
        # No --netrc, gh credentials, Authorization or Cookie are used. TLS is
        # verified normally; only HTTPS redirects are accepted. IPv4 was tested
        # in this environment. Neither the APK nor signed redirect URLs are saved.
        arguments = ['/usr/bin/curl', '--disable', '--ipv4', '--location', '--max-redirs', '5',
                     '--proto', '=https', '--proto-redir', '=https', '--fail', '--silent', '--show-error',
                     '--connect-timeout', '30', '--max-time', '1800',
                     '--header', 'Accept: application/octet-stream', '--header', 'Authorization:',
                     '--header', 'Cookie:', '--user-agent', 'LumoOriginalTestArtifactTransport/1',
                     '--write-out', '%{stderr}\nLUMO_HTTP_STATUS:%{http_code}\n', asset['url']]
        with tempfile.TemporaryFile() as diagnostics:
            process = subprocess.Popen(arguments, cwd=WORK, stdout=subprocess.PIPE, stderr=diagnostics)
            try:
                result = stream_identity(process.stdout, asset['bytes'], asset['sha256'])
                require(process.wait(timeout=15) == 0, 'Anonymous HTTPS asset download failed')
                diagnostics.seek(0)
                require(diagnostics.read(CHUNK).rstrip().endswith(b'LUMO_HTTP_STATUS:200'), 'Anonymous download did not confirm HTTP 200')
                return result
            finally:
                if process.poll() is None:
                    process.kill()
                    process.wait()
                process.stdout.close()


def assert_local_unchanged(preflight: dict) -> None:
    require(source_identity() == preflight['host'], 'Source changed after preflight')
    for name, asset in preflight['assets'].items():
        require(fingerprint(Path(asset['path'])) == preflight['file_fingerprints'][name], 'Original file changed after preflight')


def upload_test(preflight: dict, preflight_path: Path, notes_path: Path, checkpoint_path: Path,
                github: GitHub | None = None) -> dict:
    validate_tag(preflight.get('tag', ''))
    require(preflight.get('status') == 'LOCAL_PREFLIGHT_PASS' and preflight.get('release_accepted') is False, 'A real local preflight is required; product release remains unaccepted')
    require(preflight.get('repository') == REPOSITORY and preflight.get('host') == {
        'commit': HOST_COMMIT, 'tree': HOST_TREE, 'tracked_source_clean': True
    }, 'Preflight source binding differs from the original')
    require(preflight.get('apk') == {'bytes': APK_BYTES, 'sha256': APK_SHA256}
            and preflight.get('assets') == asset_expectations(), 'Preflight artifact binding differs from the original')
    require(not checkpoint_path.exists(), 'A previous checkpoint exists; inspect and reconcile it read-only, no automatic retry')
    client = github or GitHub()
    client.auth_and_repository()
    client.ensure_absent()
    assert_local_unchanged(preflight)
    notes = notes_path.read_text()
    require(notes == release_notes(), 'Test notes no longer contain the fixed complete limitations')
    checkpoint = Checkpoint(checkpoint_path, preflight_path)
    assets = preflight['assets']
    try:
        checkpoint.record('CREATE_DRAFT_REQUESTED')
        client.create_draft(notes_path)
        release = client.release()
        validate_release(release, {}, draft=True, notes=notes)
        release_id = release['id']
        require(release.get('upload_url') == f'https://uploads.github.com/repos/{REPOSITORY}/releases/{release_id}/assets{{?name,label}}', 'Draft upload endpoint is not the exact repository/release endpoint')
        checkpoint.record('DRAFT_CREATED', release_id=release_id, release_url=release['html_url'], assets={})
        remote = {}
        for name, asset in assets.items():
            assert_local_unchanged(preflight)
            checkpoint.record('ASSET_UPLOAD_REQUESTED', current_asset=name, assets=remote)
            print(f'One raw asset POST, without retry: {name}', flush=True)
            uploaded = client.upload_asset_once(release_id, name, asset)
            checked = validate_release({**release, 'assets': [uploaded]}, {name: asset},
                                       draft=True, notes=notes, release_id=release_id)[name]
            require(checked['id'] not in {item['id'] for item in remote.values()}, 'Server reused an asset ID')
            remote[name] = checked
            checkpoint.record('ASSET_UPLOADED', current_asset=name, assets=remote)
        require(validate_release(client.release(), assets, draft=True, notes=notes, release_id=release_id) == remote,
                'Server asset inventory differs from the individually uploaded originals')
        checkpoint.record('DRAFT_ASSETS_UPLOADED', assets=remote)
        received = {}
        for name, asset in remote.items():
            print(f'Authenticated full readback: {name}', flush=True)
            received[name] = client.authenticated_readback(asset)
            require(received[name] == {'bytes': asset['bytes'], 'sha256': asset['sha256']}, 'Authenticated readback did not confirm the exact original bytes')
            checkpoint.record('DRAFT_READBACK_IN_PROGRESS', authenticated_readback=received)
        require(validate_release(client.release(), assets, draft=True, notes=notes, release_id=release_id) == remote, 'Draft assets changed after their byte verification')
        assert_local_unchanged(preflight)
        checkpoint.record('DRAFT_BYTES_VERIFIED', authenticated_readback=received)
        client.ensure_tag_absent()
        checkpoint.record('PUBLISH_TEST_REQUESTED')
        client.publish_test(release_id)
        public = client.release()
        require(validate_release(public, assets, draft=False, notes=notes, release_id=release_id) == remote, 'Published asset IDs differ from the verified draft')
        client.confirm_tag_and_not_latest(release_id)
        checkpoint.record('TEST_PRERELEASE_PUBLISHED')
        anonymous = {}
        for name, asset in remote.items():
            print(f'Anonymous full HTTPS readback: {name}', flush=True)
            anonymous[name] = client.anonymous_readback(asset)
            require(anonymous[name] == {'bytes': asset['bytes'], 'sha256': asset['sha256']}, 'Anonymous readback did not confirm the exact original bytes')
            checkpoint.record('ANONYMOUS_READBACK_IN_PROGRESS', anonymous_readback=anonymous)
        checkpoint.record('TEST_DOWNLOAD_VERIFIED', anonymous_readback=anonymous,
                          direct_apk_url=remote[APK_NAME]['url'], release_accepted=False, open_gates=OPEN_GATES)
        return checkpoint.data
    except BaseException as error:
        # Record the preceding phase, including write intent, but never repair,
        # delete, overwrite, retry, or falsely retract an uncertain publication.
        phase = checkpoint.data['status']
        checkpoint.record('STOPPED_REQUIRES_RECONCILIATION', stopped_after=phase,
                          error_type=type(error).__name__, automatic_retry_permitted=False)
        raise


def save_new_json(directory: Path, prefix: str, value: dict) -> Path:
    directory.mkdir(parents=True, exist_ok=True)
    name = f"{prefix}-{datetime.now(timezone.utc).strftime('%Y%m%dT%H%M%SZ')}-{uuid.uuid4().hex[:8]}.json"
    path = directory / name
    with path.open('x', encoding='utf-8') as stream:
        json.dump(value, stream, indent=2, ensure_ascii=False)
        stream.write('\n')
        stream.flush()
        os.fsync(stream.fileno())
    return path


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--upload-test', action='store_true', help='Explicitly upload the verified original as this fixed draft, verify all bytes, then publish only the test prerelease')
    args = parser.parse_args()
    evidence = WORK / 'evidence'
    try:
        if args.upload_test:
            require(not (WORK / 'upload-checkpoint.json').exists(), 'Existing upload checkpoint blocks all repeat attempts; read-only reconciliation required')
        result = local_preflight()
        path = save_new_json(evidence, 'preflight', result)
        print(f'LOCAL_PREFLIGHT_PASS: {path}', flush=True)
        notes_path = WORK / 'TEST-RELEASE-NOTES.md'
        require(notes_path.read_text() == release_notes(), 'Reviewable notes file differs from the fixed notes')
        if not args.upload_test:
            print('No authentication or remote mutation attempted. Full product release remains NOT_RELEASE.')
            return 0
        uploaded = upload_test(result, path, notes_path, WORK / 'upload-checkpoint.json')
        print(f"TEST_DOWNLOAD_VERIFIED: {uploaded['direct_apk_url']}")
        return 0
    except (TransportError, OSError, ValueError, KeyError, zipfile.BadZipFile, subprocess.SubprocessError) as error:
        # Do not echo HTTP/CLI diagnostics, environment, token-bearing redirect
        # URLs or arbitrary exception text into durable/public evidence.
        failure = {'schema': 1, 'at': utc_now(), 'status': 'STOPPED', 'error_type': type(error).__name__,
                   'detail': str(error) if isinstance(error, TransportError) else 'Local tool, input, or network operation failed; no automatic retry',
                   'upload_requested': args.upload_test, 'release_accepted': False}
        path = save_new_json(evidence, 'stopped', failure)
        print(f"STOPPED: {failure['detail']}; evidence: {path}", file=sys.stderr)
        return 1


if __name__ == '__main__':
    raise SystemExit(main())
