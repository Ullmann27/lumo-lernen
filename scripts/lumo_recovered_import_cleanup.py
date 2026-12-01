"""Clean proven importer byproducts of explicitly reviewed native source pins."""
import hashlib
import json
from pathlib import Path
import re
import struct
import subprocess
import difflib

NATIVE_REVISION = '76e9da9c572ddfdb050a7e5f7da3479cf8086515'
NATIVE_ALLOWED_REVISIONS = frozenset((
    NATIVE_REVISION,
    # 2103/2104: the two World GLBs, learning actor GLB and original actor
    # import metadata were read from each exact Git tree and are byte-identical
    # to 2100. Retain the GLB, embedded PNG and UID-only checks below. Do not
    # infer permission from ancestry: CI may use a shallow pinned checkout.
    'c8c1ed222f73496290fbb4e0a3a24e13689586a4',
    'a67345d72a5c055d56fa4447c964a02deddc564e',
    # 2105 audio: all four reviewed GLB/import Git blobs are identical to 2104;
    # see docs/nextgen_refresh_20261129/evidence/audio-2105/import-blob-identity.json.
    # Keep the exact source pin and every GLB/PNG/UID verification below.
    '43b0bd36abb80928d12a45c4042250af324e6c53',
    # 2106 fleet/audio: the four original GLB/import blobs still match 2104.
    # See evidence/fleet-2106/import-blob-identity.json; no new cleanup paths.
    'b69baef6e11c05cf33900039786d4e2a92d9248d',
    # 2106 corrected brake ownership: same four exact recovered-import blobs.
    # See evidence/fleet-2106-r30/import-blob-identity.json; all checks stay strict.
    '1049f441efac2052da6255b62e3cc64262279a6e',
    # Final 2106: the three original GLBs are unchanged. This revision tracks
    # the exact reviewed learning-actor UID; no metadata restoration is allowed.
    '994ae4750cd2ddb051ee2399b744538df696b631',
    # Reviewed native follow-up: the same three GLBs and exact tracked UID bytes.
    # See evidence/fleet-2106-native67/import-blob-identity.json; no new paths.
    '67ba1b0e516bb685dbbb84350f180715a0213077',
    # Feedback source-binding repair: all four recovered-import blobs are unchanged.
    # See evidence/fleet-2106-native76/import-blob-identity.json; no new paths.
    '76d7f0ab8996728e294665ef2c9dc3f8b84c6bed',
    #2107: four original blob identities checked in docs/integration/2026-11-30/native-2107-binding.json.
    'ef7465c350293509194be4f1f747a4dc7ce2f677',
    # 2108: exact original blobs and UID sidecar, see native-2108-binding.json.
    '72843cbd0a9922a424c57407ebc59f3f58cd5016',
    # Target76560: independently verified same original resources.
    # See native-2108-target-76560-binding.json; no new cleanup paths.
    '8bb33fd06775b6bc00445ed3f3fa9c0c24631140',
    # Final continuation: the exact originals remain byte-identical.
    # See native-2108-continuation-binding.json; no new cleanup paths.
    'fcf371340b027d232197c82fdc7765d93cc39575',
    # 2111: four exact original Git blobs verified (see 2111-source-binding.json).
    'c1468c5bccabf61eae1cb50920d47f685f40180e',
    # 2113: the same four original blobs were read from the exact current tree; no new cleanup paths.
    'bf49931c0354a4b97c7b35b6dcfa682201c73cd7',
    # 2113 validator-only follow-up: the complete assets tree is identical.
    'd406333c88fd9d4dd701b34ef15bbf46263110ac',
    # Compact menu recovery: complete original assets tree unchanged.
    'fcfef4b398e876bc0c7a0805d671e46e1e1681c0',
    # Shared 2112/2113 track repair; identical original asset tree.
    'eaf73bcee7e65f8c2de7121e483e73f9871f0a93',
    'b909e402bd202de0e8440fe2f40a3ca454209675',
    '5e3e136ce99c2c44db27152b911281de4909200c',
))
PINNED_ACTOR_IMPORT_IDENTITIES = {
    '5e3e136ce99c2c44db27152b911281de4909200c': (
        1109, 'e928a45794da3ab6da4b7dce9a69f5e97fb9e89b0aa96cdba904d9996428a819'),
    'b909e402bd202de0e8440fe2f40a3ca454209675': (
        1109, 'e928a45794da3ab6da4b7dce9a69f5e97fb9e89b0aa96cdba904d9996428a819'),
    'eaf73bcee7e65f8c2de7121e483e73f9871f0a93': (
        1109, 'e928a45794da3ab6da4b7dce9a69f5e97fb9e89b0aa96cdba904d9996428a819'),
    'fcfef4b398e876bc0c7a0805d671e46e1e1681c0': (
        1109, 'e928a45794da3ab6da4b7dce9a69f5e97fb9e89b0aa96cdba904d9996428a819'),
    'd406333c88fd9d4dd701b34ef15bbf46263110ac': (
        1109, 'e928a45794da3ab6da4b7dce9a69f5e97fb9e89b0aa96cdba904d9996428a819'),
    'bf49931c0354a4b97c7b35b6dcfa682201c73cd7': (
        1109, 'e928a45794da3ab6da4b7dce9a69f5e97fb9e89b0aa96cdba904d9996428a819'),
    'c1468c5bccabf61eae1cb50920d47f685f40180e': (
        1109, 'e928a45794da3ab6da4b7dce9a69f5e97fb9e89b0aa96cdba904d9996428a819'),
    '8bb33fd06775b6bc00445ed3f3fa9c0c24631140': (
        1109, 'e928a45794da3ab6da4b7dce9a69f5e97fb9e89b0aa96cdba904d9996428a819'),
    'fcf371340b027d232197c82fdc7765d93cc39575': (
        1109, 'e928a45794da3ab6da4b7dce9a69f5e97fb9e89b0aa96cdba904d9996428a819'),
    '72843cbd0a9922a424c57407ebc59f3f58cd5016': (
        1109, 'e928a45794da3ab6da4b7dce9a69f5e97fb9e89b0aa96cdba904d9996428a819'),
    'ef7465c350293509194be4f1f747a4dc7ce2f677': (
        1109, 'e928a45794da3ab6da4b7dce9a69f5e97fb9e89b0aa96cdba904d9996428a819'),
    '994ae4750cd2ddb051ee2399b744538df696b631': (
        1109, 'e928a45794da3ab6da4b7dce9a69f5e97fb9e89b0aa96cdba904d9996428a819'),
    '67ba1b0e516bb685dbbb84350f180715a0213077': (
        1109, 'e928a45794da3ab6da4b7dce9a69f5e97fb9e89b0aa96cdba904d9996428a819'),
    '76d7f0ab8996728e294665ef2c9dc3f8b84c6bed': (
        1109, 'e928a45794da3ab6da4b7dce9a69f5e97fb9e89b0aa96cdba904d9996428a819'),
}
WORLD_MODELS = {
    'assets/creative/lumo_world/meshy/market_stall.glb': (
        3894360, '1ae949b50fc26121c44ff3734eb1d3fd7f4ba5877afc77f1562e73f8a7e3e386'),
    'assets/creative/lumo_world/meshy/lumo_house.glb': (
        4998144, '15bea2db7cc6d5e840b6ed6216f4c90f8c110c6c379d6df7c9f2ed50467a12a7'),
}
ACTOR = 'assets/characters/lumo_nextgen_chat3/Lumo-Learning-Animated.glb'
ACTOR_IDENTITY = (6012864, '48801da4e10e297902d493c7d9dab6e2fac2800dd3ee6779d3f98ba6d17ffada')


def git_paths(repo, *args):
    output = subprocess.check_output(['git', *args, '-z'], cwd=repo)
    return {item for item in output.decode('utf-8').split('\0') if item}


def regular_file(repo, relative):
    path = repo / relative
    if path.is_symlink() or not path.is_file() or not path.resolve().is_relative_to(repo.resolve()):
        raise RuntimeError('Unsafe recovered import path: ' + relative)
    return path


def verified_model(repo, relative, identity, tracked):
    if relative not in tracked:
        raise RuntimeError('Recovered model is not tracked: ' + relative)
    raw = regular_file(repo, relative).read_bytes()
    if (len(raw), hashlib.sha256(raw).hexdigest()) != identity:
        raise RuntimeError('Recovered GLB identity mismatch: ' + relative)
    return raw


def png_payload(raw):
    # Permit only the GLB's zero to three alignment bytes after a complete PNG.
    normalized = raw.rstrip(b'\0')
    if (not 16 <= len(raw) <= 100_000_000 or len(raw) - len(normalized) > 3
            or not normalized.startswith(b'\x89PNG\r\n\x1a\n')
            or not normalized.endswith(b'IEND\xaeB\x60\x82')):
        raise RuntimeError('Invalid recovered embedded PNG')
    return normalized


def embedded_png(raw):
    if len(raw) < 28 or struct.unpack_from('<4sII', raw) != (b'glTF', 2, len(raw)):
        raise RuntimeError('Invalid recovered GLB header')
    size, kind = struct.unpack_from('<I4s', raw, 12)
    offset = 20 + size
    if kind != b'JSON' or size % 4 or offset + 8 > len(raw):
        raise RuntimeError('Invalid recovered GLB JSON chunk')
    try:
        doc = json.loads(raw[20:offset])
        images = doc['images']
        if (len(images) != 1 or images[0]['mimeType'] != 'image/png'
                or 'uri' in images[0] or len(doc['buffers']) != 1
                or 'uri' in doc['buffers'][0]):
            raise ValueError('Expected one embedded PNG and one internal buffer')
        view = doc['bufferViews'][images[0]['bufferView']]
        start, count = view.get('byteOffset', 0), view['byteLength']
        length, kind = struct.unpack_from('<I4s', raw, offset)
        used = doc['buffers'][0]['byteLength']
        if (kind != b'BIN\0' or offset + 8 + length != len(raw)
                or not 0 <= length - used <= 3 or view['buffer'] != 0
                or start < 0 or count <= 0 or start + count > used):
            raise ValueError('Invalid recovered GLB binary buffer view')
    except (KeyError, IndexError, TypeError, ValueError, struct.error) as exc:
        raise RuntimeError('Invalid recovered GLB embedded image') from exc
    return png_payload(raw[offset + 8 + start:offset + 8 + start + count])


def cleanup_recovered_imports(repo: Path, before: set[str], source: dict):
    """Validate the entire removal set, then restore only known byproducts.

    Called after export, so the generated PCK still contains the imported
    resources. The immutable model bytes, params and other sources must not
    change. Unknown revisions and unexpected files retain the dirty-tree gate.
    """
    if source.get('revision') not in NATIVE_ALLOWED_REVISIONS:
        return
    tracked = git_paths(repo, 'ls-files')
    generated = git_paths(repo, 'ls-files', '--others', '--exclude-standard') - before
    remove = []
    for relative, identity in WORLD_MODELS.items():
        name = str(Path(relative).with_name(Path(relative).stem + '_0.png'))
        if name not in generated:
            continue
        raw = verified_model(repo, relative, identity, tracked)
        output = regular_file(repo, name)
        if png_payload(output.read_bytes()) != embedded_png(raw):
            raise RuntimeError('Extracted World PNG differs from verified GLB: ' + name)
        remove.append(output)

    metadata_name = ACTOR + '.import'
    if metadata_name not in tracked:
        raise RuntimeError('Missing tracked learning actor import metadata')
    metadata = regular_file(repo, metadata_name)
    original = subprocess.check_output(['git', 'show', 'HEAD:' + metadata_name], cwd=repo)
    current = metadata.read_bytes()
    restore = current != original
    if source.get('revision') in PINNED_ACTOR_IMPORT_IDENTITIES:
        expected_identity = PINNED_ACTOR_IMPORT_IDENTITIES[source['revision']]
        if (len(original), hashlib.sha256(original).hexdigest()) != expected_identity:
            raise RuntimeError('Pinned learning actor import metadata identity mismatch')
        verified_model(repo, ACTOR, ACTOR_IDENTITY, tracked)
        if restore:
            difference = ''.join(difflib.unified_diff(
                original.decode('utf-8', errors='replace').splitlines(keepends=True),
                current.decode('utf-8', errors='replace').splitlines(keepends=True),
                fromfile='pinned UID-bearing import metadata',
                tofile='observed import metadata'))
            raise RuntimeError(
                'Pinned learning actor import metadata must remain byte-identical; '
                'the tracked UID cannot be regenerated or restored\n' + difference)
    elif restore:
        verified_model(repo, ACTOR, ACTOR_IDENTITY, tracked)
        # Godot generates the previously absent UID during the import. It must
        # be the only difference, at the exact expected position in [remap].
        normalized, count = re.subn(
            rb'(?m)(^type="PackedScene"\n)uid="uid://[a-z0-9]+"\n', rb'\1', current)
        if count != 1 or normalized != original or re.search(rb'(?m)^uid=', original):
            difference = ''.join(difflib.unified_diff(
                original.decode('utf-8', errors='replace').splitlines(keepends=True),
                current.decode('utf-8', errors='replace').splitlines(keepends=True),
                fromfile='pinned import metadata', tofile='observed import metadata'))
            raise RuntimeError('Unexpected learning actor import change; only generated UID is permitted\n' + difference)

    for path in remove:
        path.unlink()
        print('[LumoRecoveredImport] verified generated PNG removed:', path.relative_to(repo))
    if restore:
        metadata.write_bytes(original)
        print('[LumoRecoveredImport] restored original metadata after UID-only import change')
