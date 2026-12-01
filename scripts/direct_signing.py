"""Export and validate the public certificate of the separately controlled direct signing key."""
import hashlib
import os
from pathlib import Path
import re
import subprocess
from prepare_android import validate_store_signing
from verify_android_apk import find_java_tool

ROOT = Path(__file__).resolve().parents[1]
FAMILY = 'a6b1ef61bf59db4e0794c742aeb3b5506d130f4d21175c9975140e6acdb80702'

def preflight():
    validate_store_signing(ROOT, 'direct')
    expected = os.environ.get('LUMO_DIRECT_CERT_SHA256', '')
    if not re.fullmatch(r'[a-f0-9]{64}', expected) or expected == FAMILY:
        raise RuntimeError('Set the independently verified LUMO_DIRECT_CERT_SHA256 (not the public family certificate)')
    cert = subprocess.run([find_java_tool('keytool'), '-exportcert',
        '-keystore', os.environ['LUMO_DIRECT_STORE_FILE'], '-alias', os.environ['LUMO_DIRECT_KEY_ALIAS'],
        '-storepass:env', 'LUMO_DIRECT_STORE_PASSWORD'], check=True, stdout=subprocess.PIPE,
        stderr=subprocess.PIPE).stdout
    actual = hashlib.sha256(cert).hexdigest()
    if not cert or actual != expected:
        raise RuntimeError('Direct release signing certificate does not match the pinned fingerprint')
    return actual

if __name__ == '__main__':
    print(preflight())
