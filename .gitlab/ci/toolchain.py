#!/usr/bin/env python3
"""Provider-independent setup for the existing, pinned host toolchain."""
from __future__ import annotations

import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tarfile
import time
from urllib.parse import urlsplit
from urllib.request import urlopen
import zipfile

GRADLE_PROPERTIES = (
    'org.gradle.jvmargs=-Xmx4G -XX:MaxMetaspaceSize=1G '
    '-XX:ReservedCodeCacheSize=256m -XX:+HeapDumpOnOutOfMemoryError\n'
    'org.gradle.workers.max=2\n')


def configure_gradle_resources(root: Path, env: dict, proof: Path) -> Path:
    """Bound this APK job without editing the Flutter-generated Android host."""
    home = root / '.ci-tools/gradle-user-home'
    if home.is_symlink() or not home.resolve().is_relative_to(root.resolve()):
        raise RuntimeError('Gradle user home must remain inside this CI checkout')
    home.mkdir(parents=True, exist_ok=True)
    properties = home / 'gradle.properties'
    if properties.is_symlink() or (properties.exists() and properties.read_text() != GRADLE_PROPERTIES):
        raise RuntimeError('Refusing to replace different existing CI Gradle properties')
    properties.write_text(GRADLE_PROPERTIES)
    env['GRADLE_USER_HOME'] = str(home.resolve())
    proof.mkdir(parents=True, exist_ok=True)
    (proof / 'GRADLE-RESOURCES.json').write_text(json.dumps({
        'scope': 'CI-only Gradle user properties; product Android sources unchanged',
        'gradle_user_home': env['GRADLE_USER_HOME'],
        'properties_sha256': hashlib.sha256(properties.read_bytes()).hexdigest(),
        'properties': GRADLE_PROPERTIES, 'configured_heap_gib': 4,
        'configured_metaspace_gib': 1, 'configured_code_cache_mib': 256,
        'configured_workers_max': 2,
        'note': 'Configured limits; actual Gradle execution is a separate check.'}, indent=2) + '\n')
    return home


def run(*command: str, env: dict, **kwargs) -> subprocess.CompletedProcess:
    return subprocess.run(command, env=env, check=True, text=True, **kwargs)


def public_download(url: str, target: Path, sha256: str | None = None) -> dict:
    parsed = urlsplit(url)
    if parsed.scheme != 'https' or parsed.hostname not in ('storage.googleapis.com', 'dl.google.com'):
        raise RuntimeError('Unreviewed toolchain download origin')
    target.parent.mkdir(parents=True, exist_ok=True)
    with urlopen(url, timeout=120) as response, target.open('wb') as stream:
        shutil.copyfileobj(response, stream, 1024 * 1024)
    with target.open('rb') as stream:
        actual = hashlib.file_digest(stream, 'sha256').hexdigest()
    if sha256 is not None and actual != sha256:
        raise RuntimeError('Official toolchain download checksum mismatch')
    return {'url': url, 'bytes': target.stat().st_size, 'sha256': actual,
            'expected_sha256': sha256}


def append_path(env: dict, path: Path) -> None:
    env['PATH'] = str(path) + os.pathsep + env['PATH']


def setup_java(env: dict, proof: Path) -> None:
    result = run('java', '-XshowSettings:properties', '-version', env=env,
                 stdout=subprocess.PIPE, stderr=subprocess.STDOUT).stdout
    if not re.search(r'java\.version\s*=\s*17[.]', result) or 'Eclipse Adoptium' not in result:
        raise RuntimeError('The reviewed Eclipse Temurin Java 17 toolchain is required')
    run('javac', '-version', env=env)
    (proof / 'JAVA.txt').write_text(result)


def setup_flutter(root: Path, env: dict, proof: Path) -> None:
    directory = root / '.ci-tools/flutter'
    metadata_file = root / '.ci-tools/flutter-releases-linux.json'
    public_download('https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json', metadata_file)
    metadata = json.loads(metadata_file.read_text())
    matches = [row for row in metadata['releases']
               if row.get('version') == '3.44.9' and row.get('channel') == 'stable'
               and row.get('dart_sdk_arch', 'x64') == 'x64']
    if len(matches) != 1:
        raise RuntimeError('Official Flutter metadata does not identify exactly 3.44.9 stable x64')
    row = matches[0]
    if metadata.get('base_url') != 'https://storage.googleapis.com/flutter_infra_release/releases':
        raise RuntimeError('Unexpected official Flutter archive origin')
    if not re.fullmatch(r'[0-9a-f]{64}', row.get('sha256', '')):
        raise RuntimeError('Official Flutter archive lacks its SHA-256')
    archive = root / '.ci-tools/flutter-sdk.tar.xz'
    record = public_download(metadata['base_url'] + '/' + row['archive'], archive, row['sha256'])
    with tarfile.open(archive) as bundle:
        # Python 3.12's data filter rejects paths and links escaping the SDK root.
        bundle.extractall(root / '.ci-tools', filter='data')
    archive.unlink()
    append_path(env, directory / 'bin')
    env['FLUTTER_ROOT'] = str(directory)
    run('git', 'config', '--global', '--add', 'safe.directory', str(directory), env=env)
    version = json.loads(run('flutter', '--version', '--machine', env=env, stdout=subprocess.PIPE).stdout)
    if version.get('frameworkVersion') != '3.44.9' or version.get('channel') != 'stable':
        raise RuntimeError('Installed Flutter does not match the required exact version/channel')
    run('flutter', 'config', '--no-analytics', env=env)
    (proof / 'FLUTTER.json').write_text(json.dumps({'download': record, 'version': version}, indent=2) + '\n')


def setup_android(root: Path, env: dict, proof: Path, *, tour: bool = False) -> None:
    sdk = root / '.ci-tools/android-sdk'
    commandline_id = '14742923' if tour else '12266719'
    commandline_version = '20.0' if tour else '16.0'
    sdk.mkdir(parents=True, exist_ok=True)
    archive = root / '.ci-tools/android-commandline-tools.zip'
    record = public_download(
        f'https://dl.google.com/android/repository/commandlinetools-linux-{commandline_id}_latest.zip', archive)
    run('unzip', '-q', str(archive), '-d', str(sdk / 'cmdline-tools'), env=env)
    archive.unlink()
    (sdk / 'cmdline-tools/cmdline-tools').rename(sdk / 'cmdline-tools/latest')
    properties = (sdk / 'cmdline-tools/latest/source.properties').read_text()
    if not re.search(r'^Pkg\.Revision\s*=\s*' + re.escape(commandline_version) + r'\s*$', properties, re.M):
        raise RuntimeError('Installed Android command-line tools differ from the original action version')
    for executable in (sdk / 'cmdline-tools/latest/bin').iterdir():
        if executable.is_file():
            executable.chmod(executable.stat().st_mode | 0o111)
    env['ANDROID_HOME'] = env['ANDROID_SDK_ROOT'] = str(sdk)
    append_path(env, sdk / 'cmdline-tools/latest/bin')
    append_path(env, sdk / 'platform-tools')
    # Same explicit license acceptance as the original setup-android action.
    run('sdkmanager', '--licenses', env=env, input='y\n' * 100)
    packages = ['platform-tools', 'platforms;android-36', 'build-tools;36.0.0']
    if tour:
        packages += ['platforms;android-35', 'build-tools;37.0.0',
                     'system-images;android-35;google_apis;x86_64']
    run('sdkmanager', '--install', *packages, env=env, input='y\n' * 100)
    (proof / 'ANDROID-SDK.json').write_text(json.dumps({
        'download': record, 'commandline_version': commandline_version,
        'packages': packages, 'source_properties': properties}, indent=2) + '\n')


def require_kvm() -> None:
    device = Path('/dev/kvm')
    if not device.exists() or not os.access(device, os.R_OK | os.W_OK):
        raise RuntimeError('Mandatory Android tour blocked: usable /dev/kvm is absent; no test was skipped or accepted')


def start_emulator(root: Path, env: dict, proof: Path) -> subprocess.Popen:
    require_kvm()
    setup_android(root, env, proof, tour=True)
    sdk = Path(env['ANDROID_SDK_ROOT'])
    archive = root / '.ci-tools/emulator-14472402.zip'
    record = public_download('https://dl.google.com/android/repository/emulator-linux_x64-14472402.zip', archive)
    # Preserve the official archive's executable modes and library symlinks,
    # as the original action's unzip command does.
    run('unzip', '-q', str(archive), '-d', str(sdk), env=env)
    archive.unlink()
    emulator = sdk / 'emulator/emulator'
    emulator.chmod(emulator.stat().st_mode | 0o111)
    append_path(env, sdk / 'emulator')
    version = run(str(emulator), '-version', env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT).stdout
    if '14472402' not in version:
        raise RuntimeError('The emulator does not match the exact existing build14472402')
    acceleration = run(str(emulator), '-accel-check', env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT).stdout
    if 'KVM' not in acceleration or 'usable' not in acceleration:
        raise RuntimeError('Actual KVM acceleration check did not pass')
    env['ANDROID_AVD_HOME'] = str(root / '.ci-tools/avd')
    Path(env['ANDROID_AVD_HOME']).mkdir(parents=True, exist_ok=True)
    run('avdmanager', 'create', 'avd', '--force', '-n', 'test', '--package',
        'system-images;android-35;google_apis;x86_64', '--device', 'pixel_5', env=env, input='no\n')
    config = Path(env['ANDROID_AVD_HOME']) / 'test.avd/config.ini'
    with config.open('a') as stream:
        stream.write('\nhw.cpu.ncore=2\nhw.ramSize=4096M\n')
    (proof / 'EMULATOR.json').write_text(json.dumps({
        'download': record, 'version': version, 'acceleration': acceleration,
        'api_level': 35, 'target': 'google_apis', 'arch': 'x86_64',
        'profile': 'pixel_5', 'ram': '4096M'}, indent=2) + '\n')
    log = (root / 'tour/emulator.log').open('w')
    process = subprocess.Popen([str(emulator), '-port', '5554', '-avd', 'test',
        '-no-window', '-accel', 'on', '-gpu', 'host', '-no-snapshot', '-noaudio',
        '-no-boot-anim', '-camera-back', 'none', '-camera-front', 'none'],
        env=env, stdout=log, stderr=subprocess.STDOUT)
    log.close()
    deadline = time.monotonic() + 600
    try:
        while time.monotonic() < deadline:
            if process.poll() is not None:
                raise RuntimeError('Android emulator exited before actual boot completion')
            result = subprocess.run(['adb', '-s', 'emulator-5554', 'shell', 'getprop', 'sys.boot_completed'],
                                    env=env, text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=15)
            if result.returncode == 0 and result.stdout.strip() == '1':
                break
            time.sleep(2)
        else:
            raise RuntimeError('Android emulator did not complete boot within the original600-second limit')
        run('adb', '-s', 'emulator-5554', 'shell', 'input', 'keyevent', '82', env=env)
        for setting in ('window_animation_scale', 'transition_animation_scale', 'animator_duration_scale'):
            run('adb', '-s', 'emulator-5554', 'shell', 'settings', 'put', 'global', setting, '0.0', env=env)
        return process
    except BaseException:
        process.terminate()
        process.wait(timeout=15)
        raise
