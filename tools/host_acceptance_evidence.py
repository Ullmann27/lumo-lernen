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


def validate_plan(policy: dict, plan: dict) -> None:
    gate.require(plan.get("schema") == "game.github-proof-plan/v1", "Invalid job proof plan")
    checks = plan.get("checks")
    gate.require(isinstance(checks, list) and bool(checks), "Mandatory check producer plan is empty")
    names = [check.get("id") for check in checks if isinstance(check, dict)]
    gate.require(len(names) == len(checks) and all(isinstance(name, str) and gate.CHECK_ID.fullmatch(name) for name in names),
                 "Invalid check producer ID")
    gate.require(len(names) == len(set(names)), "Duplicate check producer IDs")
    required = {check["id"] for check in policy["required_checks"]}
    missing, unexpected = sorted(required - set(names)), sorted(set(names) - required)
    gate.require(not missing and not unexpected,
                 "Mandatory check producers are incomplete; missing: " + (", ".join(missing) or "none")
                 + "; unexpected: " + (", ".join(unexpected) or "none")
                 + ". No executed check or release acceptance is inferred from other job logs.")
    for check in checks:
        for field in ("jobs", "artifacts"):
            values = check.get(field)
            gate.require(isinstance(values, list) and bool(values)
                         and all(isinstance(value, str) and value.strip() for value in values)
                         and len(values) == len(set(values)), "Incomplete producer " + field + ": " + check["id"])



def verify_engine(engine: Path, expected: dict) -> tuple[str, str]:
    version = subprocess.check_output([str(engine), "--version"], text=True).strip()
    pinned = expected["version"]
    version_matches = version == pinned or (re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", pinned) is not None
                                            and version.startswith(pinned + "."))
    digest = gate.file_sha256(engine)
    gate.require(version_matches and digest == expected["binary_sha256"],
                 "Actual engine differs from the reviewed version or binary")
    return version, digest



def engine_identity(executable: Path, policy: dict) -> dict:
    observed, digest = verify_engine(executable, policy['engine'])
    return {'engine_version': policy['engine']['version'], 'observed_engine_version': observed,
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
    markers = {'GODOT-kart-catalog-20.txt': '[KartCatalogManifest] PASS tracks=22',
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
    markers = {'kart-catalog-20-apk-pck.txt': '[KartCatalogManifest] PASS tracks=22',
               'kart_track_selection_regression-apk-pck.txt': '[KartTrackSelection] PASS',
               'kart_start_hero_regression-apk-pck.txt': '[StartHero] PASS',
               'kart-production-vehicle-apk-pck.txt': '[ProductionKart] PASS:',
               'kart-fleet-apk-pck.txt': '[KartFleet] PASS:'}
    for name, marker in markers.items():
        gate.require(marker in proof_file(roots['apk'], name).read_text(),
                     'The actual APK PCK lacks mandatory runtime evidence: ' + name)
    return {'id': 'packaged-device', 'status': 'passed', 'reports': reports,
            'limits': 'Actual Android emulator evidence; no physical ARM64 performance claim.'}


def extract_packaged_pck(root: Path, apk: Path, provenance: dict, commit: str, target: Path) -> dict:
    """Extract only the PCK already embedded in this exact host ARM64 artifact."""
    gate.require(gate.HEX40.fullmatch(commit) is not None and provenance.get("flutter_source_commit") == commit,
                 "PCK input APK does not belong to the exact host commit")
    gate.require(provenance.get("sha256") == gate.file_sha256(apk)
                 and provenance.get("bytes") == apk.stat().st_size and provenance.get("abis") == ["arm64-v8a"],
                 "PCK input APK bytes or ARM64 identity differ")
    native = gate.read_json(root / "config/godot-source.json")
    gate.require(native.get("repository") == "https://github.com/Ullmann27/lumo-godot.git"
                 and gate.HEX40.fullmatch(str(native.get("revision", ""))) is not None,
                 "PCK input has no exact reviewed native source")
    gate.require(not target.exists(), "Refusing to replace an existing extracted PCK")
    with zipfile.ZipFile(apk) as package:
        names = package.namelist()
        gate.require(len(names) == len(set(names)) and "assets/lumo_game.pck" in names
                     and "assets/lumo_game_source.json" in names, "Missing or ambiguous embedded native resources")
        libraries = {name for name in names if name.startswith("lib/") and name.endswith(".so")}
        gate.require({name.split("/")[1] for name in libraries} == {"arm64-v8a"}
                     and {"lib/arm64-v8a/" + name for name in ("libflutter.so", "libapp.so", "libgodot_android.so")}.issubset(libraries),
                     "The actual PCK input APK is not the complete ARM64 host")
        gate.require(0 < package.getinfo("assets/lumo_game_source.json").file_size <= 1_000_000,
                     "Invalid embedded native source manifest size")
        packaged = json.loads(package.read("assets/lumo_game_source.json"))
        gate.require(isinstance(packaged, dict) and packaged == provenance.get("godot")
                     and all(packaged.get(key) == native.get(key) for key in ("repository", "revision", "engine")),
                     "Embedded native source differs from the source pin or original BUILD-PROVENANCE")
        info = package.getinfo("assets/lumo_game.pck")
        gate.require(type(packaged.get("bytes")) is int and 4 < info.file_size == packaged["bytes"] <= 2_000_000_000
                     and gate.HEX64.fullmatch(str(packaged.get("pck_sha256", ""))) is not None,
                     "Embedded PCK size or checksum declaration is invalid")
        target.parent.mkdir(parents=True, exist_ok=True)
        created = False
        try:
            with package.open(info) as incoming, target.open("xb") as output:
                created = True
                header = incoming.read(4)
                gate.require(header == b"GDPC", "Embedded payload is not a Godot PCK")
                output.write(header)
                shutil.copyfileobj(incoming, output, 1024 * 1024)
            digest = gate.file_sha256(target)
            gate.require(digest == packaged["pck_sha256"] and target.stat().st_size == info.file_size,
                         "Actual embedded PCK differs from its recorded bytes")
        except Exception:
            if created:
                target.unlink(missing_ok=True)
            raise
    # Host and native source identities remain distinct.
    return {"bytes": target.stat().st_size, "sha256": digest, "source_commit": commit,
            "native_source_commit": native["revision"], "embedded_in_apk_sha256": provenance["sha256"]}


def preserve_reports(roots: dict[str, Path], output: Path) -> list[dict]:
    """Keep original logs, reports and images once, without duplicating APK ZIPs."""
    manifest = []
    for key, root in sorted(roots.items()):
        gate.require(root.is_dir() and not root.is_symlink(), 'Missing original proof directory: ' + key)
        paths = sorted(root.rglob('*'))
        gate.require(all(not path.is_symlink() for path in paths), 'Original evidence contains a symlink')
        files = [path for path in paths if path.is_file() and path.suffix.lower() not in {'.apk', '.pck', '.zip'}]
        gate.require(sum(path.stat().st_size for path in files) <= 250_000_000,
                     'Original QA log/resource evidence exceeds 250 MB: ' + key)
        for path in files:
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
    validate_plan(policy, plan)
    expected_ids = [row['id'] for row in policy['required_checks']]
    gate.require(set(selected) == set(expected_ids), 'Job plan differs from required checks')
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
    pck_record = extract_packaged_pck(root, apk, provenance, source['commit'], pck)
    pck_record['kind'] = 'pck'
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
    limit = policy.get('proof_bundle_max_bytes', 1_900_000_000)
    gate.require(type(limit) is int and 0 < limit <= 1_900_000_000, 'Invalid reviewed proof bundle byte limit')
    sizes = {path.relative_to(output).as_posix(): path.stat().st_size
             for path in output.rglob('*') if path.is_file()}
    record['proof_storage'] = {'max_bytes': limit, 'payload_bytes': sum(sizes.values()), 'files': sizes,
                               'source_artifact_zips_duplicated': False}
    gate.require(sum(sizes.values()) + len(json.dumps(record, indent=2).encode()) + 100_000 <= limit,
                 'Complete proof exceeds the reviewed byte limit: ' + json.dumps(record['proof_storage'], sort_keys=True))
    write_json(output / 'provenance.json', record)
    return record
