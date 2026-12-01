#!/usr/bin/env python3
"""Rebuild the original standalone V6, reusing the immutable GitHub V4 media."""
import argparse
import hashlib
import re
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
BASE_BLOB = "3fd72eceb74cd3de5529b156e940096da51b88ca"
TEMPLATE_SHA = "6370aa5c8f7d51ba4c69dbf2aca2da8c4a16e6adc18b5c205cc627c301a99f26"
EXPECTED_SHA = "71295a170827909d8fee485e9b29bf4d501af04cbba90131ddf322715e633d6a"
def digest(data):
    return hashlib.sha256(data).hexdigest()

def restore(output):
    template = (HERE / "website.template.html").read_bytes()
    if digest(template) != TEMPLATE_SHA:
        raise ValueError("V6 template checksum mismatch")
    original = subprocess.check_output(["git", "cat-file", "blob", BASE_BLOB], cwd=HERE)
    media = {digest(line): line for line in original.split(b"\n") if len(line) > 50000}
    def replace(match):
        key = match.group(1).decode("ascii")
        if key not in media:
            raise ValueError("Missing original media: " + key)
        return media[key]
    result, count = re.subn(rb"@@LUMO-BLOB-([a-f0-9]{64})@@", replace, template)
    if count != 4 or len(result) != 6404139 or digest(result) != EXPECTED_SHA:
        raise ValueError("V6 reconstruction does not match the authorized original")
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_bytes(result)
    print(f"{output}: {len(result)} bytes; SHA256 {digest(result)}")

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    restore(parser.parse_args().output)
