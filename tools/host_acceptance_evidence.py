#!/usr/bin/env python3
"""Cross-check original host evidence and assemble the common provider record.

The three reviews consume the completed jobs' original files. They do not rerun
the product tests, invent a device result, or accept an unfinished provider run.
"""
from __future__ import annotations

from datetime import datetime, timezone
import json
from pathlib import Path
import re
import shutil
import subprocess
import zipfile

import verify_dual_platform_provenance as gate

GROUPS = ('controls', 'core-memory', 'world', 'racing')
BACKUP_STEPS = {'apk-identity', 'fictional-profile', 'saf-export', 'export-archive',
                'changed-setting', 'saf-review', 'process-closed', 'restore-and-preservation'}
NATIVE_SCENES = {'run', 'quiz', 'memory', 'chess', 'kart', 'cards', 'world', 'stars'}


def write_json(path: Path, value: object) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(value, indent=2, ensure_ascii=False) + '\n', encoding='utf-8')


def engine_identity(executable: Path, policy: dict) -> dict:
    observed = subprocess.check_output([str(executable), '--version'], text=True).strip()
    expected = policy['engine']['version']
    digest = gate.file_sha256(executable)
    gate.require((observed == expected or observed.startswith(expected + '.'))
                 and digest == policy['engine']['binary_sha256'],
                 'Actual engine differs from the reviewed version or binary')
    return {'engine_version': expected, 'observed_engine_version': observed,
            'engine_binary_sha256': digest}


def proof_file(root: Path, relative: str) -> Path:
    path = gate.contained_file(root, relative)
    gate.require(path.stat().st_size > 0, 'Empty original evidence: ' + relative)
    return path


def review_source(source: dict, roots: dict[str, Path]) -> dict:
    intelligence = roots['intelligence-tests']
    gate.require(gate.read_json(proof_file(intelligence, 'source/source.json')) == source,
                 'The executed source snapshot differs from the final complete checkout')
    manifest = json.loads(proof_file(intelligence, 'source/source-files.json').read_text())
    gate.require(isinstance(manifest, list) and bool(manifest)
                 and gate.object_sha256(manifest) == source['files_sha256'],
                 'Executed source inventory differs')
    reports = []
    for key, names in {
        'intelligence-tests': ('HOST-PACKAGING-CONTRACTS.txt', 'FLUTTER-ANALYSIS.txt',
                               'FLUTTER-FOCUSED-TESTS.txt'),
        'flutter-full': ('FLUTTER-ANALYSIS.txt', 'FLUTTER-CORE-TESTS.txt'),
        'native-contracts': ('NATIVE-SPEECH-DIALOG-TESTS.txt',),
    }.items():
        for name in names:
            path = proof_file(roots[key], name)
            reports.append({'job': key, 'path': name, 'sha256': gate.file_sha256(path)})
    contracts = proof_file(roots['native-contracts'], 'NATIVE-SPEECH-DIALOG-TESTS.txt').read_text()
    method = 'test_real_saf_bridge_compiles_against_android_api'
    expected = (method + ' (scripts.tests.test_local_backup_transaction.'
                'LocalBackupAndroidCompileTest.' + method + ') ... ok')
    lines = [line.strip() for line in contracts.splitlines() if line.strip()]
    gate.require([line for line in lines if line.startswith(method + ' ')] == [expected]
                 and len(lines) >= 3 and lines[-1] == 'OK'
                 and re.fullmatch(r'Ran [1-9][0-9]* tests? in [0-9]+(?:[.][0-9]+)?s', lines[-2]),
                 'Mandatory Android API36 compile is missing, failed, duplicated or skipped')
    return {'id': 'source-routes', 'status': 'passed', 'source': source, 'reports': reports}


def review_runtime(native: dict, run_id: str, roots: dict[str, Path]) -> dict:
    reviewed = []
    for group in GROUPS:
        root = roots['native-qa-' + group]
        gate.require(proof_file(root, 'QA-GODOT-COMMIT.txt').read_text().strip() == native['revision'],
                     'Native evidence belongs to another source: ' + group)
        gate.require(proof_file(root, 'QA-ORIGINAL-RUN.txt').read_text().strip() == run_id,
                     'Native evidence was reused from another run: ' + group)
        inventory = []
        names = set()
        for line in proof_file(root, 'QA-SHA256SUMS.txt').read_text().splitlines():
            match = re.fullmatch(r'([0-9a-f]{64})  (.+)', line)
            gate.require(match is not None, 'Malformed native checksum entry: ' + group)
            relative = Path(match[2]).as_posix()
            gate.require(relative not in names, 'Duplicate native checksum entry: ' + relative)
            names.add(relative)
            path = gate.contained_file(root, relative)
            gate.require(gate.file_sha256(path) == match[1], 'Changed native evidence: ' + relative)
            inventory.append({'path': relative, 'sha256': match[1]})
        gate.require(bool(inventory), 'Native checksum inventory is empty: ' + group)
        reviewed.append({'group': group, 'inventory': inventory})
    racing = roots['native-qa-racing']
    markers = {'GODOT-kart-catalog-20.txt': '[KartCatalogManifest] PASS tracks=20',
               'GODOT-production-menu.txt': '[KartProductionMenu] PASS',
               'GODOT-native-render.txt': '[NativeCandidateRender] PASS'}
    markers.update({'GODOT-reference-race-' + part + '.txt': '[ReferenceRuntime] PASS'
                    for part in ('legacy', 'apex_lagune', 'tiefenrausch')})
    for name, marker in markers.items():
        gate.require(marker in proof_file(racing, name).read_text(),
                     'Mandatory all20/menu/full-race evidence is absent: ' + name)
    return {'id': 'resources-runtime', 'status': 'passed', 'native_commit': native['revision'],
            'groups': reviewed}


def review_android(roots: dict[str, Path]) -> dict:
    root = roots['android-tour']
    reports = {name: gate.read_json(proof_file(root, relative)) for name, relative in {
        'backup': 'local-backup/backup-result.json', 'update': 'update/update-result.json',
        'parent_insight': 'parent-insight/parent-insight-result.json',
        'native_starts': 'NATIVE-GAME-STARTS.json',
    }.items()}
    gate.require(all(value.get('status') == 'PASS' for value in reports.values()),
                 'Original Android evidence is failed or incomplete')
    passed = {row.get('step') for row in reports['backup'].get('steps', []) if row.get('ok') is True}
    gate.require(BACKUP_STEPS <= passed and reports['update'].get('offline') is True,
                 'Actual offline update or backup roundtrip did not finish')
    gate.require(set(reports['native_starts'].get('required_scenes', {})) == NATIVE_SCENES,
                 'Mandatory native game starts are incomplete')
    markers = {'kart-catalog-20-apk-pck.txt': '[KartCatalogManifest] PASS tracks=20',
               'kart_track_selection_regression-apk-pck.txt': '[KartTrackSelection] PASS',
               'kart_start_hero_regression-apk-pck.txt': '[StartHero] PASS',
               'kart-production-vehicle-apk-pck.txt': '[ProductionKart] PASS:',
               'kart-fleet-apk-pck.txt': '[KartFleet] PASS:'}
    for name, marker in markers.items():
        gate.require(marker in proof_file(roots['apk'], name).read_text(),
                     'The actual APK PCK lacks mandatory runtime evidence: ' + name)
    return {'id': 'packaged-device', 'status': 'passed', 'reports': reports,
            'limits': 'Actual Android emulator evidence; no physical ARM64 performance claim.'}


def extract_packaged_pck(apk: Path, native: dict, output: Path, host_commit: str) -> dict:
    gate.require(not output.exists(), 'Embedded PCK output must be new')
    with zipfile.ZipFile(apk) as archive:
        for name in ('assets/lumo_game.pck', 'assets/lumo_game_source.json'):
            gate.require(archive.namelist().count(name) == 1, 'Missing or duplicate packaged native member: ' + name)
        gate.require(archive.getinfo('assets/lumo_game_source.json').file_size <= 1024 * 1024,
                     'Packaged native metadata is unexpectedly large')
        embedded = json.loads(archive.read('assets/lumo_game_source.json'))
        with archive.open('assets/lumo_game.pck') as source, output.open('xb') as target:
            shutil.copyfileobj(source, target)
    digest = gate.file_sha256(output)
    gate.require(embedded.get('revision') == native['revision'] and embedded.get('engine') == native['engine']
                 and embedded.get('pck_sha256') == digest and embedded.get('bytes') == output.stat().st_size,
                 'PCK bytes or packaged native source differ from the exact pin')
    with output.open('rb') as packed:
        gate.require(packed.read(4) == b'GDPC', 'Embedded native payload is not a Godot PCK')
    return {'kind': 'pck', 'bytes': output.stat().st_size, 'sha256': digest,
            'source_commit': host_commit, 'native_source_commit': native['revision']}


def preserve_reports(roots: dict[str, Path], output: Path) -> list[dict]:
    """Keep original logs, reports and images once, without duplicating APK ZIPs."""
    manifest = []
    for key, root in sorted(roots.items()):
        gate.require(root.is_dir() and not root.is_symlink(), 'Missing original proof directory: ' + key)
        for path in sorted(root.rglob('*')):
            gate.require(not path.is_symlink(), 'Original evidence contains a symlink')
            if not path.is_file() or path.suffix.lower() in {'.apk', '.pck', '.zip'}:
                continue
            relative = Path('original-reports') / key / path.relative_to(root)
            destination = output / relative
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(path, destination)
            manifest.append({'path': relative.as_posix(), 'bytes': destination.stat().st_size,
                             'sha256': gate.file_sha256(destination)})
    return manifest


def assemble(root: Path, output: Path, policy: dict, plan: dict, source: dict, inventory: list,
             environment: dict, selected: dict, roots: dict[str, Path],
             release: Path, original_metadata: dict) -> dict:
    gate.require(not output.exists(), 'Proof output must be a new directory')
    expected_ids = [row['id'] for row in policy['required_checks']]
    gate.require(len(plan['checks']) == len(expected_ids)
                 and {row['id'] for row in plan['checks']} == set(expected_ids)
                 and set(selected) == set(expected_ids), 'Job plan differs from required checks')
    native = gate.read_json(root / 'config/godot-source.json')
    gate.require(native['revision'] not in policy.get('rejected_native_revisions', []),
                 'Rejected historical native revision cannot produce an acceptance record')
    reviews = {'schema': 'lumo.host-final-evidence-reviews/v1', 'source': source,
               'native_commit': native['revision'], 'status': 'passed',
               'reviews': [review_source(source, roots), review_runtime(native, str(environment['run_id']), roots),
                           review_android(roots)],
               'limits': 'Cross-checks of original completed jobs; final live provider verification remains required.'}
    order = gate.read_json(root / 'config/intelligence-2-0-apk-request.json')
    version = order.get('version', '')
    gate.require(re.fullmatch(r'[0-9]+\.[0-9]+\.[0-9]+\+[1-9][0-9]*', version) is not None,
                 'Host version order is invalid')
    apk_name = 'Lumo-Lernen-Test-' + version.replace('+', '-') + '.apk'
    apk_source = proof_file(release, apk_name)
    provenance_path = proof_file(release, 'BUILD-PROVENANCE.json')
    provenance = gate.read_json(provenance_path)
    expected = {'flutter_source_commit': source['commit'], 'sha256': gate.file_sha256(apk_source),
                'bytes': apk_source.stat().st_size, 'tracked_source_clean': True,
                'versionName': version.split('+')[0], 'versionCode': int(version.split('+')[1]),
                'package': 'dev.ullmann.lumo.lumo_lernen.coachpreview', 'abis': ['arm64-v8a'],
                'signingCertificateSha256': policy['expected_signing_certificate_sha256']}
    gate.require(all(provenance.get(key) == value for key, value in expected.items())
                 and provenance.get('godot', {}).get('revision') == native['revision'],
                 'APK provenance differs from this source, version, native pin or actual artifact')
    output.mkdir(parents=True)
    write_json(output / 'source-files.json', inventory)
    write_json(output / 'evidence/final-reviews.json', reviews)
    write_json(output / 'evidence/original-artifacts.json', original_metadata)
    reports = preserve_reports(roots, output)
    write_json(output / 'evidence/original-report-manifest.json', reports)
    validations = []
    for check in plan['checks']:
        evidence = output / 'evidence' / (check['id'] + '.json')
        write_json(evidence, {'id': check['id'], 'source': source, 'status': 'passed',
                             'executed_jobs': selected[check['id']],
                             'original_artifacts_sha256': gate.file_sha256(output / 'evidence/original-artifacts.json'),
                             'original_report_manifest_sha256': gate.object_sha256(reports),
                             'final_reviews_sha256': gate.file_sha256(output / 'evidence/final-reviews.json')})
        validations.append({'id': check['id'], 'status': 'passed', 'executed': True, 'return_code': 0,
                            'evidence': evidence.relative_to(output).as_posix(),
                            'evidence_sha256': gate.file_sha256(evidence)})
    artifacts = output / 'artifacts'
    artifacts.mkdir()
    apk = artifacts / apk_name
    shutil.copyfile(apk_source, apk)
    pck = artifacts / 'lumo_game.pck'
    pck_record = extract_packaged_pck(apk, native, pck, source['commit'])
    pck_record['path'] = pck.relative_to(output).as_posix()
    host_provenance = output / 'host/BUILD-PROVENANCE.json'
    host_provenance.parent.mkdir()
    shutil.copyfile(provenance_path, host_provenance)
    supplementary = list(reports)
    for relative in ('evidence/final-reviews.json', 'evidence/original-artifacts.json',
                     'evidence/original-report-manifest.json', 'host/BUILD-PROVENANCE.json'):
        path = output / relative
        supplementary.append({'path': relative, 'bytes': path.stat().st_size, 'sha256': gate.file_sha256(path)})
    record = {'schema': gate.PROVENANCE_SCHEMA, 'source': source, 'source_manifest': 'source-files.json',
              'environment': {**environment, 'fresh_checkout': True, 'fresh_import': True,
                              'finished_at': datetime.now(timezone.utc).isoformat()},
              'validation': {'plan_sha256': gate.object_sha256(policy), 'status': 'passed', 'checks': validations},
              'artifacts': [{'kind': 'apk', 'path': apk.relative_to(output).as_posix(),
                             'bytes': apk.stat().st_size, 'sha256': gate.file_sha256(apk),
                             'source_commit': source['commit'],
                             'signing_certificate_sha256': policy['expected_signing_certificate_sha256']}, pck_record],
              'host_binding': {'path': 'host/BUILD-PROVENANCE.json', 'sha256': gate.file_sha256(host_provenance)},
              'supplementary_evidence': supplementary,
              'limits': 'Original provider proof, not completed dual-platform release or physical-device acceptance.'}
    gate.validate_record(record, output, policy, environment['provider'])
    write_json(output / 'provenance.json', record)
    return record
