#!/usr/bin/env bash
set -euo pipefail
# This is an automated build. Skip Flutter's cloud-metadata bot autodetection.
export BOT=true FLUTTER_SUPPRESS_ANALYTICS=true
local_arm64="${LUMO_LOCAL_ARM64-0}"
case "$local_arm64" in
  0|1) ;;
  *) echo 'LUMO_LOCAL_ARM64 must be 0 or 1' >&2; exit 1 ;;
esac
split_apks="${LUMO_SPLIT_PER_ABI-0}"
case "$split_apks" in
  0|1) ;;
  *) echo 'LUMO_SPLIT_PER_ABI must be 0 or 1' >&2; exit 1 ;;
esac
target_platforms=android-arm64,android-x64
release_abis=(arm64-v8a x86_64)
gradle_local_arm64=false
if [ "$local_arm64" = 1 ]; then
  if [ "${LUMO_SPLIT_PER_ABI+x}" = x ] && [ "$split_apks" = 0 ]; then
    echo 'LUMO_LOCAL_ARM64=1 conflicts with LUMO_SPLIT_PER_ABI=0' >&2
    exit 1
  fi
  split_apks=1
  target_platforms=android-arm64
  release_abis=(arm64-v8a)
  gradle_local_arm64=true
fi
if [ "${ORG_GRADLE_PROJECT_lumoLocalArm64+x}" = x ] &&
   [ "$ORG_GRADLE_PROJECT_lumoLocalArm64" != "$gradle_local_arm64" ]; then
  echo 'Gradle lumoLocalArm64 property conflicts with LUMO_LOCAL_ARM64' >&2
  exit 1
fi
# The preflight and Flutter's real Gradle invocation must use the same profile.
export ORG_GRADLE_PROJECT_lumoLocalArm64="$gradle_local_arm64"
require_clean_sources() {
  if ! git diff --quiet HEAD --; then
    echo 'Build rejected: tracked source differs from the candidate commit.' >&2
    git diff HEAD --name-status >&2
    exit 1
  fi
}
require_clean_sources
# Maven Central throttles shared CI addresses (HTTP 404 + Retry-After or 429);
# that broke Flutter's Kotlin plugin resolution in Actions run 38896179742.
# On CI, resolve Maven Central artifacts through Google's official mirror
# first. Declared repositories and all versions stay unchanged as fallback.
if [ "${CI:-}" = true ] || [ "${LUMO_GRADLE_CENTRAL_MIRROR:-0}" = 1 ]; then
  gradle_init_dir="${GRADLE_USER_HOME:-$HOME/.gradle}/init.d"
  mkdir -p "$gradle_init_dir"
  cp scripts/gradle/lumo-maven-central-mirror.init.gradle "$gradle_init_dir/"
  sha256sum "$gradle_init_dir/lumo-maven-central-mirror.init.gradle"
fi
# Adresse der Familien-Website für den Knopf „Anleitung auf der Website“.
# Leer: Die App zeigt den Knopf nicht. Gesetzt: nur eine https-Adresse, die der
# Eigentümer für genau diesen Bau freigegeben hat. Kein Standardwert im Skript.
lumo_website_url="${LUMO_WEBSITE_URL:-}"
case "$lumo_website_url" in
  ""|https://?*) ;;
  *) echo "LUMO_WEBSITE_URL muss leer sein oder mit https:// beginnen" >&2; exit 1 ;;
esac
version_values=$(python3 scripts/build_version.py)
read -r lumo_version_name lumo_build_number <<< "$version_values"
if [ ! -d android ]; then
  # A Flutter scaffold may replace dependency metadata even with --no-pub.
  # Generate outside this repository and copy ONLY its native Android host.
  host_scaffold="$(mktemp -d "${TMPDIR:-/tmp}/lumo-host.XXXXXXXX")"
  trap 'rm -rf "$host_scaffold"' EXIT
  flutter create --no-pub --project-name lumo_lernen --platforms=android \
    --org dev.ullmann.lumo "$host_scaffold/scaffold"
  cp -a "$host_scaffold/scaffold/android" android
fi
require_clean_sources
python3 scripts/prepare_android.py --side-by-side
python3 scripts/prepare_embedded_games.py
python3 scripts/prepare_offline_voice.py
# Isolated build-only image tooling; no global pip or app dependency changes.
python3 -m venv build/lumo-icon-tools
build/lumo-icon-tools/bin/python -m pip install --disable-pip-version-check \
  --only-binary=:all: -r scripts/requirements-icons.txt
build/lumo-icon-tools/bin/python -m unittest discover -s scripts/icon_tests -v
build/lumo-icon-tools/bin/python scripts/prepare_launcher_icons.py
python3 scripts/export_embedded_game.py "${@}"
flutter pub get --enforce-lockfile
require_clean_sources
premium_options=()
case "${LUMO_INTERNAL_PREMIUM_TEST:-0}" in
  0) ;;
  1)
    if [ "${CI_PROJECT_ID:-}" != 88341389 ] ||
       [ "${CI_COMMIT_BRANCH:-}" != "integration/lumo-2131-premium-test-20261207" ]; then
      echo 'Internal Premium is only allowed on the reserved private GitLab test branch.' >&2
      exit 1
    fi
    premium_options+=(--dart-define=LUMO_INTERNAL_PREMIUM_TEST=true)
    ;;
  *) echo 'LUMO_INTERNAL_PREMIUM_TEST must be 0 or 1' >&2; exit 1 ;;
esac
split_options=()
if [ "$split_apks" = 1 ]; then
  split_options+=(--split-per-abi)
  # Validate the actual fully configured Gradle outputs before compiling.
  # This is a configuration-only task: no second Flutter/native APK build.
  (cd android && ./gradlew :app:verifyLumoSplitVersionCodes \
    -Psplit-per-abi=true "-Ptarget-platform=$target_platforms" \
    "-PlumoLocalArm64=$gradle_local_arm64")
fi
flutter build apk --no-pub --release --target-platform "$target_platforms" \
  "${split_options[@]}" "${premium_options[@]}" \
  --build-number "$lumo_build_number" --build-name "$lumo_version_name" \
  --dart-define=LUMO_BUILD_NUMBER="$lumo_build_number" \
  --dart-define=LUMO_VERSION_NAME="$lumo_version_name" \
  --dart-define=LUMO_WEBSITE_URL="$lumo_website_url" \
  --dart-define=LUMO_SIDE_BY_SIDE=true
require_clean_sources
mkdir -p dist
write_provenance() {
python3 scripts/verify_baby_tutor_bundle.py "$1/Lumo-Lernen-Neu.apk" > "$1/BABY-TUTOR-ASSETS.json"
python3 - "$1" <<'PY'
import json
import subprocess
import sys
from pathlib import Path
directory = Path(sys.argv[1])
info = json.loads((directory / 'APK-VERIFICATION.json').read_text())
info['flutter_source_commit'] = subprocess.check_output(['git', 'rev-parse', 'HEAD'], text=True).strip()
info['tracked_source_clean'] = not subprocess.check_output(['git', 'status', '--porcelain', '--untracked-files=no'], text=True).strip()
if not info['tracked_source_clean']:
    raise RuntimeError('Source changed after build; refuse candidate provenance')
info['launcher'] = json.loads(Path('dist/LAUNCHER-RESOURCES.json').read_text())
(directory / 'BUILD-PROVENANCE.json').write_text(json.dumps(info, indent=2) + '\n')
PY
}
if [ "$split_apks" = 1 ]; then
  for abi in "${release_abis[@]}"; do
    destination=dist
    if [ "$abi" = x86_64 ]; then destination=dist/x86_64; fi
    mkdir -p "$destination"
    source_apk="build/app/outputs/flutter-apk/app-${abi}-release.apk"
    python3 scripts/verify_unified_apk.py "$source_apk" --abi "$abi" \
      | tee "$destination/APK-VERIFICATION.json"
    cp "$source_apk" "$destination/Lumo-Lernen-Neu.apk"
    (cd "$destination" && sha256sum Lumo-Lernen-Neu.apk > SHA256SUMS.txt)
    write_provenance "$destination"
  done
else
  python3 scripts/verify_unified_apk.py build/app/outputs/flutter-apk/app-release.apk \
    | tee dist/APK-VERIFICATION.json
  cp build/app/outputs/flutter-apk/app-release.apk dist/Lumo-Lernen-Neu.apk
  (cd dist && sha256sum Lumo-Lernen-Neu.apk > SHA256SUMS.txt)
  write_provenance dist
fi
