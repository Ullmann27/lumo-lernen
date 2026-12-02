#!/usr/bin/env python3
"""Read-only full-history branch/PR audit. A divergent path is never auto-approved."""
import argparse
import collections
import json
from pathlib import Path
import subprocess
import sys


def git(repo, *args, allowed=(0,)):
    p = subprocess.run(['git', '-C', str(repo), *args], stdout=subprocess.PIPE,
                       stderr=subprocess.PIPE, check=False)
    if p.returncode not in allowed:
        raise RuntimeError(f'git {args[0]} failed ({p.returncode}): '
                           + p.stderr.decode(errors='replace')[-1000:])
    return p.returncode, p.stdout


def path_text(raw):
    return raw.decode('utf-8', errors='surrogateescape')


def tree_entries(repo, revision):
    raw = git(repo, 'ls-tree', '-r', '-z', revision)[1]
    result = {}
    for record in raw.split(b'\0'):
        if not record:
            continue
        metadata, path = record.split(b'\t', 1)
        mode, _, oid = metadata.decode('ascii').split()
        result[path_text(path)] = (mode, oid)
    return result


def scope(path):
    if path.startswith('website/'):
        return 'website'
    if path.startswith(('docs/', 'reports/', 'evidence/')) or path.endswith('.md'):
        return 'documentation'
    if path.startswith(('.github/', '.gitlab/', 'ci/', 'tools/', 'test/', 'scripts/tests/')):
        return 'engineering_or_qa'
    return 'product_or_build'


def audit(repo, candidate, prefixes):
    if git(repo, 'rev-parse', '--is-shallow-repository')[1].strip() != b'false':
        raise RuntimeError('Shallow history is not valid for a full ref audit')
    resolved = git(repo, 'rev-parse', '--verify', candidate + '^{commit}')[1].decode().strip()
    if resolved != candidate:
        raise RuntimeError('Candidate must be an exact full commit SHA')
    refs = git(repo, 'for-each-ref', '--format=%(objectname)%09%(refname)', *prefixes)[1]
    heads = collections.defaultdict(list)
    for line in refs.decode().splitlines():
        oid, name = line.split('\t', 1)
        heads[oid].append(name)
    if not heads:
        raise RuntimeError('No branch/PR refs found')
    ancestry = set(git(repo, 'rev-list', candidate)[1].decode().splitlines())
    candidate_files = tree_entries(repo, candidate)
    entries = []
    for head, names in sorted(heads.items()):
        entry = {'head': head, 'refs': sorted(names)}
        if head in ancestry:
            entry['status'] = 'ancestor'
        else:
            code, raw_bases = git(repo, 'merge-base', '--all', candidate, head, allowed=(0, 1))
            bases = raw_bases.decode().splitlines()
            entry['merge_bases'] = bases
            if code != 0 or len(bases) != 1:
                entry['status'] = 'review_required_unrelated_or_multiple_bases'
            else:
                raw = git(repo, 'diff', '--raw', '-z', '--no-renames', '--no-ext-diff',
                          '--abbrev=40', bases[0], head)[1]
                records = raw.split(b'\0')
                differences = []
                for i in range(0, len(records) - 1, 2):
                    if not records[i]:
                        break
                    oldmode, newmode, oldoid, newoid, status = records[i][1:].decode('ascii').split()
                    path = path_text(records[i + 1])
                    desired = None if newmode == '000000' else (newmode, newoid)
                    actual = candidate_files.get(path)
                    if desired != actual:
                        differences.append({'path': path, 'scope': scope(path),
                                            'branch_status': status, 'base': [oldmode, oldoid],
                                            'branch': desired, 'candidate': actual})
                entry['different_paths'] = differences
                entry['status'] = 'review_required' if differences else 'changed_paths_identical'
        entries.append(entry)
    counts = collections.Counter(entry['status'] for entry in entries)
    return {'candidate': candidate, 'candidate_tree': git(repo, 'rev-parse', candidate + '^{tree}')[1].decode().strip(),
            'ref_count': sum(len(x) for x in heads.values()), 'unique_heads': len(heads),
            'counts': dict(counts), 'release_gate_passed': not any(k.startswith('review_required') for k in counts),
            'entries': entries}


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--repo', required=True, type=Path)
    p.add_argument('--candidate', required=True)
    p.add_argument('--output', required=True, type=Path)
    p.add_argument('--prefix', action='append', required=True)
    p.add_argument('--require-closed', action='store_true')
    a = p.parse_args()
    result = audit(a.repo, a.candidate, a.prefix)
    a.output.parent.mkdir(parents=True, exist_ok=True)
    a.output.write_text(json.dumps(result, indent=2, ensure_ascii=True) + '\n', encoding='utf-8')
    print(json.dumps({k: v for k, v in result.items() if k != 'entries'}, sort_keys=True))
    return 1 if a.require_closed and not result['release_gate_passed'] else 0


if __name__ == '__main__':
    sys.exit(main())
