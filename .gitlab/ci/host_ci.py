#!/usr/bin/env python3
"""Run the exact reviewed host contracts on GitLab without copying test logic.

Every original Bash/probe body comes from the immutable workflow blob below.
Only provider setup, artifact transport and the bounded checkout/build-path
adaptations are replaced. Successful GitHub caches are never reused here.
"""
from __future__ import annotations

import argparse
from datetime import datetime, timezone
import hashlib
import json
import os
from pathlib import Path
import re
import shlex
import shutil
import subprocess
import sys
import traceback
from zipfile import ZIP_DEFLATED, ZipFile

from source_identity import source_commit, verify_checkout

ROOT = Path(__file__).resolve().parents[2]
CONTRACT_PATH = Path(__file__).with_name('source-contract.json')
GROUPS = ('controls', 'core-memory', 'world', 'racing')
PRODUCER_JOBS = ('intelligence-tests', 'flutter-full', 'native-contracts', 'native-qa',
                 'apk', 'android-tour')
JOBS = (*PRODUCER_JOBS, 'publish')
GITHUB_JOBS = (*PRODUCER_JOBS, 'acceptance-proof')
NATIVE_CANONICAL_URL = 'https://github.com/Ullmann27/lumo-godot.git'
NATIVE_GITLAB_URL = 'https://gitlab.com/continuum-devicce-ai-group1/lumo-godot-import-20261130.git'

NATIVE_CANDIDATE_URL = 'https://gitlab.com/continuum-devicce-ai-group1/lumo-godot.git'


def read_contract() -> dict:
    return json.loads(CONTRACT_PATH.read_text())


def private_native_candidate_ref(contract: dict) -> str:
    ref = contract.get('native_candidate_ref')
    if not isinstance(ref, str) or not re.fullmatch(
            r'refs/heads/qa/[A-Za-z0-9][A-Za-z0-9_-]*', ref):
        raise RuntimeError('A named QA ref is required for the private Godot candidate')
    return ref


def validate_native_transport(contract: dict) -> str:
    mode = contract.get('native_transport_mode')
    if (contract.get('native_canonical_url') != NATIVE_CANONICAL_URL
            or contract.get('native_gitlab_mirror_url') != NATIVE_GITLAB_URL):
        raise RuntimeError('Unreviewed canonical native source or intended GitLab mirror')
    expected = {
        'github_public_bootstrap': (NATIVE_CANONICAL_URL, False),
        'gitlab_private_mirror': (NATIVE_GITLAB_URL, True),
        'gitlab_private_candidate': (NATIVE_CANDIDATE_URL, False),
    }
    if mode not in expected:
        raise RuntimeError('An explicit reviewed native transport mode is required')
    if mode == 'gitlab_private_candidate' and contract.get('native_project_id') != '88341388':
        raise RuntimeError('The private candidate requires the reviewed native project')
    url, migrated = expected[mode]
    if (contract.get('native_transport_url') != url
            or contract.get('native_repository_migration_complete') is not migrated):
        raise RuntimeError('Native transport URL or migration status contradicts its explicit mode')
    return mode


def public_native_git_environment(source: dict) -> dict:
    """Construct a token-free environment; never inherit CI credentials/config."""
    env = {'PATH': source['PATH'], 'LANG': 'C.UTF-8', 'LC_ALL': 'C.UTF-8',
           'GIT_CONFIG_NOSYSTEM': '1', 'GIT_CONFIG_GLOBAL': os.devnull,
           'GIT_TERMINAL_PROMPT': '0', 'GIT_ASKPASS': '/bin/false',
           'SSH_ASKPASS': '/bin/false'}
    settings = [('credential.helper', ''), ('http.extraHeader', ''),
                ('http.https://github.com/.extraHeader', ''),
                ('protocol.allow', 'never'), ('protocol.https.allow', 'always'),
                ('http.followRedirects', 'false'), ('credential.interactive', 'false')]
    env['GIT_CONFIG_COUNT'] = str(len(settings))
    for index, (key, value) in enumerate(settings):
        env[f'GIT_CONFIG_KEY_{index}'] = key
        env[f'GIT_CONFIG_VALUE_{index}'] = value
    return env


def git(*arguments: str, cwd: Path = ROOT, env: dict | None = None) -> str:
    return subprocess.check_output(['git', '--no-replace-objects', *arguments],
                                   cwd=cwd, env=env, text=True).strip()


def blob_digest(data: bytes) -> str:
    return hashlib.sha1(b'blob ' + str(len(data)).encode() + b'\0' + data).hexdigest()


def load_workflow(root: Path, contract: dict) -> dict:
    import yaml
    content = (root / contract['workflow_path']).read_bytes()
    if (blob_digest(content) != contract['workflow_blob']
            or hashlib.sha256(content).hexdigest() != contract['workflow_sha256']):
        raise RuntimeError('Host workflow changed; review and rebind the GitLab adapter before running it')
    workflow = yaml.safe_load(content)
    if (not isinstance(workflow, dict) or not isinstance(workflow.get('jobs'), dict)
            or tuple(workflow['jobs']) != GITHUB_JOBS):
        raise RuntimeError('The reviewed GitHub producer jobs and acceptance-proof collector are incomplete')
    dependencies = {
        'intelligence-tests': (),
        'flutter-full': ('intelligence-tests',),
        'native-contracts': ('intelligence-tests',),
        'native-qa': ('intelligence-tests',),
        'apk': ('intelligence-tests',),
        'android-tour': ('apk',),
        'acceptance-proof': PRODUCER_JOBS,
    }
    for name, required in dependencies.items():
        job = workflow['jobs'][name]
        if not isinstance(job, dict):
            raise RuntimeError('Invalid reviewed GitHub job definition: ' + name)
        needs = job.get('needs', [])
        if isinstance(needs, str):
            needs = [needs]
        if (not isinstance(needs, list) or any(not isinstance(item, str) for item in needs)
                or len(needs) != len(set(needs)) or set(needs) != set(required)):
            raise RuntimeError('The reviewed GitHub producer DAG changed: ' + name)
    return workflow


def verify_host_base(root: Path, contract: dict, env: dict | None = None) -> bool:
    base = contract['host_base_commit']
    if not re.fullmatch(r'[0-9a-f]{40}', base):
        raise RuntimeError('Invalid immutable host baseline')
    available = subprocess.run(['git', '-C', str(root), 'cat-file', '-e', base + '^{commit}'],
                               stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    if available.returncode:
        # A shallow canonical checkout may lack its reviewed parent. Retrieve
        # that exact original Git object from the leading public source only.
        transport = public_native_git_environment(dict(os.environ))
        subprocess.run(['git', '-C', str(root), 'fetch', '--no-tags', '--depth=1',
                        'https://github.com/Ullmann27/lumo-lernen.git', base],
                       env=transport, stdin=subprocess.DEVNULL, check=True)
    if git('rev-parse', base + '^{tree}', cwd=root) != contract.get('host_base_tree'):
        raise RuntimeError('Reviewed host baseline tree does not match its exact commit')
    changes = git('diff', '--name-only', base, 'HEAD', cwd=root).splitlines()
    unexpected = [path for path in changes if path != '.gitlab-ci.yml'
                  and not path.startswith('.gitlab/ci/')]
    if unexpected:
        if not env or not env.get('LUMO_SOURCE_COMMIT'):
            raise RuntimeError('Product tree differs from the exact imported host baseline: ' + ', '.join(unexpected))
        # A reviewed integration can advance the product beyond the historical
        # import. Require the existing exact canonical checkout receipt; never
        # relabel the integrated product as byte-identical to that old baseline.
        verify_checkout(root, env)
        return False
    return True


def verify_source_contract(root: Path, contract: dict, env: dict) -> dict:
    mode = validate_native_transport(contract)
    if env.get('CI_PROJECT_ID') != contract['host_project_id']:
        raise RuntimeError('Wrong GitLab project identity')
    source_identity = verify_checkout(root, env)
    head = source_identity['source_commit']
    baseline_matches = verify_host_base(root, contract, env)
    native = json.loads((root / 'config/godot-source.json').read_text())
    expected_native = {'repository': contract['native_canonical_url'],
                       'revision': contract['native_commit'], 'engine': '4.6.3'}
    if native != expected_native:
        raise RuntimeError('The GitLab port does not identify the exact reviewed native source')
    version = re.search(r'^version:\s*(\S+)\s*$', (root / 'pubspec.yaml').read_text(), re.M)
    intelligence = json.loads((root / 'config/intelligence-2-0-apk-request.json').read_text())
    test_request = json.loads((root / 'config/test-apk-request.json').read_text())
    if (not version or version[1] != contract['version']
            or intelligence.get('version') != contract['version']
            or intelligence.get('request') != contract['intelligence_request']
            or intelligence.get('godot_revision') != contract['native_commit']
            or intelligence.get('publish') is not False
            or test_request.get('version') != contract['version']
            or test_request.get('request') != contract['test_request']):
        raise RuntimeError('Version, request or disabled-publication identity changed')
    return {**source_identity, 'provider': 'gitlab', 'project_id': contract['host_project_id'],
            'project_path': contract['host_project_path'], 'pipeline_id': env['CI_PIPELINE_ID'],
            'pipeline_url': env['CI_PIPELINE_URL'], 'job_id': env['CI_JOB_ID'],
            'job_url': env['CI_JOB_URL'], 'commit': head, 'native_commit': native['revision'],
            'native_transport_url': contract['native_transport_url'],
            'native_transport_mode': mode,
            'native_repository_migration_complete': contract['native_repository_migration_complete'],
            'native_gitlab_mirror_url': contract['native_gitlab_mirror_url'],
            'native_canonical_url': native['repository'], 'native_tree': contract['native_tree'],
            'host_base_commit': contract['host_base_commit'], 'product_tree_matches_host_base': baseline_matches,
            'workflow_blob': contract['workflow_blob'], 'version': contract['version'],
            'public_release_created': False}


def job_key(job: str, group: str = '') -> str:
    if job == 'native-qa':
        if group not in GROUPS:
            raise RuntimeError('Unknown required native QA group')
        return 'native-qa-' + group
    if job not in JOBS:
        raise RuntimeError('Unknown host job')
    return job


def environment(root: Path, contract: dict, job: str, group: str) -> dict:
    mode = validate_native_transport(contract)
    env = dict(os.environ)
    state = root / '.ci-state' / job_key(job, group)
    state.mkdir(parents=True, exist_ok=True)
    temporary = root / '.ci-tools/tmp' / env['CI_JOB_ID']
    temporary.mkdir(parents=True, exist_ok=True)
    env.update({'CI': 'true', 'RUNNER_TEMP': str(temporary), 'RUNNER_OS': 'Linux',
                'RUNNER_ARCH': 'X64', 'GITHUB_WORKSPACE': str(root),
                'GITHUB_SHA': source_commit(env), 'GITHUB_RUN_ID': env['CI_PIPELINE_ID'],
                'GITHUB_REPOSITORY': contract['host_project_path'],
                'GITHUB_STEP_SUMMARY': str(state / 'SUMMARY.md'),
                'GITHUB_ENV': str(state / 'environment'), 'GITHUB_PATH': str(state / 'path'),
                'GITHUB_OUTPUT': str(state / 'outputs'),
                'FLUTTER_SUPPRESS_ANALYTICS': 'true', 'GIT_TERMINAL_PROMPT': '0',
                'QA_GROUP': group, 'ImageOS': '', 'ImageVersion': ''})
    # These are explicit legacy variable aliases, not a claimed GitHub run.
    for name in ('GITHUB_ENV', 'GITHUB_PATH', 'GITHUB_OUTPUT', 'GITHUB_STEP_SUMMARY'):
        Path(env[name]).touch()
    env['PATH'] = str(root / '.ci-tools/python/bin') + os.pathsep + env['PATH']
    if mode in ('gitlab_private_mirror', 'gitlab_private_candidate'):
        env.pop('LUMO_PRIVATE_NATIVE_CANDIDATE', None)
        if mode == 'gitlab_private_candidate':
            env['LUMO_PRIVATE_NATIVE_CANDIDATE'] = '1'
        helper = root / '.gitlab/ci/git_credential.py'
        # Only this exact canonical native URL is redirected. Credentials are
        # confined to the existing exact-path GitLab credential helper.
        env.update({'GIT_CONFIG_COUNT': '5',
            'GIT_CONFIG_KEY_0': 'url.' + contract['native_transport_url'] + '.insteadOf',
            'GIT_CONFIG_VALUE_0': contract['native_canonical_url'],
            'GIT_CONFIG_KEY_1': 'credential.helper', 'GIT_CONFIG_VALUE_1': '',
            'GIT_CONFIG_KEY_2': 'credential.helper',
            'GIT_CONFIG_VALUE_2': '!python3 ' + shlex.quote(str(helper)),
            'GIT_CONFIG_KEY_3': 'credential.https://gitlab.com.useHttpPath',
            'GIT_CONFIG_VALUE_3': 'true',
            'GIT_CONFIG_KEY_4': 'http.followRedirects', 'GIT_CONFIG_VALUE_4': 'false'})
    # Bootstrap checkout constructs a separate allowlisted, token-free Git
    # environment. The job itself retains its same-project artifact token.
    env.pop('GH_TOKEN', None)
    return env


def native_checkout(root: Path, contract: dict, env: dict, destination: str) -> None:
    if destination != 'build/lumo-godot-qa':
        raise RuntimeError('Unreviewed native checkout path')
    target = root / destination
    if target.exists():
        raise RuntimeError('The isolated native checkout must not replace an existing directory')
    mode = validate_native_transport(contract)
    if mode == 'github_public_bootstrap':
        env = public_native_git_environment(env)
    target.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(['git', 'init', '--quiet', str(target)], env=env, check=True)
    git('remote', 'add', 'origin', contract['native_canonical_url'], cwd=target, env=env)
    subprocess.run(['git', '-C', str(target), 'fetch', '--no-tags', '--depth=1', 'origin',
                    contract['native_commit']], env=env, check=True)
    subprocess.run(['git', '-C', str(target), 'checkout', '--detach', contract['native_commit']], env=env, check=True)
    if (git('rev-parse', 'HEAD', cwd=target, env=env) != contract['native_commit']
            or git('rev-parse', 'HEAD^{tree}', cwd=target, env=env) != contract['native_tree']
            or git('status', '--porcelain', cwd=target, env=env)):
        raise RuntimeError('The explicitly selected native transport differs from the exact approved commit/tree')
    proof = root / 'toolchain-proof'
    proof.mkdir(exist_ok=True)
    (proof / 'NATIVE-CHECKOUT.json').write_text(json.dumps({
        'provider': 'gitlab', 'native_transport_mode': mode,
        'native_transport_url': contract['native_transport_url'],
        'native_canonical_url': contract['native_canonical_url'],
        'native_commit': git('rev-parse', 'HEAD', cwd=target, env=env),
        'native_tree': git('rev-parse', 'HEAD^{tree}', cwd=target, env=env),
        'native_repository_migration_complete': contract['native_repository_migration_complete'],
        'authentication': 'none' if mode == 'github_public_bootstrap' else 'exact-path CI_JOB_TOKEN',
        'tracked_source_clean': True, 'fallback_used': False}, indent=2) + '\n')


def step_enabled(condition: str | None, group: str, outputs: dict) -> bool:
    if condition is None or condition == 'always()':
        return True
    if condition == "steps.identity.outputs.key != ''":
        return bool(outputs.get('identity', {}).get('key'))
    if condition == "steps.reuse.outputs.valid != 'true'":
        return outputs.get('reuse', {}).get('valid') != 'true'
    if condition == "steps.reuse.outputs.valid != 'true' && steps.identity.outputs.key != ''":
        return False
    match = re.fullmatch(r"matrix.group == '([^']+)' && steps.reuse.outputs.valid != 'true'", condition)
    if match and match[1] in GROUPS:
        return group == match[1] and outputs.get('reuse', {}).get('valid') != 'true'
    raise RuntimeError('Unreviewed workflow condition: ' + condition)


def resolve(value: object, env: dict, group: str, outputs: dict) -> str:
    value = str(value)
    replacements = {
        'matrix.group': group, 'github.ref': 'refs/heads/' + env['CI_COMMIT_REF_NAME'],
        'github.sha': source_commit(env), 'github.run_id': env['CI_PIPELINE_ID'],
        "hashFiles('.github/workflows/lumo-intelligence-2-0.yml', 'scripts/install_godot_for_build.sh')":
            read_contract()['workflow_sha256'],
        'steps.cached.outputs.cache-hit': 'false',
        'steps.identity.outputs.key': outputs.get('identity', {}).get('key', ''),
        'steps.identity.outputs.godot': outputs.get('identity', {}).get('godot', ''),
    }
    def replace(match: re.Match) -> str:
        expression = match[1].strip()
        if expression not in replacements:
            raise RuntimeError('Unreviewed workflow expression: ' + expression)
        return replacements[expression]
    return re.sub(r'\$\{\{\s*(.*?)\s*\}\}', replace, value)


def adapt_command(command: str, job: str, root: Path) -> tuple[str, list[str]]:
    adaptations = []
    old = ('git clone --filter=blob:none https://github.com/Ullmann27/lumo-godot.git build/lumo-godot-qa\n'
           'git -C build/lumo-godot-qa checkout --detach "$SOURCE"')
    if old in command:
        if command.count(old) != 1 or job not in ('apk', 'native-qa'):
            raise RuntimeError('Unexpected native checkout transformation')
        command = command.replace(old, shlex.quote(sys.executable) + ' ' +
            shlex.quote(str(root / '.gitlab/ci/host_ci.py')) + ' checkout-native build/lumo-godot-qa')
        adaptations.append('Exact native depth1 checkout with commit and tree verification')
    if job == 'apk' and 'bash scripts/build_unified_apk.sh\n' in command:
        if command.count('bash scripts/build_unified_apk.sh\n') != 1:
            raise RuntimeError('Unexpected build command transformation')
        command = command.replace('bash scripts/build_unified_apk.sh\n',
                                  'bash scripts/build_unified_apk.sh --repo build/lumo-godot-qa\n')
        adaptations.append('Pass existing clean pinned checkout to supported --repo option')
    return command, adaptations


def apply_environment_files(env: dict, outputs: dict, step_id: str | None) -> None:
    for line in Path(env['GITHUB_ENV']).read_text().splitlines():
        key, separator, value = line.partition('=')
        if not separator or key not in ('LUMO_APK_NAME', 'LUMO_APK_VERSION'):
            raise RuntimeError('Unreviewed workflow environment export')
        env[key] = value
    Path(env['GITHUB_ENV']).write_text('')
    for line in Path(env['GITHUB_PATH']).read_text().splitlines():
        if not Path(line).is_absolute() or not Path(line).is_dir():
            raise RuntimeError('Invalid toolchain PATH export')
        env['PATH'] = line + os.pathsep + env['PATH']
    Path(env['GITHUB_PATH']).write_text('')
    result = {}
    for line in Path(env['GITHUB_OUTPUT']).read_text().splitlines():
        key, separator, value = line.partition('=')
        if not separator or key not in ('key', 'godot', 'valid'):
            raise RuntimeError('Unreviewed workflow output')
        result[key] = value
    Path(env['GITHUB_OUTPUT']).write_text('')
    if step_id:
        outputs[step_id] = result


def require_native_android_compile(root: Path) -> dict:
    """The existing API36 SAF compile contract must execute, never skip in CI."""
    relative = 'build-proof/NATIVE-SPEECH-DIALOG-TESTS.txt'
    report = root / relative
    message = 'Mandatory Android API36 SAF compile did not complete without skips'
    if not report.is_file():
        raise RuntimeError(message + ': missing original unittest report')
    content = report.read_bytes()
    lines = [line.strip() for line in content.decode('utf-8').splitlines() if line.strip()]
    method = 'test_real_saf_bridge_compiles_against_android_api'
    test_id = 'scripts.tests.test_local_backup_transaction.LocalBackupAndroidCompileTest.' + method
    expected = method + ' (' + test_id + ') ... ok'
    matches = [line for line in lines if line.startswith(method + ' ')]
    if (matches != [expected] or len(lines) < 3 or lines[-1] != 'OK'
            or not re.fullmatch(r'Ran [1-9][0-9]* tests? in [0-9]+(?:[.][0-9]+)?s', lines[-2])):
        raise RuntimeError(message + ': incomplete, failed, duplicate or skipped result')
    return {'status': 'PASS', 'test_id': test_id, 'skipped': False,
            'report_path': relative, 'report_bytes': len(content),
            'report_sha256': hashlib.sha256(content).hexdigest()}


def acceptance(root: Path, contract: dict, identity: dict) -> None:
    from artifact_transport import candidate_apk_identity, digest
    for field in ('source_tree', 'pipeline_config_commit'):
        if not re.fullmatch(r'[0-9a-f]{40}', identity.get(field, '')):
            raise RuntimeError('Missing exact source or pipeline configuration identity')
    keys = ['intelligence-tests', 'flutter-full', 'native-contracts',
            *['native-qa-' + group for group in GROUPS], 'apk', 'android-tour']
    for key in keys:
        result = json.loads((root / 'ci-evidence' / key / 'JOB-RESULT.json').read_text())
        if (result.get('status') != 'PASS' or result.get('group') != key
                or result.get('provider') != 'gitlab'
                or result.get('pipeline_id') != identity['pipeline_id']
                or result.get('commit') != identity['commit']
                or result.get('source_tree') != identity['source_tree']
                or result.get('pipeline_config_commit') != identity['pipeline_config_commit']
                or result.get('native_commit') != contract['native_commit']
                or result.get('native_tree') != contract['native_tree']
                or result.get('native_transport_mode') != contract['native_transport_mode']
                or result.get('native_transport_url') != contract['native_transport_url']
                or result.get('native_repository_migration_complete') is not
                    contract['native_repository_migration_complete']):
            raise RuntimeError('Missing successful exact-source same-pipeline host gate: ' + key)
    release = root / 'release'
    name, version_name, version_code = candidate_apk_identity(contract)
    apk = release / name
    provenance = json.loads((release / 'BUILD-PROVENANCE.json').read_text())
    verified = json.loads((release / 'APK-VERIFICATION.json').read_text())
    expected = {'package': contract['package'], 'versionName': version_name, 'versionCode': version_code,
                'flutter_source_commit': identity['commit'], 'abis': ['arm64-v8a'],
                'signingCertificateSha256': contract['signer_sha256'],
                'sha256': digest(apk), 'bytes': apk.stat().st_size, 'tracked_source_clean': True}
    if any(provenance.get(key) != value for key, value in expected.items()):
        raise RuntimeError('Final actual ARM64 artifact differs from the verified candidate')
    if (provenance.get('godot', {}).get('revision') != contract['native_commit']
            or any(provenance.get(key) != value for key, value in verified.items())):
        raise RuntimeError('Final native or APK verification provenance mismatch')
    sums = [line.split() for line in (release / 'SHA256SUMS.txt').read_text().splitlines() if line.strip()]
    if sums != [[expected['sha256'], name]]:
        raise RuntimeError('Final ARM64 checksum manifest differs')
    fleet = root / 'ci-evidence/apk/build-proof/fleet-pck/runtime_contract.json'
    if not fleet.is_file() or not fleet.stat().st_size:
        raise RuntimeError('The actual APK PCK fleet report is missing')
    integration = release / 'LUMO-INTEGRATIONSBELEGE.zip'
    if not integration.is_file():
        raise RuntimeError('Original mandatory integration evidence is absent')
    with ZipFile(integration, 'a', ZIP_DEFLATED) as archive:
        for path in sorted((root / 'ci-evidence').rglob('*')):
            if path.is_file():
                archive.write(path, 'independent-qa/' + str(path.relative_to(root / 'ci-evidence')))
    result = {**identity, 'status': 'HOST_GATES_PASSED', 'shared_proof_status': 'pending',
              'scope': 'nine prerequisite host jobs; real Android emulator, not physical ARM64',
              'required_job_results': keys, 'apk': name, 'apk_sha256': expected['sha256'],
              'apk_bytes': expected['bytes'], 'publish': False, 'public_release_created': False, 'dual_platform_release_accepted': False,
              'github_validation_status': 'requires independent same-source evidence'}
    (release / 'GITLAB-HOST-ACCEPTANCE.json').write_text(json.dumps(result, indent=2) + '\n')


def run_job(job: str) -> int:
    import artifact_transport
    import toolchain
    contract = read_contract()
    group = os.environ.get('QA_GROUP', '') if job == 'native-qa' else ''
    key = job_key(job, group)
    env = environment(ROOT, contract, job, group)
    state = ROOT / '.ci-state' / key
    proof = ROOT / 'toolchain-proof'
    proof.mkdir(exist_ok=True)
    result = {'status': 'FAIL', 'group': key, 'steps': [],
              'started_at': datetime.now(timezone.utc).isoformat()}
    if job == 'publish':
        result.update(dual_platform_release_accepted=False, public_release_created=False)
    emulator = None
    try:
        identity = verify_source_contract(ROOT, contract, env)
        result.update(identity)
        workflow = load_workflow(ROOT, contract)
        (state / 'GITLAB-CI-PROVENANCE.json').write_text(json.dumps(identity, indent=2) + '\n')
        if job == 'apk':
            toolchain.configure_gradle_resources(ROOT, env, proof)
        if job == 'publish':
            # GitHub's acceptance-proof collects GitHub API evidence only. GitLab
            # independently requires its own original same-source producers;
            # neither collector can substitute for the other platform's gates.
            acceptance(ROOT, contract, identity)
            toolchain.setup_android(ROOT, env, proof)
            subprocess.run(['bash', 'scripts/install_godot_for_build.sh'],
                           cwd=ROOT, env=env, check=True)
            apply_environment_files(env, {}, None)
            env['APKSIGNER'] = str(Path(env['ANDROID_HOME']) / 'build-tools/36.0.0/apksigner')
            subprocess.run([sys.executable, '.gitlab/ci/collect_host_proof.py'],
                           cwd=ROOT, env=env, check=True)
            shared = ROOT / 'dual-platform-proof/provenance.json'
            record = json.loads(shared.read_text())
            if (record.get('source', {}).get('commit') != identity['commit']
                    or record.get('validation', {}).get('status') != 'passed'):
                raise RuntimeError('Shared proof was not assembled for this exact host source')
            accepted_path = ROOT / 'release/GITLAB-HOST-ACCEPTANCE.json'
            accepted = json.loads(accepted_path.read_text())
            accepted.update(status='PASS', shared_proof_status='assembled',
                shared_proof_sha256=hashlib.sha256(shared.read_bytes()).hexdigest())
            accepted_path.write_text(json.dumps(accepted, indent=2) + '\n')
            result['status'] = 'PASS'
            return 0
        if job == 'android-tour':
            # Fail before costly downloads when the genuinely required device is absent.
            # The APK job is independent; its artifact remains explicitly unaccepted.
            toolchain.require_kvm()
        outputs = {'cached': {'cache-hit': 'false'}}
        for name, value in workflow['jobs'][job].get('env', {}).items():
            if name != 'GH_TOKEN':
                env[name] = resolve(value, env, group, outputs)
        if job == 'native-contracts':
            # GitHub's Ubuntu image supplied this SDK implicitly. The explicit
            # container must provide it before the unchanged JVM/SAF test body.
            print('[GitLabHost] native-contracts: Provision required Android API36 SDK', flush=True)
            toolchain.setup_android(ROOT, env, proof)
        for index, step in enumerate(workflow['jobs'][job]['steps']):
            label = step.get('name', step.get('uses', f'step {index}'))
            if not step_enabled(step.get('if'), group, outputs):
                continue
            step_env = dict(env)
            for name, value in step.get('env', {}).items():
                step_env[name] = resolve(value, env, group, outputs)
            print(f'[GitLabHost] {key}: {label}', flush=True)
            event = {'index': index, 'name': label, 'status': 'RUNNING'}
            result['steps'].append(event)
            if 'run' in step:
                command, changes = adapt_command(step['run'], job, ROOT)
                event['original_script_sha256'] = hashlib.sha256(step['run'].encode()).hexdigest()
                event['adaptations'] = changes
                script = state / f'step-{index:02}.sh'
                script.write_text(command)
                subprocess.run(['bash', '-e', '-o', 'pipefail', str(script)], cwd=ROOT, env=step_env, check=True)
            else:
                action = step['uses']
                if action == 'actions/checkout@v4':
                    pass  # GitLab Runner already checked out and identity-verified this exact commit.
                elif action in ('actions/cache/restore@v4', 'actions/cache/save@v4'):
                    pass  # No cached evidence is reused; the original reuse gate observes false.
                elif action == 'actions/setup-java@v4':
                    if step['with'] != {'distribution': 'temurin', 'java-version': '17'}:
                        raise RuntimeError('Unreviewed Java setup')
                    toolchain.setup_java(step_env, proof)
                elif action == 'subosito/flutter-action@v2':
                    if step['with'].get('flutter-version') != '3.44.9' or step['with'].get('channel') != 'stable':
                        raise RuntimeError('Unreviewed Flutter setup')
                    toolchain.setup_flutter(ROOT, step_env, proof)
                elif action == 'android-actions/setup-android@v3':
                    if step['with'].get('packages') != 'platform-tools platforms;android-36 build-tools;36.0.0':
                        raise RuntimeError('Unreviewed Android SDK packages')
                    toolchain.setup_android(ROOT, step_env, proof)
                elif action == 'actions/upload-artifact@v4':
                    if job == 'apk' and step['with']['name'].startswith('LUMO-EMULATOR-APK-'):
                        artifact_transport.upload_emulator(ROOT)
                    # Other artifacts are preserved by GitLab after_script/artifacts:always.
                elif action == 'actions/download-artifact@v4' and job == 'android-tour':
                    if step['with'].get('run-id') == 45569841812:
                        artifact_transport.download_baseline(ROOT, contract)
                    elif step['with'].get('path') == 'candidate/x86_64':
                        artifact_transport.download_emulator(ROOT)
                    else:
                        raise RuntimeError('Unreviewed Android artifact dependency')
                elif action == 'reactivecircus/android-emulator-runner@v2' and job == 'android-tour':
                    settings = step['with']
                    expected = {'api-level': 35, 'target': 'google_apis', 'arch': 'x86_64',
                                'profile': 'pixel_5', 'ram-size': '4096M', 'emulator-build': '14472402',
                                'emulator-options': '-no-window -accel on -gpu host -no-snapshot -noaudio -no-boot-anim -camera-back none -camera-front none'}
                    if any(settings.get(name) != value for name, value in expected.items()):
                        raise RuntimeError('The existing actual Android tour configuration changed')
                    emulator = toolchain.start_emulator(ROOT, step_env, proof)
                    script = state / 'actual-android-tour.sh'
                    script.write_text(settings['script'])
                    event['original_script_sha256'] = hashlib.sha256(settings['script'].encode()).hexdigest()
                    subprocess.run(['bash', '-e', '-o', 'pipefail', str(script)], cwd=ROOT, env=step_env, check=True)
                else:
                    raise RuntimeError('Unsupported provider action: ' + action)
            # Toolchain functions explicitly change their passed environment.
            for name in ('PATH', 'FLUTTER_ROOT', 'ANDROID_HOME', 'ANDROID_SDK_ROOT', 'ANDROID_AVD_HOME'):
                if name in step_env:
                    env[name] = step_env[name]
            apply_environment_files(env, outputs, step.get('id'))
            event['status'] = 'PASS'
        if job == 'native-contracts':
            result['native_android_compile'] = require_native_android_compile(ROOT)
        result['status'] = 'PASS'
        return 0
    except BaseException as error:
        result['error'] = str(error)
        traceback.print_exc()
        return 1
    finally:
        if emulator is not None:
            emulator.terminate()
            try:
                emulator.wait(timeout=15)
            except subprocess.TimeoutExpired:
                emulator.kill()
                emulator.wait(timeout=15)
        result['finished_at'] = datetime.now(timezone.utc).isoformat()
        (state / 'JOB-RESULT.json').write_text(json.dumps(result, indent=2) + '\n')


def collect() -> None:
    """Retain real partial/failure evidence; never turn it into a PASS."""
    name = os.environ.get('CI_JOB_NAME', '')
    if name.startswith('native-qa:') or name == 'native-qa':
        name = 'native-qa'
    if name not in JOBS:
        raise RuntimeError('Unknown GitLab job for evidence collection')
    key = job_key(name, os.environ.get('QA_GROUP', '') if name == 'native-qa' else '')
    destination = ROOT / 'ci-evidence' / key
    destination.mkdir(parents=True, exist_ok=True)
    state = ROOT / '.ci-state' / key
    for filename in ('JOB-RESULT.json', 'SUMMARY.md', 'GITLAB-CI-PROVENANCE.json'):
        source = state / filename
        if source.is_file():
            shutil.copy2(source, destination / filename)
    for relative in ('intelligence-proof', 'build-proof', 'toolchain-proof', 'tour', '.ci-results/achievements', '.ci-state/source'):
        source = ROOT / relative
        if source.is_dir():
            shutil.copytree(source, destination / relative, dirs_exist_ok=True)
    android = ROOT / 'LUMO-ANDROID-PRUEFBELEGE.zip'
    if android.is_file():
        shutil.copy2(android, destination / android.name)
    try:
        actual_head = git('rev-parse', 'HEAD', cwd=ROOT)
    except (OSError, subprocess.SubprocessError):
        actual_head = None
    try:
        verified_source = verify_checkout(ROOT, dict(os.environ))
    except (OSError, ValueError, RuntimeError, subprocess.SubprocessError):
        verified_source = None
    observed = {'provider': 'gitlab', 'job_id': os.environ.get('CI_JOB_ID'),
                'pipeline_id': os.environ.get('CI_PIPELINE_ID'),
                'commit': actual_head,
                'requested_source_commit': os.environ.get('LUMO_SOURCE_COMMIT'),
                'canonical_checkout_verified': verified_source is not None,
                'pipeline_config_commit': os.environ.get('CI_COMMIT_SHA'),
                'gitlab_job_status_before_artifact_upload': os.environ.get('CI_JOB_STATUS'),
                'scope': 'partial evidence is not acceptance'}
    (destination / 'COLLECTION.json').write_text(json.dumps(observed, indent=2) + '\n')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('command', choices=('run', 'collect', 'checkout-native'))
    parser.add_argument('target', nargs='?')
    arguments = parser.parse_args()
    if arguments.command == 'collect':
        collect()
    elif arguments.command == 'checkout-native':
        native_checkout(ROOT, read_contract(), dict(os.environ), arguments.target)
    else:
        if arguments.target not in JOBS:
            parser.error('An explicit reviewed job is required')
        raise SystemExit(run_job(arguments.target))
