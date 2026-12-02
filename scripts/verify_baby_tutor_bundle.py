"""Verify the offline tutor against the exact Flutter checkout during APK assembly."""
import argparse
import hashlib
import json
from pathlib import Path
from zipfile import ZipFile

ASSETS = Path(__file__).resolve().parents[1] / 'assets' / 'baby_tutor'
PREFIX = 'assets/flutter_assets/assets/baby_tutor/'
LINES = ('intro', 'bridge', 'rest', 'wrong', 'right')
FILES = ('mesh.json', 'albedo.webp', 'cues.json', *(f'{line}.m4a' for line in LINES))


def verify(apk: Path, source: Path = ASSETS) -> dict:
    checked = {}
    with ZipFile(apk) as archive:
        members = archive.namelist()
        for filename in FILES:
            member = PREFIX + filename
            if members.count(member) != 1:
                raise ValueError(f'Expected exactly one offline tutor asset: {member}')
            original = (source / filename).read_bytes()
            if not original or archive.read(member) != original:
                raise ValueError(f'Packaged tutor asset differs from the checkout: {filename}')
            checked[filename] = {
                'bytes': len(original),
                'sha256': hashlib.sha256(original).hexdigest(),
            }
    return {'path': PREFIX, 'files': checked}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('apk', type=Path)
    print(json.dumps(verify(parser.parse_args().apk), indent=2))
