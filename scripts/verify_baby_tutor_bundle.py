"""Verify the offline tutor against the exact Flutter checkout during APK assembly."""
import argparse
import hashlib
import json
from pathlib import Path
from zipfile import ZipFile

ASSETS = Path(__file__).resolve().parents[1] / 'assets' / 'baby_tutor'
PREFIX = 'assets/flutter_assets/assets/baby_tutor/'
LINES = ('intro', 'bridge', 'rest', 'wrong', 'right')
FILES = ('mesh.json', 'albedo.webp', 'cues.json', 'motion.bin', 'motion.json',
         'meshy_motion.bin', 'meshy_motion.json', *(f'{line}.m4a' for line in LINES))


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
        voice = source.parent / 'audio/voice/lumo_free'
        for filename in ('catalog.json', 'free_57095e4a09c0153e.m4a',
                         'free_2b597d03e17ad7a9.m4a', 'free_7ba842cc5b4307a4.m4a',
                         'free_715eefc8087305e8.m4a', 'free_c509e419962dc69f.m4a',
                         'free_552ae2e796b394fc.m4a'):
            key = 'assets/audio/voice/lumo_free/' + filename
            member = 'assets/flutter_assets/' + key
            original = (voice / filename).read_bytes()
            if members.count(member) != 1 or archive.read(member) != original:
                raise ValueError(f'Packaged workshop voice differs: {filename}')
            checked[key] = {'bytes': len(original), 'sha256': hashlib.sha256(original).hexdigest()}
    return {'path': PREFIX, 'files': checked}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('apk', type=Path)
    print(json.dumps(verify(parser.parse_args().apk), indent=2))
