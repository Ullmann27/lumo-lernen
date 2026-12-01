"""Exercise the real measurement CLI with controlled process/CSV fixtures.

No fixture is a real Android APK set, AAB, signing or Play acceptance result.
The tests cover command selection, immutable evidence and rejected measurements.
"""
from __future__ import annotations

import importlib.util
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import textwrap
import unittest
from unittest import mock
import zipfile

ROOT = Path(__file__).resolve().parents[2]
SPEC = importlib.util.spec_from_file_location('play_download_measurement',
                                             ROOT / 'scripts/measure_play_download.py')
MODULE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MODULE)

JAVA_FIXTURE = r'''
import json
import os
from pathlib import Path
import sys
args = sys.argv[1:]
with Path(os.environ['SIZE_TEST_LOG']).open('a') as log:
    log.write(json.dumps(args) + '\n')
if args[:1] != ['-jar']:
    raise SystemExit(51)
if args[2:] == ['version']:
    print('1.18.0')
elif args[2:4] == ['get-size', 'total']:
    if os.environ.get('SIZE_TEST_FAIL'):
        raise SystemExit(47)
    if '--modules=base' in args:
        print(os.environ.get('SIZE_TEST_BASE', 'MIN,MAX\n100000000,200000000'))
    else:
        print(os.environ.get('SIZE_TEST_INSTALL', 'MIN,MAX\n150000000,300000000'))
        changed = os.environ.get('SIZE_TEST_CHANGE')
        if changed:
            with Path(changed).open('ab') as target:
                target.write(b'changed after the measurement')
else:
    raise SystemExit('unexpected invocation; never build or sign')
'''


class PlayDownloadMeasurementTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory(prefix='lumo size fixture ')
        self.addCleanup(temp.cleanup)
        self.directory = Path(temp.name)
        self.apks = self.directory / 'not real android.apks'
        self.jar = self.directory / 'not real bundletool.jar'
        self.device = self.directory / 'device filter.json'
        self.output = self.directory / 'measurement.json'
        self.log = self.directory / 'commands.jsonl'
        self.bin = self.directory / 'bin'
        self.bin.mkdir()
        self.java = self.bin / 'java'
        self.java.write_text('#!' + sys.executable + '\n' + textwrap.dedent(JAVA_FIXTURE))
        self.java.chmod(0o755)
        with zipfile.ZipFile(self.apks, 'w') as archive:
            archive.writestr('toc.pb', b'synthetic fixture, not a protobuf')
            archive.writestr('splits/base-master.apk', b'synthetic fixture, not an APK')
        with zipfile.ZipFile(self.jar, 'w') as archive:
            archive.writestr('fixture.txt', b'controlled fake Java process used by this test')
        self.device.write_text(json.dumps({'sdkVersion': 36, 'supportedAbis': ['arm64-v8a']}))

    def invoke(self, extra=(), environment=None):
        env = {key: value for key, value in os.environ.items()
               if not key.startswith('SIZE_TEST_')}
        env.update(PATH=str(self.bin) + os.pathsep + env.get('PATH', ''),
                   SIZE_TEST_LOG=str(self.log), PYTHONDONTWRITEBYTECODE='1')
        env.update(environment or {})
        return subprocess.run([
            sys.executable, str(ROOT / 'scripts/measure_play_download.py'),
            '--apks', str(self.apks), '--bundletool', str(self.jar),
            '--output-json', str(self.output), *extra,
        ], capture_output=True, text=True, env=env, timeout=10)

    def test_base_and_install_sizes_are_actual_tool_results_with_retained_raw_csv(self):
        result = self.invoke()
        self.assertEqual(result.returncode, 0, result.stderr)
        report = json.loads(self.output.read_text())
        self.assertEqual(report, json.loads(result.stdout))
        self.assertEqual(report['baseModule'],
                         {'minimumBytes': 100000000, 'maximumBytes': 200000000})
        self.assertEqual(report['initialInstallation'],
                         {'minimumBytes': 150000000, 'maximumBytes': 300000000})
        self.assertEqual(report['inputs']['apkSet']['sha256'], MODULE.sha256(self.apks))
        self.assertEqual(report['inputs']['bundletool']['sha256'], MODULE.sha256(self.jar))
        self.assertNotEqual(report['initialInstallation']['maximumBytes'], self.apks.stat().st_size)
        runs = report['runs']
        self.assertEqual([run['exitCode'] for run in runs], [0, 0, 0])
        self.assertEqual(runs[1]['stdout'], 'MIN,MAX\n100000000,200000000\n')
        commands = [json.loads(line) for line in self.log.read_text().splitlines()]
        prefix = ['-jar', str(self.jar)]
        self.assertEqual(commands, [prefix + ['version'],
            prefix + ['get-size', 'total', '--apks=' + str(self.apks), '--modules=base'],
            prefix + ['get-size', 'total', '--apks=' + str(self.apks)]])
        scope = report['scope']
        for field in ('releaseAccepted', 'playConsoleAccepted',
                      'allSupportedDevicesVerified', 'signaturesVerified', 'deviceFilterApplied'):
            self.assertIs(scope[field], False)
        self.assertEqual(scope['aabSourceBinding'], 'not_verified')
        self.assertEqual(scope['apkSetDeviceCoverage'], 'not_verified')

    def test_device_filter_is_applied_to_both_measurements_and_hash_bound(self):
        result = self.invoke(extra=('--device-spec', str(self.device)))
        self.assertEqual(result.returncode, 0, result.stderr)
        report = json.loads(self.output.read_text())
        self.assertEqual(report['inputs']['deviceSpec']['sha256'], MODULE.sha256(self.device))
        self.assertTrue(report['scope']['deviceFilterApplied'])
        self.assertFalse(report['scope']['allSupportedDevicesVerified'])
        self.assertEqual(report['scope']['configurationScope'], 'supplied device specification')
        for run in report['runs'][1:]:
            self.assertIn('--device-spec=' + str(self.device), run['command'])

    def test_malformed_empty_nonfinite_negative_and_reversed_results_are_rejected(self):
        invalid = ['', 'MIN,MAX\n', 'MIN,MAX\n1,2\n3,4\n', 'MIN,MAX\n\n',
                   'MIN,MAX\nNaN,2\n', 'MIN,MAX\n1,Infinity\n',
                   'MIN,MAX\n-1,2\n', 'MIN,MAX\n2,1\n', 'MIN,MAX\n0,0\n',
                   'MIN,MAX\n1.5,2\n', 'MIN,MAX\n1e4,20000\n',
                   'MIN,MAX\n1,2,3\n', 'MAX,MIN\n1,2\n',
                   'warning\nMIN,MAX\n1,2\n', 'MIN,MAX\n1,"2\n',
                   'MIN,MAX\n1,9223372036854775808\n']
        for raw in invalid:
            with self.subTest(raw=raw), self.assertRaises(MODULE.MeasurementError):
                MODULE.parse_size_csv(raw)
        self.assertEqual(MODULE.parse_size_csv('MIN,MAX\r\n1,2\r\n'),
                         {'minimumBytes': 1, 'maximumBytes': 2})

    def test_size_process_failure_does_not_create_success_evidence(self):
        result = self.invoke(environment={'SIZE_TEST_FAIL': '1'})
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('exit 47', result.stderr)
        self.assertFalse(self.output.exists())

    def test_invalid_cli_measurement_never_writes_a_report(self):
        for environment in ({'SIZE_TEST_BASE': ''}, {'SIZE_TEST_BASE': 'MIN,MAX\nNaN,2'},
                            {'SIZE_TEST_INSTALL': 'MIN,MAX\n1,2'}):
            with self.subTest(environment=environment):
                result = self.invoke(environment=environment)
                self.assertNotEqual(result.returncode, 0)
                self.assertFalse(self.output.exists())

    def test_mutated_apks_jar_or_device_spec_is_detected_before_writing(self):
        for filename in ('apks', 'jar', 'device'):
            with self.subTest(filename=filename):
                other = type(self)('runTest')
                try:
                    other.setUp()
                    result = other.invoke(extra=('--device-spec', str(other.device)),
                                          environment={'SIZE_TEST_CHANGE': str(getattr(other, filename))})
                    self.assertNotEqual(result.returncode, 0)
                    self.assertIn('input changed', result.stderr)
                    self.assertFalse(other.output.exists())
                finally:
                    other.doCleanups()

    def test_existing_input_output_and_symlink_are_never_overwritten(self):
        for destination in (self.apks, self.jar, self.device):
            with self.subTest(destination=destination):
                before = destination.read_bytes()
                result = self.invoke(extra=('--output-json', str(destination)))
                self.assertNotEqual(result.returncode, 0)
                self.assertEqual(destination.read_bytes(), before)
                self.assertFalse(self.log.exists())
        self.output.symlink_to(self.apks)
        before = self.apks.read_bytes()
        result = self.invoke()
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(self.apks.read_bytes(), before)
        self.assertFalse(self.log.exists())

    def test_invalid_device_spec_is_rejected_before_java(self):
        for content in ('{}', '[]', 'not json', '{"sdkVersion":NaN}',
                        '{"sdkVersion":36,"sdkVersion":35}'):
            with self.subTest(content=content):
                self.device.write_text(content)
                result = self.invoke(extra=('--device-spec', str(self.device)))
                self.assertNotEqual(result.returncode, 0)
                self.assertFalse(self.log.exists())
                self.assertFalse(self.output.exists())

    def test_bad_zip_unsafe_archive_and_missing_payload_are_rejected(self):
        for entries in ({'toc.pb': b'fixture'},
                        {'toc.pb': b'fixture', '../outside.apk': b'fixture'},
                        {'toc.pb': b'', 'base.apk': b'fixture'}):
            with self.subTest(entries=entries):
                with zipfile.ZipFile(self.apks, 'w') as archive:
                    for name, value in entries.items():
                        archive.writestr(name, value)
                result = self.invoke()
                self.assertNotEqual(result.returncode, 0)
                self.assertFalse(self.log.exists())
                self.assertFalse(self.output.exists())
        self.apks.write_bytes(b'not a zip')
        result = self.invoke()
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse(self.output.exists())

    def test_timeout_remains_a_failed_measurement(self):
        with mock.patch.object(MODULE.subprocess, 'run',
                               side_effect=subprocess.TimeoutExpired(['fixture'], 600)):
            with self.assertRaisesRegex(MODULE.MeasurementError, 'timed out'):
                MODULE.command_result(['fixture'], 'download measurement')


if __name__ == '__main__':
    unittest.main()
