#!/usr/bin/env bash
# Build a separately signed direct-sale APK. Never uploads or publishes.
set -euo pipefail
# Automated local/CI builds need no cloud metadata or analytics requests.
export BOT=true FLUTTER_SUPPRESS_ANALYTICS=true

usage() {
  cat <<'HELP'
Usage: scripts/build_direct_apk.sh [--output-dir NEW_DIRECTORY]
       [--godot EXECUTABLE | --native-candidate DIRECTORY --godot-source DIRECTORY]
Use a fresh dedicated checkout. Requires external LUMO_DIRECT_STORE_FILE,
LUMO_DIRECT_STORE_PASSWORD, LUMO_DIRECT_KEY_ALIAS, LUMO_DIRECT_KEY_PASSWORD
and pinned LUMO_DIRECT_CERT_SHA256. Never use the public family test key.
Builds ARM64 release APK; does not publish. Existing native inputs are read-only.
HELP
}

fail() {
  printf 'Direct build rejected: %s\n' "$1" >&2
  exit 1
}

require_value() {
  [[ "$#" -ge 2 && -n "$2" && "$2" != --* ]] ||
    fail "$1 requires a value"
}

output_dir=""
godot="godot"
godot_supplied=0
native_candidate=""
godot_source=""
distribution="direct"
distribution_label="Direct"
provenance_name="DIRECT-APK-PROVENANCE.json"
while [[ "$#" -gt 0 ]]; do
  case "$1" in
    --output-dir)
      require_value "$@"
      [[ -z "$output_dir" ]] || fail "duplicate --output-dir"
      output_dir="$2"
      shift 2
      ;;
    --godot)
      require_value "$@"
      [[ "$godot_supplied" -eq 0 ]] || fail "duplicate --godot"
      godot="$2"
      godot_supplied=1
      shift 2
      ;;
    --native-candidate)
      require_value "$@"
      [[ -z "$native_candidate" ]] || fail "duplicate --native-candidate"
      native_candidate="$2"
      shift 2
      ;;
    --godot-source)
      require_value "$@"
      [[ -z "$godot_source" ]] || fail "duplicate --godot-source"
      godot_source="$2"
      shift 2
      ;;
    --help|-h)
      usage
      exit 0
      ;;
    *) fail "unknown argument: $1" ;;
  esac
done
if [[ -n "$native_candidate" || -n "$godot_source" ]]; then
  [[ -n "$native_candidate" && -n "$godot_source" ]] ||
    fail "--native-candidate and --godot-source must be supplied together"
  [[ "$godot_supplied" -eq 0 ]] ||
    fail "--godot is only valid for a fresh native export"
fi
for value in "$output_dir" "$godot" "$native_candidate" "$godot_source"; do
  [[ "$value" != *$'\n'* && "$value" != *$'\r'* ]] ||
    fail "paths and executable names must not contain line breaks"
done

command -v python3 >/dev/null || fail "python3 is required"
command -v git >/dev/null || fail "git is required"
export PYTHONDONTWRITEBYTECODE=1
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
# Resolve user paths against the original working directory before changing it.
if [[ -n "$output_dir" ]]; then
  output_dir="$(python3 - "$output_dir" "$root" <<'PY'
from pathlib import Path
import sys
supplied = Path(sys.argv[1])
root = Path(sys.argv[2]).resolve()
if supplied.exists() or supplied.is_symlink():
    raise SystemExit("Direct build rejected: output directory already exists")
destination = supplied.resolve()
if destination.is_relative_to(root) and not destination.is_relative_to(root / "dist"):
    raise SystemExit("Direct build rejected: output inside source/build paths is not allowed")
if not destination.parent.is_dir():
    raise SystemExit("Direct build rejected: output parent directory must already exist")
print(destination)
PY
)"
fi
if [[ "$godot" == */* ]]; then
  godot="$(python3 -c 'from pathlib import Path; import sys; print(Path(sys.argv[1]).resolve())' "$godot")"
fi
if [[ -n "$native_candidate" ]]; then
  resolve_input_directory() {
    python3 - "$1" "$2" <<'PY'
from pathlib import Path
import sys
try:
    path = Path(sys.argv[1]).resolve(strict=True)
except (OSError, RuntimeError):
    raise SystemExit('Direct build rejected: ' + sys.argv[2] + ' must be an existing directory')
if not path.is_dir():
    raise SystemExit('Direct build rejected: ' + sys.argv[2] + ' must be an existing directory')
print(path)
PY
  }
  native_candidate="$(resolve_input_directory "$native_candidate" --native-candidate)"
  godot_source="$(resolve_input_directory "$godot_source" --godot-source)"
  # Never place Android outputs or our disposable work directory inside the
  # caller's source/candidate. Cleanup owns only the later mktemp directory.
  python3 - "$root" "$output_dir" "$godot_source" "$native_candidate" <<'PY'
from pathlib import Path
import os
import sys
root = Path(sys.argv[1])
destination = Path(sys.argv[2]) if sys.argv[2] else root / 'dist'
staging = Path(os.environ.get('TMPDIR') or '/tmp').resolve()
for protected in map(Path, sys.argv[3:]):
    if protected.is_relative_to(root) or root.is_relative_to(protected):
        raise SystemExit('Direct build rejected: native inputs and host checkout must be disjoint')
    if any(path.is_relative_to(protected) for path in (destination, staging)):
        raise SystemExit('Direct build rejected: build outputs must stay outside native inputs')
PY
fi
# Ignored output paths can alias caller-owned inputs even when the checkout
# and both input roots are disjoint. Check every existing generated subtree
# without following links, before any preparation or Flutter command.
python3 - "$root" "$output_dir" <<'PY'
from pathlib import Path
import os
import sys

root = Path(sys.argv[1]).resolve(strict=True)

def require_local_path(path):
    if path.is_symlink():
        raise SystemExit('Direct build rejected: generated build paths must not contain symbolic links: '
                         + str(path.relative_to(root)))
    if not path.resolve().is_relative_to(root):
        raise SystemExit('Direct build rejected: generated build path leaves the host checkout')

def scan_error(error):
    raise error

try:
    for name in ('android', 'build', 'build-proof', '.dart_tool'):
        tree = root / name
        require_local_path(tree)
        if not tree.exists():
            continue
        if not tree.is_dir():
            raise SystemExit('Direct build rejected: generated build root must be a directory: ' + name)
        for directory, directories, files in os.walk(tree, followlinks=False, onerror=scan_error):
            for entry in directories + files:
                require_local_path(Path(directory) / entry)
    for name in ('.flutter-plugins', '.flutter-plugins-dependencies', '.packages', '.metadata'):
        metadata = root / name
        require_local_path(metadata)
        if metadata.exists() and not metadata.is_file():
            raise SystemExit('Direct build rejected: generated Flutter metadata must be a file: ' + name)
    if not sys.argv[2]:
        require_local_path(root / 'dist')
except (OSError, RuntimeError) as error:
    raise SystemExit('Direct build rejected: cannot inspect generated build paths: ' + str(error))
PY
cd -- "$root"

require_clean_sources() {
  if ! git diff --quiet HEAD --; then
    fail "tracked source differs from the candidate commit"
  fi
  if [[ -n "$(git ls-files --others --exclude-standard -- lib assets scripts tools config)" ]]; then
    fail "untracked files in build source paths must be committed or moved out"
  fi
}
require_clean_sources

# Store provenance is tied to the committed pubspec version. Family-build
# environment overrides must not silently produce another store candidate.
version_values="$(python3 - <<'PY'
import os
from pathlib import Path
import sys
sys.path.insert(0, str(Path('scripts').resolve()))
from build_version import resolve_version
try:
    pubspec = Path('pubspec.yaml').read_text()
    expected = resolve_version(pubspec, {})
    requested = resolve_version(pubspec, os.environ)
except ValueError as error:
    raise SystemExit(f'Direct build rejected: {error}') from error
if requested != expected:
    raise SystemExit('Direct build rejected: version overrides must match committed pubspec.yaml')
print(*expected)
PY
)"
read -r lumo_version_name lumo_build_number <<< "$version_values"

# This must precede Flutter, mkdir, scaffold generation, pip, pub and native/model
# downloads. The verifier rejects missing/invalid external upload signing.
certificate="$(python3 scripts/direct_signing.py)"

command -v flutter >/dev/null || fail "flutter is required"
command -v curl >/dev/null || fail "curl is required for the pinned voice model"
if [[ -z "$native_candidate" ]]; then
  godot="$(command -v "$godot")" || fail "the requested Godot executable is unavailable"
  [[ -x "$godot" ]] || fail "the requested Godot executable is not executable"
fi

# Flutter APK build has no per-command build-dir option. Do not change a user's
# global Flutter configuration or accidentally select a stale default output.
flutter_config="$(flutter config --machine)"
python3 -c '
import json, sys
try:
    config = json.load(sys.stdin)
except (ValueError, TypeError):
    raise SystemExit("Direct build rejected: invalid Flutter configuration response")
if not isinstance(config, dict) or config.get("build-dir") not in (None, "build"):
    raise SystemExit("Direct build rejected: a dedicated checkout with default Flutter build-dir is required")
' <<< "$flutter_config"

shopt -s nullglob
apk_directory="$root/build/app/outputs/flutter-apk"
previous_apks=("$apk_directory"/*.apk)
[[ "${#previous_apks[@]}" -eq 0 ]] ||
  fail "release APK output already exists; use a fresh dedicated checkout"

source_commit="$(git rev-parse --short=12 HEAD)"
work_dir=""
created_output=0
cleanup() {
  local status="$?"
  if [[ "$status" -ne 0 && "$created_output" -eq 1 ]]; then
    rm -f -- "$output_dir/$provenance_name" "$output_dir/Lumo-Lernen-Direct.apk" "$output_dir/SHA256SUMS.txt"
    printf '%s build failed; no approved commercial APK was exported.\n' "$distribution_label" >&2
  fi
  if [[ -n "$work_dir" ]]; then
    rm -rf -- "$work_dir"
  fi
  exit "$status"
}
trap cleanup EXIT
if [[ -z "$output_dir" ]]; then
  [[ ! -L "$root/dist" ]] || fail "dist must not be a symbolic link"
  mkdir -p -- "$root/dist"
  output_dir="$(mktemp -d "$root/dist/$distribution-$source_commit.XXXXXXXX")"
else
  mkdir -- "$output_dir"
fi
created_output=1
work_dir="$(mktemp -d "${TMPDIR:-/tmp}/lumo-$distribution-build.XXXXXXXX")"

if [[ ! -d android ]]; then
  flutter create --no-pub --project-name lumo_lernen --platforms=android \
    --org dev.ullmann.lumo "$work_dir/scaffold"
  cp -a -- "$work_dir/scaffold/android" android
fi
require_clean_sources
python3 scripts/prepare_android.py --distribution "$distribution"
python3 scripts/prepare_embedded_games.py
python3 scripts/prepare_offline_voice.py
python3 -m venv "$work_dir/icon-tools"
"$work_dir/icon-tools/bin/python" -m pip install --disable-pip-version-check \
  --only-binary=:all: -r scripts/requirements-icons.txt
"$work_dir/icon-tools/bin/python" -m unittest discover -s scripts/icon_tests -v
"$work_dir/icon-tools/bin/python" scripts/prepare_launcher_icons.py \
  --report-dir "$output_dir"
if [[ -n "$native_candidate" ]]; then
  # This is the existing strict importer, not the mutating fresh-export path.
  # Import rejection is fatal; do not silently fetch or rebuild a candidate.
  python3 scripts/export_embedded_game.py --repo "$godot_source" \
    --native-candidate "$native_candidate"
else
  # Fresh export may fetch/checkout a pin; give it only our private directory.
  python3 scripts/export_embedded_game.py --repo "$work_dir/godot-source" --godot "$godot"
fi
flutter pub get --enforce-lockfile
require_clean_sources
flutter build apk --no-pub --release \
  --target-platform android-arm64 \
  --build-number "$lumo_build_number" --build-name "$lumo_version_name" \
  --dart-define=LUMO_BUILD_NUMBER="$lumo_build_number" \
  --dart-define=LUMO_VERSION_NAME="$lumo_version_name"
require_clean_sources

apks=("$apk_directory"/*.apk)
[[ "${#apks[@]}" -eq 1 ]] || fail "expected exactly one newly built release APK"
source_apk="${apks[0]}"
[[ "${source_apk##*/}" == app-release.apk && -f "$source_apk" && -s "$source_apk" && ! -L "$source_apk" ]] || fail "invalid release APK"
python3 scripts/verify_unified_apk.py "$source_apk" --abi arm64-v8a --direct-certificate "$certificate" > "$output_dir/$provenance_name"
destination="$output_dir/Lumo-Lernen-Direct.apk"
cp -- "$source_apk" "$destination"
python3 - "$output_dir/$provenance_name" "$destination" <<'PY'
import hashlib, json, subprocess, sys
from pathlib import Path
report, apk = map(Path, sys.argv[1:])
data = json.loads(report.read_text())
with apk.open('rb') as stream:
    if hashlib.file_digest(stream, 'sha256').hexdigest() != data['sha256']:
        raise SystemExit('APK changed during delivery copy')
data['flutter_source_commit'] = subprocess.check_output(['git', 'rev-parse', 'HEAD'], text=True).strip()
data['distribution'] = 'direct'
report.write_text(json.dumps(data, indent=2) + '\n')
PY
(cd "$output_dir" && sha256sum Lumo-Lernen-Direct.apk > SHA256SUMS.txt)
require_clean_sources
printf '%s APK and verification report: %s\n' "$distribution_label" "$output_dir"
