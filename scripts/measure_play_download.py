"""Measure an existing APK set with bundletool; never build, sign or publish it.

Official command contract: https://developer.android.com/tools/bundletool
These are compressed download estimates, not ZIP sizes or Play Console approval.
An APK set can itself have been built for a subset of devices. This tool cannot
establish that coverage or bind it to an AAB without original build provenance.
"""
from __future__ import annotations

import argparse
import csv
from datetime import datetime, timezone
import hashlib
import io
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys
import zipfile


class MeasurementError(RuntimeError):
    """The supplied input or actual bundletool result cannot be measured safely."""


def sha256(path: Path) -> str:
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, 'sha256').hexdigest()


def input_file(path: Path, suffix: str) -> Path:
    if path.is_symlink() or not path.is_file() or path.suffix.lower() != suffix:
        raise MeasurementError('Expected an existing regular ' + suffix + ' file')
    resolved = path.resolve(strict=True)
    if resolved.stat().st_size <= 0:
        raise MeasurementError('Input file is empty')
    return resolved


def descriptor(path: Path) -> dict:
    return {'filename': path.name, 'bytes': path.stat().st_size, 'sha256': sha256(path)}


def parse_size_csv(raw: str) -> dict:
    """Accept only the aggregate MIN,MAX CSV from a non-dimensioned size call."""
    if len(raw.encode('utf-8')) > 16 * 1024:
        raise MeasurementError('Oversized bundletool size output')
    try:
        rows = list(csv.reader(io.StringIO(raw), strict=True))
    except csv.Error as error:
        raise MeasurementError('Malformed bundletool size CSV') from error
    if len(rows) != 2 or rows[0] != ['MIN', 'MAX'] or len(rows[1]) != 2:
        raise MeasurementError('Expected exactly one MIN,MAX bundletool size row')
    if any(re.fullmatch(r'[0-9]+', value) is None for value in rows[1]):
        raise MeasurementError('Download sizes must be nonnegative integer bytes')
    minimum, maximum = map(int, rows[1])
    if not 0 < minimum <= maximum <= 2**63 - 1:
        raise MeasurementError('Download size range is empty, reversed or out of bounds')
    return {'minimumBytes': minimum, 'maximumBytes': maximum}


def reject_constant(value: str):
    raise MeasurementError('Non-finite value in device specification: ' + value)


def unique_fields(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise MeasurementError('Duplicate field in device specification')
        result[key] = value
    return result


def inspect_apks(path: Path) -> None:
    with zipfile.ZipFile(path) as archive:
        entries = archive.infolist()
        names = [entry.filename for entry in entries]
        if len(set(names)) != len(names):
            raise MeasurementError('APK set contains duplicate archive entries')
        for name in names:
            parts = name.rstrip('/').split('/')
            if (not name or name.startswith('/') or '\\' in name
                    or any(part in ('', '.', '..') for part in parts)):
                raise MeasurementError('APK set contains an unsafe archive path')
        if ('toc.pb' not in names or not 0 < archive.getinfo('toc.pb').file_size <= 32 * 1024**2
                or not any(entry.filename.endswith('.apk') and entry.file_size > 0
                           for entry in entries)):
            raise MeasurementError('Expected an APK set with toc.pb and nonempty APK payloads')


def command_result(command: list[str], label: str) -> dict:
    try:
        result = subprocess.run(command, capture_output=True, text=True,
                                check=False, timeout=600)
    except subprocess.TimeoutExpired as error:
        raise MeasurementError(label + ' timed out') from error
    if result.returncode:
        raise MeasurementError(f'{label} failed (exit {result.returncode})')
    return {'command': command, 'exitCode': result.returncode, 'stdout': result.stdout}


def measure(apks: Path, bundletool: Path, device_spec: Path | None = None) -> dict:
    apks = input_file(apks, '.apks')
    bundletool = input_file(bundletool, '.jar')
    inspect_apks(apks)
    if not zipfile.is_zipfile(bundletool):
        raise MeasurementError('bundletool must be an executable JAR archive')
    inputs = {'apkSet': (apks, descriptor(apks)),
              'bundletool': (bundletool, descriptor(bundletool))}
    filter_args = []
    if device_spec is not None:
        device_spec = input_file(device_spec, '.json')
        if device_spec.stat().st_size > 1024 * 1024:
            raise MeasurementError('Oversized device specification')
        spec = json.loads(device_spec.read_text(encoding='utf-8'),
                          object_pairs_hook=unique_fields, parse_constant=reject_constant)
        if not isinstance(spec, dict) or not spec:
            raise MeasurementError('Device specification must be a nonempty JSON object')
        inputs['deviceSpec'] = (device_spec, descriptor(device_spec))
        filter_args = ['--device-spec=' + str(device_spec)]
    java = shutil.which('java')
    if java is None:
        raise MeasurementError('java is required to run the supplied bundletool')
    prefix = [java, '-jar', str(bundletool)]
    version_run = command_result(prefix + ['version'], 'bundletool version')
    version = version_run['stdout'].strip()
    if re.fullmatch(r'\d+\.\d+\.\d+(?:[-+][0-9A-Za-z.-]+)?', version) is None:
        raise MeasurementError('bundletool did not report an identifiable version')
    command = prefix + ['get-size', 'total', '--apks=' + str(apks), *filter_args]
    base_run = command_result(command + ['--modules=base'], 'bundletool base download size')
    base = parse_size_csv(base_run['stdout'])
    install_run = command_result(command, 'bundletool initial download size')
    install = parse_size_csv(install_run['stdout'])
    if (base['minimumBytes'] > install['minimumBytes']
            or base['maximumBytes'] > install['maximumBytes']):
        raise MeasurementError('Base download estimate exceeds the complete initial download')
    if any(descriptor(path) != before for path, before in inputs.values()):
        raise MeasurementError('A measurement input changed while bundletool was running')
    return {
        'kind': 'bundletool-download-size-estimate',
        'measuredAtUtc': datetime.now(timezone.utc).isoformat(),
        'inputs': {name: before for name, (_, before) in inputs.items()},
        'bundletoolVersion': version,
        'baseModule': base, 'initialInstallation': install,
        'runs': [version_run, base_run, install_run],
        'scope': {
            'method': 'bundletool get-size total; estimated compressed bytes over the wire',
            'deviceFilterApplied': device_spec is not None,
            'configurationScope': ('supplied device specification' if device_spec is not None
                                   else 'configurations contained in the supplied APK set'),
            'apkSetDeviceCoverage': 'not_verified',
            'aabSourceBinding': 'not_verified',
            'allSupportedDevicesVerified': False,
            'playConsoleAccepted': False,
            'signaturesVerified': False,
            'releaseAccepted': False,
        },
    }


def main(arguments=None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--apks', type=Path, required=True)
    parser.add_argument('--bundletool', type=Path, required=True)
    parser.add_argument('--device-spec', type=Path)
    parser.add_argument('--output-json', type=Path)
    args = parser.parse_args(arguments)
    try:
        if args.output_json is not None:
            if args.output_json.exists() or args.output_json.is_symlink():
                raise MeasurementError('Refusing to overwrite an existing output or input file')
            if not args.output_json.parent.is_dir():
                raise MeasurementError('Output parent directory must already exist')
        result = measure(args.apks, args.bundletool, args.device_spec)
        payload = json.dumps(result, indent=2, sort_keys=True, allow_nan=False) + '\n'
        if args.output_json is not None:
            with args.output_json.open('x', encoding='utf-8') as output:
                output.write(payload)
        print(payload, end='')
        return 0
    except (MeasurementError, OSError, ValueError, zipfile.BadZipFile) as error:
        print('Download size measurement failed: ' + str(error), file=sys.stderr)
        return 1


if __name__ == '__main__':
    raise SystemExit(main())
