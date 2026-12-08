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
    match = re.fullmatch(r'\d+\.\d+\.\d+\+(\d+)', version) if isinstance(version, str) else None
    if not match:
        findings.append('invalid_contract_version')
    else:
        last = identity.get('last_delivered_build')
        if type(last) is not int or last < 1:
            findings.append('invalid_last_delivered_build')
        elif not last < int(match[1]) <= 2100000000:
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


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ('identity', 'contract', 'pubspec', 'ci'):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    findings = check(json.loads(args.identity.read_text()), json.loads(args.contract.read_text()),
                     args.pubspec.read_text(), args.ci.read_text())
    print(json.dumps({'configuration_matches': not findings, 'findings': findings}, indent=2))
    return bool(findings)


if __name__ == '__main__':
    raise SystemExit(main())
