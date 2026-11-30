#!/usr/bin/env python3
"""Read-only source audit and verified archive of completed LUMO 2110 outputs."""
from __future__ import annotations

from collections import Counter
from datetime import datetime, timezone
import hashlib
import json
import os
from pathlib import Path
import re
import resource
import shutil
import stat
import time
import zipfile

SOURCE = Path('/run/lumo-host-2110-output')
APK = Path('/workspace/scratch/a419059a55eb/lumo-2110-recovered-candidate/Lumo-Lernen-0.15.23-2110-arm64-preview.apk')
EXPECTED_APK_BYTES = 738346182
EXPECTED_APK_SHA256 = '1ac422aeccdff015761c9476574474da0754523b2dc188d9df31da446e99e608'
OUTPUT = Path(__file__).resolve().parent / 'proof-v1'
JAR_PREFIX = 'compressed-assets/release/compressReleaseAssets/out/'
CHUNK = 256 * 1024
DISK_RESERVE = 64 * 1024 * 1024
OVERHEAD_RESERVE = 16 * 1024 * 1024
SECRET_MARKERS = re.compile(
    rb'-----BEGIN (?:RSA |EC |DSA |OPENSSH |ENCRYPTED )?PRIVATE KEY-----'
    rb'|(?:storePassword|keyPassword|client_secret|refresh_token|access_token|api_key)'
    rb'\s*[:=]\s*[\"\x27]?[^\x00\s\"\x27]{6,}', re.IGNORECASE)


def now():
    return datetime.now(timezone.utc).isoformat()


def write_json(name, value):
    with (OUTPUT / name).open('x') as handle:
        json.dump(value, handle, ensure_ascii=False, indent=2)
        handle.write('\n')


def record(path):
    info = path.lstat()
    kind = 'file' if stat.S_ISREG(info.st_mode) else 'directory' if stat.S_ISDIR(info.st_mode) else 'unexpected'
    if kind == 'unexpected':
        raise ValueError(f'Nonregular source entry: {path}')
    return {'path': str(path.relative_to(SOURCE)), 'kind': kind, 'bytes': info.st_size,
            'allocated_bytes': info.st_blocks * 512, 'mode': stat.S_IMODE(info.st_mode),
            'device': info.st_dev, 'inode': info.st_ino, 'hardlinks': info.st_nlink,
            'uid': info.st_uid, 'gid': info.st_gid, 'mtime_ns': info.st_mtime_ns,
            'ctime_ns': info.st_ctime_ns}


def inventory():
    rows = [record(SOURCE)]
    for directory, dirs, files in os.walk(SOURCE, followlinks=False):
        dirs.sort(); files.sort()
        rows.extend(record(Path(directory) / name) for name in dirs + files)
    return sorted(rows, key=lambda row: row['path'])


def process_access(rows):
    identities = {(row['device'], row['inode']) for row in rows}
    matches, denied, checked, races = [], [], 0, 0
    for proc in Path('/proc').iterdir():
        if not proc.name.isdigit():
            continue
        checked += 1
        pid = int(proc.name)
        for kind in ('cwd', 'exe'):
            try:
                target = os.readlink(proc / kind)
                if target == str(SOURCE) or target.startswith(str(SOURCE) + '/'):
                    matches.append({'pid': pid, 'kind': kind, 'path': target})
            except FileNotFoundError:
                pass
            except PermissionError:
                denied.append({'pid': pid, 'kind': kind})
        try:
            for fd in (proc / 'fd').iterdir():
                try:
                    info = fd.stat()
                    if (info.st_dev, info.st_ino) in identities:
                        matches.append({'pid': pid, 'kind': 'fd', 'fd': fd.name,
                                        'path': os.readlink(fd), 'device': info.st_dev,
                                        'inode': info.st_ino})
                except FileNotFoundError:
                    races += 1
                except PermissionError:
                    denied.append({'pid': pid, 'kind': 'fd', 'fd': fd.name})
        except FileNotFoundError:
            races += 1
        except PermissionError:
            denied.append({'pid': pid, 'kind': 'fd_directory'})
        try:
            for line in (proc / 'maps').read_text().splitlines():
                fields = line.split(None, 5)
                if len(fields) < 5:
                    continue
                major, minor = (int(value, 16) for value in fields[3].split(':'))
                identity = (os.makedev(major, minor), int(fields[4]))
                if identity in identities:
                    matches.append({'pid': pid, 'kind': 'mmap', 'device': identity[0],
                                    'inode': identity[1], 'path': fields[5] if len(fields) > 5 else None})
        except FileNotFoundError:
            races += 1
        except PermissionError:
            denied.append({'pid': pid, 'kind': 'maps'})
    return {'observed_at': now(), 'visible_processes_checked': checked,
            'own_scan_pid': os.getpid(), 'active_references': matches,
            'unreadable_process_entries': denied, 'transient_disappearances': races,
            'scope': 'Processes exposed in this execution process namespace; no claim about inaccessible namespaces.'}


def check_disk(extra=0):
    available = shutil.disk_usage(OUTPUT).free
    if available < DISK_RESERVE + extra:
        raise ValueError(f'Insufficient workspace reserve: {available} < {DISK_RESERVE + extra}')
    return available


def check_sensitive_name(path):
    lower = path.name.lower()
    if lower.endswith(('.keystore', '.jks', '.jceks', '.p12', '.pfx', '.pem', '.key')) or lower in {
        '.env', 'key.properties', 'keystore.properties', 'credentials.json', 'secrets.json'}:
        raise ValueError(f'Unexpected key/credential file; archive stopped: {path.relative_to(SOURCE)}')


def digest_file(path, scan_secrets=False):
    digest = hashlib.sha256()
    size, overlap = 0, b''
    with path.open('rb') as handle:
        while block := handle.read(CHUNK):
            if scan_secrets:
                if size == 0 and block[:4] in (b'\xfe\xed\xfe\xed', b'\xce\xce\xce\xce'):
                    raise ValueError(f'Unexpected keystore magic; archive stopped: {path.relative_to(SOURCE)}')
                combined = overlap + block
                if SECRET_MARKERS.search(combined):
                    raise ValueError(f'Possible key/credential content; archive stopped without printing it: {path.relative_to(SOURCE)}')
                overlap = combined[-1024:]
            digest.update(block)
            size += len(block)
    return {'bytes': size, 'sha256': digest.hexdigest()}


def compare_members(left, right):
    left_hash, right_hash = hashlib.sha256(), hashlib.sha256()
    size = 0
    while True:
        a, b = left.read(CHUNK), right.read(CHUNK)
        if a != b:
            raise ValueError(f'Actual decompressed JAR/APK member bytes differ at offset {size}')
        if not a:
            break
        left_hash.update(a); right_hash.update(b); size += len(a)
    return {'bytes': size, 'jar_member_sha256': left_hash.hexdigest(),
            'apk_member_sha256': right_hash.hexdigest(), 'byte_for_byte_equal': True,
            'both_members_fully_read_and_crc_checked': True}


def main():
    started = time.monotonic()
    if OUTPUT.exists() or OUTPUT.is_symlink():
        raise ValueError('A fresh proof output is required')
    OUTPUT.mkdir(mode=0o700)
    report = {'schema': 'lumo.completed-build-output-preservation/v1', 'status': 'failed',
              'source': str(SOURCE), 'apk': str(APK), 'started_at': now(),
              'deletion_performed': False, 'source_files_modified': False,
              'archive_is_not_an_apk_or_release_acceptance': True}
    try:
        before = inventory()
        files = [row for row in before if row['kind'] == 'file']
        jars = [row for row in files if row['path'].startswith(JAR_PREFIX) and row['path'].endswith('.jar')]
        jar_paths = {row['path'] for row in jars}
        rest = [row for row in files if row['path'] not in jar_paths]
        report.update(file_count=len(files), directory_count=len(before) - len(files),
                      total_file_bytes=sum(row['bytes'] for row in files),
                      total_allocated_bytes=sum(row['allocated_bytes'] for row in before),
                      asset_jar_count=len(jars), asset_jar_bytes=sum(row['bytes'] for row in jars),
                      remaining_file_count=len(rest), remaining_file_bytes=sum(row['bytes'] for row in rest))
        access = process_access(before)
        write_json('process-access-before.json', access)
        if access['active_references'] or access['unreadable_process_entries']:
            raise ValueError('Source process access could not be excluded in the visible process namespace')
        required_growth = report['remaining_file_bytes'] + OVERHEAD_RESERVE
        report['workspace_preflight'] = {'free_bytes': check_disk(required_growth),
                                         'planned_maximum_archive_and_proof_growth': required_growth,
                                         'preserved_free_reserve_bytes': DISK_RESERVE}
        for row in files:
            check_sensitive_name(SOURCE / row['path'])
        for index, row in enumerate(files):
            actual = digest_file(SOURCE / row['path'], scan_secrets=row['path'] not in jar_paths)
            if actual['bytes'] != row['bytes']:
                raise ValueError('Source file size changed during hashing: ' + row['path'])
            row['sha256'] = actual['sha256']
            if index % 200 == 0:
                check_disk()
        write_json('source-inventory.json', {'schema': 'lumo.file-sha-inode-inventory/v1',
                                            'root': str(SOURCE), 'entries': before})
        apk_stat = APK.stat()
        apk_identity = digest_file(APK)
        if apk_identity != {'bytes': EXPECTED_APK_BYTES, 'sha256': EXPECTED_APK_SHA256}:
            raise ValueError('Original APK identity mismatch')
        report['apk_identity'] = {**apk_identity, 'device': apk_stat.st_dev,
                                  'inode': apk_stat.st_ino, 'hardlinks': apk_stat.st_nlink}
        compared = []
        with zipfile.ZipFile(APK) as apk_zip:
            apk_members = apk_zip.infolist()
            counts = Counter(info.filename for info in apk_members)
            if any(count != 1 for count in counts.values()):
                raise ValueError('Duplicate member in original APK')
            for row in jars:
                with zipfile.ZipFile(SOURCE / row['path']) as jar:
                    entries = jar.infolist()
                    names = [entry.filename for entry in entries]
                    if not entries or len(names) != len(set(names)):
                        raise ValueError('Empty or duplicate asset JAR entries: ' + row['path'])
                    verified = []
                    for item in entries:
                        if item.is_dir():
                            verified.append({'path': item.filename, 'kind': 'directory'})
                            continue
                        counterpart = apk_zip.getinfo(item.filename)
                        if counterpart.is_dir() or counterpart.file_size != item.file_size:
                            raise ValueError('APK member size/type mismatch: ' + item.filename)
                        with jar.open(item) as left, apk_zip.open(counterpart) as right:
                            proof = compare_members(left, right)
                        if proof['bytes'] != item.file_size:
                            raise ValueError('Member byte-count mismatch: ' + item.filename)
                        verified.append({'path': item.filename, 'kind': 'file', **proof,
                                         'jar_crc': item.CRC, 'apk_crc': counterpart.CRC,
                                         'jar_compression': item.compress_type,
                                         'apk_compression': counterpart.compress_type})
                    compared.append({'jar_path': row['path'], 'jar_bytes': row['bytes'],
                                     'jar_sha256': row['sha256'], 'members': verified})
        write_json('asset-jar-apk-comparison.json', {'schema': 'lumo.asset-jar-apk-byte-comparison/v1',
                    'apk': report['apk_identity'], 'jars': compared,
                    'comparison': 'Every decompressed file byte was read and compared from both original containers; CRC was checked by ZipFile at EOF.'})
        check_disk(report['remaining_file_bytes'] + 4 * 1024 * 1024)
        archive = OUTPUT / 'remaining-build-intermediates.zip'
        with zipfile.ZipFile(archive, mode='x', compression=zipfile.ZIP_DEFLATED,
                             compresslevel=6, allowZip64=True) as target:
            for row in rest:
                target.write(SOURCE / row['path'], arcname=row['path'])
                check_disk()
        verified_archive = []
        with zipfile.ZipFile(archive) as source:
            entries = source.infolist()
            if [entry.filename for entry in entries] != [row['path'] for row in rest]:
                raise ValueError('Archive membership differs from the complete remaining-file inventory')
            for entry, original in zip(entries, rest):
                digest, size = hashlib.sha256(), 0
                with source.open(entry) as handle:
                    while block := handle.read(CHUNK):
                        digest.update(block); size += len(block)
                if size != original['bytes'] or digest.hexdigest() != original['sha256']:
                    raise ValueError('Archive full readback mismatch: ' + entry.filename)
                if stat.S_IMODE(entry.external_attr >> 16) != original['mode']:
                    raise ValueError('Archive file mode mismatch: ' + entry.filename)
                verified_archive.append({'path': entry.filename, 'bytes': size, 'sha256': digest.hexdigest(),
                                         'mode': original['mode'], 'crc_checked_at_eof': True})
        archive_identity = digest_file(archive)
        write_json('archive-readback.json', {'schema': 'lumo.zip-full-readback/v1',
                   'archive': {'path': archive.name, **archive_identity}, 'entries': verified_archive,
                   'original_directory_metadata': 'source-inventory.json'})
        after = inventory()
        expected_after = [{key: value for key, value in row.items() if key != 'sha256'} for row in before]
        if after != expected_after:
            raise ValueError('Source paths, sizes, modes, inodes or modification metadata changed')
        if (APK.stat().st_dev, APK.stat().st_ino, APK.stat().st_size, APK.stat().st_mtime_ns,
                APK.stat().st_ctime_ns) != (apk_stat.st_dev, apk_stat.st_ino, apk_stat.st_size,
                                         apk_stat.st_mtime_ns, apk_stat.st_ctime_ns):
            raise ValueError('Original APK identity metadata changed during verification')
        access_after = process_access(after)
        write_json('process-access-after.json', access_after)
        if access_after['active_references'] or access_after['unreadable_process_entries']:
            raise ValueError('Source became active during preservation')
        report.update(status='preserved_and_verified', source_metadata_unchanged=True,
                      all_asset_jar_members_match_original_apk=True,
                      remaining_archive={'path': str(archive), **archive_identity,
                                         'entries_fully_read_back': len(verified_archive)},
                      unexpected_key_or_secret_indicators=[],
                      secret_scan_scope='Filename extensions/names, JKS/JCEKS magic, PEM private-key headers and explicit credential assignment patterns in archived source bytes.',
                      workspace_free_after=check_disk())
    except Exception as exc:
        report['error'] = f'{type(exc).__name__}: {exc}'
    finally:
        report['finished_at'] = now()
        report['elapsed_seconds'] = time.monotonic() - started
        report['peak_rss_kib'] = resource.getrusage(resource.RUSAGE_SELF).ru_maxrss
        write_json('PRESERVATION_RESULT.json', report)
    print(json.dumps(report, ensure_ascii=False))
    return 0 if report['status'] == 'preserved_and_verified' else 1


if __name__ == '__main__':
    raise SystemExit(main())
