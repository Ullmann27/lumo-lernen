#!/usr/bin/env python3
"""Transfer one exact public GitHub source into a fresh GitLab job checkout.

This transfers original Git objects. The GitLab scheduling commit stays visible
as a different identity; no recreated file-API commit is called the tested SHA.
The already-public canonical repository is read without any job credentials.
"""
from __future__ import annotations

import hashlib
import json
import os
from pathlib import Path
import re
import subprocess

from host_ci import public_native_git_environment
from source_identity import source_commit, verify_checkout

REPOSITORY = 'https://github.com/Ullmann27/lumo-lernen.git'


def checkout(root: Path, env: dict) -> dict:
    if env.get('CI_PROJECT_ID') != '88341389':
        raise RuntimeError('Canonical checkout is restricted to the LUMO host project')
    commit = source_commit(env)
    pipeline_commit = env.get('CI_COMMIT_SHA', '')
    if not re.fullmatch(r'[0-9a-f]{40}', pipeline_commit):
        raise RuntimeError('Invalid pipeline configuration commit')
    def git(*args: str, environment: dict | None = None) -> str:
        return subprocess.check_output(['git', '--no-replace-objects', *args],
                                       cwd=root, env=environment, text=True).strip()
    if git('rev-parse', 'HEAD') != pipeline_commit:
        raise RuntimeError('Fresh runner checkout does not match its scheduling commit')
    if git('status', '--porcelain', '--untracked-files=no'):
        raise RuntimeError('Refusing to replace modified tracked sources')
    sparse = subprocess.run(['git', 'config', '--bool', 'core.sparseCheckout'],
                            cwd=root, text=True, capture_output=True)
    if sparse.returncode == 0 and sparse.stdout.strip() == 'true':
        raise RuntimeError('Canonical product validation requires a complete checkout')
    expected_tree = env.get('LUMO_SOURCE_TREE')
    if env.get('LUMO_SOURCE_COMMIT'):
        if not isinstance(expected_tree, str) or not re.fullmatch(r'[0-9a-f]{40}', expected_tree):
            raise RuntimeError('Canonical GitHub commit must have an exact tree binding')
        transport = public_native_git_environment(env)
        subprocess.run(['git', '--no-replace-objects', 'fetch', '--no-tags', '--depth=1',
                        REPOSITORY, commit], cwd=root, env=transport,
                       stdin=subprocess.DEVNULL, check=True)
        if (git('rev-parse', 'FETCH_HEAD^{commit}', environment=transport) != commit
                or git('rev-parse', commit + '^{tree}', environment=transport) != expected_tree):
            raise RuntimeError('Fetched canonical Git objects differ from the committed source lock')
        subprocess.run(['git', '--no-replace-objects', 'checkout', '--detach', commit],
                       cwd=root, env=transport, stdin=subprocess.DEVNULL, check=True)
    elif expected_tree:
        raise RuntimeError('Canonical tree cannot be supplied without a source commit')
    tree = git('rev-parse', 'HEAD^{tree}')
    inventory = subprocess.check_output(['git', '--no-replace-objects', 'ls-tree',
                                        '-r', '-z', '--full-tree', 'HEAD'], cwd=root)
    records = inventory.rstrip(b'\0').split(b'\0') if inventory else []
    if any(row.startswith(b'160000 ') for row in records):
        raise RuntimeError('Submodule resources require a separately verified checkout policy')
    receipt = {'schema': 'lumo.canonical-checkout/v1', 'repository': REPOSITORY,
               'source_commit': commit, 'source_tree': tree,
               'pipeline_config_commit': pipeline_commit,
               'pipeline_id': env.get('CI_PIPELINE_ID'), 'job_id': env.get('CI_JOB_ID'),
               'git_tree_inventory_sha256': hashlib.sha256(inventory).hexdigest(),
               'tracked_entries': len(records), 'authentication': 'none',
               'fallback_used': False, 'scope': 'source identity, not product acceptance'}
    destination = root / '.ci-state/source'
    destination.mkdir(parents=True, exist_ok=True)
    (destination / 'SOURCE-CHECKOUT.json').write_text(json.dumps(receipt, indent=2) + '\n')
    (destination / 'SOURCE-TREE.bin').write_bytes(inventory)
    verify_checkout(root, env)
    return receipt


if __name__ == '__main__':
    print(json.dumps(checkout(Path.cwd(), dict(os.environ)), indent=2))
