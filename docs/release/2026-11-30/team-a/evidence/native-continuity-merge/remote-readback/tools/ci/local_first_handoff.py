#!/usr/bin/env python3
"""Project-bound LUMO Git-bundle fallback. This never pushes a remote or releases an APK."""
from __future__ import annotations

import argparse
import importlib.util
import json
from pathlib import Path
import re
import sys
import tempfile

import git_identity_guard as identity_guard

_location = Path(__file__).with_name('local_first_bridge') / 'git_bridge.py'
_spec = importlib.util.spec_from_file_location('lumo_supplied_git_bridge', _location)
assert _spec and _spec.loader
bridge = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(bridge)

PROJECTS = {'native': 'Ullmann27/lumo-godot', 'host': 'Ullmann27/lumo-lernen'}
SHA = re.compile(r'[a-f0-9]{40}\Z')
UPSTREAM_ARCHIVE_SHA256 = '6ffc19de8e2d237229874a423e82a83d4c2a3408c9ad650f5adeb3ecd65a5350'


def checked_identity(repo: Path, *, exporting: bool = False) -> None:
    try:
        identity_guard.check_repository(repo)
        if exporting:
            identity_guard.check_visible_index(repo)
    except identity_guard.GitIdentityError as error:
        raise bridge.BridgeError(str(error)) from error


def project_at(repo: Path, commit: str, project: str) -> None:
    checked_identity(repo)
    bridge.require(SHA.fullmatch(commit) is not None, 'A full source commit is required.')
    identity = json.loads(bridge.git(repo, 'show', commit + ':config/dual-platform.json'))
    bridge.require(identity.get('github_repository') == PROJECTS[project],
                   'Tracked project identity differs; no cross-project handoff is permitted.')


def export_checkpoint(repo: Path, project: str, branch: str, commit: str,
                      output: Path, base: str | None) -> dict:
    checked_identity(repo, exporting=True)
    project_at(repo, commit, project)
    bridge.require(bridge.snapshot(repo, branch)[1] == commit,
                   'The selected checkout changed from the explicit source commit.')
    manifest = bridge.export(repo, branch, output.resolve(), base)
    bridge.require(manifest['commit'] == commit, 'Unexpected export identity.')
    checked_identity(repo, exporting=True)
    self_contained = False
    if base is None:
        # An alternate object store is allowed only with an independently
        # verified full bundle. Never use the exporting repository to prove
        # that its own borrowed objects are present inside the bundle.
        with tempfile.TemporaryDirectory(prefix='bundle-verification-', dir=output) as temporary:
            empty = Path(temporary) / 'empty.git'
            bridge.git(output, 'init', '--bare', '--template=', str(empty))
            checked_identity(empty)
            bridge.git(empty, 'bundle', 'verify', str((output/'source.bundle').resolve()))
            bridge.git(empty, 'fetch', '--no-tags', '--no-write-fetch-head',
                       str((output/'source.bundle').resolve()), manifest['ref'])
            bridge.git(empty, 'fsck', '--full', '--strict', commit)
            bridge.require(bridge.git(empty, 'rev-parse', commit + '^{tree}') == manifest['tree'],
                           'Independent bundle reconstruction has a different tree.')
        self_contained = True
    project_manifest = {'schema': 'lumo.git-handoff/v1', 'project_id': project,
                        'repository': PROJECTS[project], 'commit': commit, 'tree': manifest['tree'],
                        'manifest_sha256': bridge.digest(output / 'manifest.json'),
                        'base_commit': base, 'coverage': 'one branch and its Git-object history',
                        'self_contained_git_bundle_verified': self_contained,
                        'lfs_payloads_included': False, 'untracked_assets_included': False,
                        'toolchains_included': False, 'signing_keys_included': False,
                        'apk_evidence_included': False, 'release_accepted': False,
                        'supplied_bridge_archive_sha256': UPSTREAM_ARCHIVE_SHA256}
    with (output / 'lumo-handoff.json').open('x', encoding='utf-8') as stream:
        stream.write(json.dumps(project_manifest, indent=2) + '\n')
    return project_manifest


def import_checkpoint(repo: Path, project: str, folder: Path, target: str, commit: str) -> dict:
    checked_identity(repo)
    project_at(repo, bridge.git(repo, 'rev-parse', 'HEAD^{commit}'), project)
    project_file = folder / 'lumo-handoff.json'
    bridge.require(project_file.is_file() and not project_file.is_symlink(), 'Missing project manifest.')
    value = json.loads(project_file.read_text(encoding='utf-8'))
    bridge.require(value.get('schema') == 'lumo.git-handoff/v1' and
                   value.get('project_id') == project and value.get('repository') == PROJECTS[project],
                   'Wrong project package.')
    bridge.require(value.get('commit') == commit and SHA.fullmatch(commit) is not None,
                   'Package differs from the explicitly requested source commit.')
    bridge.require(bridge.digest(folder/'manifest.json') == value.get('manifest_sha256'),
                   'Project manifest does not bind the actual bundle manifest.')
    manifest = bridge.checked_manifest(repo, folder)
    bridge.require(manifest['commit'] == commit and manifest['tree'] == value.get('tree') and
                   manifest['base'] == value.get('base_commit'), 'Conflicting source identities.')
    # Fetch objects without touching HEAD, the index, FETCH_HEAD or any branch.
    # The tracked project identifier is checked before the new review ref exists.
    bridge.git(repo, 'fetch', '--no-tags', '--no-write-fetch-head',
               str((folder/'source.bundle').resolve()), manifest['ref'])
    project_at(repo, commit, project)
    return bridge.import_bundle(repo, folder, target)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--repo', type=Path, required=True)
    parser.add_argument('--project', choices=sorted(PROJECTS), required=True)
    parser.add_argument('--source-commit', required=True)
    commands = parser.add_subparsers(dest='action', required=True)
    export = commands.add_parser('export')
    export.add_argument('--branch', required=True)
    export.add_argument('--out', type=Path, required=True)
    export.add_argument('--base')
    receive = commands.add_parser('import')
    receive.add_argument('--folder', type=Path, required=True)
    receive.add_argument('--target', required=True)
    args = parser.parse_args()
    try:
        if args.action == 'export':
            result = export_checkpoint(args.repo.resolve(), args.project, args.branch,
                                       args.source_commit, args.out.resolve(), args.base)
        else:
            result = import_checkpoint(args.repo.resolve(), args.project, args.folder.resolve(),
                                       args.target, args.source_commit)
        print(json.dumps(result, indent=2))
        return 0
    except (bridge.BridgeError, OSError, ValueError, KeyError) as error:
        print(json.dumps({'status': 'BLOCKED', 'detail': str(error), 'release_accepted': False}))
        return 2


if __name__ == '__main__':
    raise SystemExit(main())
