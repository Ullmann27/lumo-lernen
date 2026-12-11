"""Read-only comparison of LUMO's intended source pair and release configuration.

No network, checkout, workflow execution or release. A clean result only means
that the supplied identities match these configuration files.
"""
import argparse
import json
from pathlib import Path
import re


def check(identity, contract, pubspec, ci):
    findings = []
    fields = {
        'host_commit': 'host_base_commit', 'host_tree': 'host_base_tree',
        'native_commit': 'native_commit', 'native_tree': 'native_tree',
        'package': 'package', 'signer_sha256': 'signer_sha256',
    }
    for key, target in fields.items():
        expected = identity.get(key)
        fmt = r'[0-9a-f]{64}' if key == 'signer_sha256' else (
            r'[a-zA-Z][a-zA-Z0-9_]*(?:\.[a-zA-Z][a-zA-Z0-9_]*)+' if key == 'package'
            else r'[0-9a-f]{40}'
        )
        if not isinstance(expected, str) or not re.fullmatch(fmt, expected):
            findings.append(f'invalid_expected_{key}')
        elif expected != contract.get(target):
            findings.append(f'{target}_mismatch')

    version = contract.get('version')
    code = build_code(version)
    if code is None:
        findings.append('invalid_contract_version')
    else:
        last = identity.get('last_delivered_build')
        if type(last) is not int or last < 1:
            findings.append('invalid_last_delivered_build')
        elif not last < code <= 2100000000:
            findings.append('build_number_not_incremented')
        declared = re.findall(r'^version:[ \t]*([^\s#]+)[ \t]*(?:#.*)?$', pubspec, re.M)
        if declared != [version]:
            findings.append('flutter_version_mismatch')

    branch = identity.get('build_branch')
    if not isinstance(branch, str) or not re.fullmatch(r'integration/[A-Za-z0-9][A-Za-z0-9_-]*', branch):
        findings.append('invalid_candidate_branch')
    else:
        rules = re.findall(r'^\s*-\s*if:\s*\x27([^\r\n]+)\x27\s*$', ci, re.M)
        predicate = re.compile(r'^\s*(?:[^|\n]+&&\s*)?\$CI_COMMIT_BRANCH\s*==\s*"'
                               + re.escape(branch) + r'"(?:\s*&&[^\n]+)?\s*$')
        if not any("||" not in rule and predicate.fullmatch(rule) for rule in rules):
            findings.append('candidate_branch_not_enabled')

    if contract.get('publish') is not False:
        findings.append('publication_not_disabled')
    return findings


BUILD_MANIFESTS = {
    'godot': 'config/godot-source.json',
    'test': 'config/test-apk-request.json',
    'intelligence': 'config/intelligence-2-0-apk-request.json',
    'reservations': 'config/android-version-reservations.json',
}


def read_build_bundle(root):
    bundle, findings = {}, []
    for key, path in BUILD_MANIFESTS.items():
        try:
            value = json.loads((root / path).read_text(encoding='utf-8'))
            if not isinstance(value, dict):
                raise ValueError('Expected JSON object')
        except (OSError, ValueError):
            findings.append(f'invalid_{key}_json')
        else:
            bundle[key] = value
    return bundle, findings


def build_code(version):
    match = re.fullmatch(r'[0-9]+\.[0-9]+\.[0-9]+\+([1-9][0-9]{0,9})', version) if isinstance(version, str) else None
    return int(match[1]) if match else None


def check_build_bundle(identity, contract, bundle):
    findings = []
    code = build_code(contract.get('version'))
    native_commit = contract.get('native_commit')
    godot = bundle.get('godot', {})
    if godot != {'repository': contract.get('native_canonical_url'),
                 'revision': native_commit, 'engine': '4.6.3'}:
        findings.append('godot_source_mismatch')
    if contract.get('native_transport_mode') == 'gitlab_private_candidate':
        ref = contract.get('native_candidate_ref')
        if not isinstance(ref, str) or not re.fullmatch(r'refs/heads/qa/[A-Za-z0-9][A-Za-z0-9_-]*', ref):
            findings.append('invalid_native_candidate_ref')
    for key in ('test', 'intelligence'):
        item = bundle.get(key, {})
        request_id = contract.get(key + '_request')
        if (type(request_id) is not int or request_id < 1
                or type(item.get('request')) is not int or item['request'] != request_id
                or item.get('version') != contract.get('version')
                or item.get('publish', False) is not False
                or (key == 'intelligence' and
                    (item.get('godot_revision') != native_commit or item.get('publish') is not False))):
            findings.append(f'{key}_request_mismatch')

    package_reservations = bundle.get('reservations', {})
    reservations = package_reservations.get('reservations')
    matches = [
        item for item in reservations
        if isinstance(item, dict) and build_code(item.get('version')) == code
    ] if isinstance(reservations, list) and code is not None else []
    if len(matches) != 1:
        findings.append('version_reservation_missing_or_ambiguous')
    else:
        reserved = matches[0]
        if (reserved.get('version') != contract.get('version')
                or package_reservations.get('package') != contract.get('package')
                or reserved.get('native_commit') != native_commit
                or reserved.get('native_tree') != contract.get('native_tree')
                or reserved.get('gitlab_branch') != identity.get('build_branch')
                or reserved.get('binary_exists') is not False
                or reserved.get('release_accepted', False) is not False
                or reserved.get('apk_sha256') is not None
                or reserved.get('gitlab_job_id') is not None):
            findings.append('version_reservation_mismatch')
    return findings


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ('identity', 'contract', 'pubspec', 'ci'):
        parser.add_argument(name, type=Path)
    parser.add_argument('--source-root', type=Path,
                        help='Directory with the four build declarations; defaults to pubspec parent')
    args = parser.parse_args()
    identity, contract = json.loads(args.identity.read_text()), json.loads(args.contract.read_text())
    findings = check(identity, contract, args.pubspec.read_text(), args.ci.read_text())
    bundle, manifest_errors = read_build_bundle(args.source_root or args.pubspec.parent)
    findings.extend(manifest_errors)
    findings.extend(check_build_bundle(identity, contract, bundle))
    print(json.dumps({'configuration_matches': not findings, 'findings': findings}, indent=2))
    return bool(findings)


if __name__ == '__main__':
    raise SystemExit(main())
