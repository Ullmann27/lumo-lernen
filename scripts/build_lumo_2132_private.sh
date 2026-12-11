#!/usr/bin/env bash
# Start this in the clean private LUMO host checkout on the owner's build host.
set -euo pipefail
umask 077
export BOT=true FLUTTER_SUPPRESS_ANALYTICS=true
export LUMO_LOCAL_ARM64=1 LUMO_SPLIT_PER_ABI=1
export LUMO_INTERNAL_PREMIUM_TEST=1 LUMO_INTERNAL_PREMIUM_LOCAL=1

if [[ "$(uname -s)" != Linux || "$(uname -m)" != x86_64 ]]; then
  printf 'STOP: Dieser LUMO-Bau braucht den geprüften Linux-x86_64-Host.\n' >&2
  printf 'Termux kann ihn per bestehendem SSH-Zugang ansteuern. Android-ARM64 ist das Ausgabeformat.\n' >&2
  exit 3
fi
root="$(git rev-parse --show-toplevel)"
cd "$root"
bash scripts/verify_internal_premium_candidate.sh 0.15.23 2132
bash scripts/portable-android.sh doctor

native_commit='bebaeada7c34967ebb70246d92e3b8bd87d04b07'
native_tree='c1649e58c8f5aa8dcea6b41ada6070a363853a03'
if [[ -z "${LUMO_PORTABLE_NATIVE_CHECKOUT:-}" ]]; then
  mkdir -p "$root/build"
  scratch="$(mktemp -d "$root/build/lumo-2132-native.XXXXXXXX")"
  export LUMO_PORTABLE_NATIVE_CHECKOUT="$scratch/lumo-godot"
  git clone --depth 1 --no-tags --single-branch \
    --branch integration/lumo-2131-premium-test-20261207 \
    https://gitlab.com/continuum-devicce-ai-group1/lumo-godot.git \
    "$LUMO_PORTABLE_NATIVE_CHECKOUT"
fi
[[ "$(git -C "$LUMO_PORTABLE_NATIVE_CHECKOUT" rev-parse --verify HEAD)" == "$native_commit" &&
   "$(git -C "$LUMO_PORTABLE_NATIVE_CHECKOUT" rev-parse --verify 'HEAD^{tree}')" == "$native_tree" ]] ||
  { echo 'STOP: Der Godot-Checkout stimmt nicht mit dem unveränderlichen Pin überein.' >&2; exit 3; }

bash scripts/portable-android.sh preview-apk
(cd dist && sha256sum --check SHA256SUMS.txt)
python3 - <<'PY'
import hashlib
import json
from pathlib import Path
from zipfile import ZipFile

dist = Path('dist')
proof = json.loads((dist / 'APK-VERIFICATION.json').read_text())
apk = dist / 'Lumo-Lernen-Neu.apk'
if (proof['package'] != 'dev.ullmann.lumo.lumo_lernen.coachpreview'
        or proof['versionName'] != '0.15.23' or proof['versionCode'] != 2132
        or proof['abis'] != ['arm64-v8a']
        or proof['signingCertificateSha256'] !=
        'a6b1ef61bf59db4e0794c742aeb3b5506d130f4d21175c9975140e6acdb80702'):
    raise SystemExit('Die APK ist nicht der erwartete signierte ARM64-Testbuild 2132.')
with ZipFile(apk) as archive:
    music = archive.read('assets/flutter_assets/assets/audio/music/lumo_menu_sanfte_reise.m4a')
    if hashlib.sha256(music).hexdigest() != '381c04246652ca716c5389c870033120f5e3f2ab1fd8745cf92b462a78965f06':
        raise SystemExit('Die APK enthält nicht das geprüfte ruhige Musikstück.')
    app = archive.read('lib/arm64-v8a/libapp.so')
    for label in ('Testkauf simulieren', 'OpenAI im Testanruf'):
        if label.encode() not in app and label.encode('utf-16-le') not in app:
            raise SystemExit('Interner Premium-Test nicht in der APK gefunden: ' + label)
print('APK 2132, ARM64, Testsignatur, neue Musik und Premium-Schalter verifiziert.')
print('SHA256:', proof['sha256'])
print('Ausgabe: dist/candidates/. Geräteprüfung und Veröffentlichung wurden nicht ausgeführt.')
PY
