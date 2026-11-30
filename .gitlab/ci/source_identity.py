"""Keep the tested Git source separate from the GitLab pipeline configuration."""
from __future__ import annotations

import hashlib
import json
import os
from pathlib import Path
import re
import subprocess


def source_commit(env: dict | None = None) -> str:
    values = os.environ if env is None else env
    source = values.get('LUMO_SOURCE_COMMIT') or values.get('CI_COMMIT_SHA', '')
    if not isinstance(source, str) or not re.fullmatch(r'[0-9a-f]{40}', source):
        raise RuntimeError('An exact canonical source commit is required')
    return source


def verify_checkout(root: Path, env: dict) -> dict:
    def git(*args: str) -> str:
        return subprocess.check_output(['git', '--no-replace-objects', *args],
                                       cwd=root, text=True).strip()
    commit = source_commit(env)
    pipeline_commit = env.get('CI_COMMIT_SHA', '')
    if not re.fullmatch(r'[0-9a-f]{40}', pipeline_commit):
        raise RuntimeError('An exact GitLab pipeline configuration commit is required')
    if git('rev-parse', 'HEAD') != commit:
        raise RuntimeError('Checkout differs from the canonical source commit')
    if git('status', '--porcelain', '--untracked-files=no'):
        raise RuntimeError('Tracked canonical sources have changed')
    tree = git('rev-parse', 'HEAD^{tree}')
    if env.get('LUMO_SOURCE_COMMIT'):
        if tree != env.get('LUMO_SOURCE_TREE'):
            raise RuntimeError('Checkout differs from the bound canonical source tree')
        proof = json.loads((root / '.ci-state/source/SOURCE-CHECKOUT.json').read_text())
        if not isinstance(proof, dict):
            raise RuntimeError('Canonical checkout evidence must be a structured receipt')
        inventory = subprocess.check_output(['git', '--no-replace-objects', 'ls-tree',
                                            '-r', '-z', '--full-tree', 'HEAD'], cwd=root)
        records = inventory.rstrip(b'\0').split(b'\0') if inventory else []
        expected = {'schema': 'lumo.canonical-checkout/v1',
                    'source_commit': commit, 'source_tree': tree,
                    'pipeline_config_commit': pipeline_commit,
                    'pipeline_id': env.get('CI_PIPELINE_ID'), 'job_id': env.get('CI_JOB_ID'),
                    'git_tree_inventory_sha256': hashlib.sha256(inventory).hexdigest(),
                    'tracked_entries': len(records),
                    'repository': 'https://github.com/Ullmann27/lumo-lernen.git',
                    'authentication': 'none', 'fallback_used': False}
        if any(proof.get(key) != value for key, value in expected.items()):
            raise RuntimeError('Canonical checkout evidence belongs to another source or pipeline')
    elif env.get('LUMO_SOURCE_TREE'):
        raise RuntimeError('Canonical tree requires an explicit source commit')
    return {'source_commit': commit, 'source_tree': tree,
            'pipeline_config_commit': pipeline_commit,
            'canonical_repository': 'https://github.com/Ullmann27/lumo-lernen.git'}
