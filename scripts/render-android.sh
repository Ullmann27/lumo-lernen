#!/usr/bin/env bash
# Render builds the existing ARM64 preview. Device acceptance stays explicit.
set -Eeuo pipefail
umask 077
export BOT=true CI=true FLUTTER_SUPPRESS_ANALYTICS=true
export PYTHONDONTWRITEBYTECODE=1 LUMO_LOCAL_ARM64=1 LUMO_NDK_DISPOSABLE_RUNNER=1
root="$(git rev-parse --show-toplevel)"
cd "$root"
head="$(git rev-parse HEAD)"
[[ "${RENDER_GIT_COMMIT:-}" == "$head" ]] || { echo 'Render checkout identity mismatch' >&2; exit 2; }
[[ -z "$(git status --porcelain --untracked-files=normal)" ]] || { echo 'Build source must be clean' >&2; exit 2; }
[[ "$(uname -m)" == x86_64 && "$(uname -s)" == Linux ]] || exit 2

# This directory contains only replaceable build tools, never owner source/keys.
cache="${LUMO_RENDER_CACHE:-/opt/render/project/.cache/lumo-android}"
mkdir -p "$cache"
cache="$(cd "$cache" && pwd -P)"
case "$cache/" in "$root/"*) echo 'Tool cache must be outside source' >&2; exit 2;; esac
scratch="$(mktemp -d /tmp/lumo-render.XXXXXXXX)"
trap 'rm -rf -- "$scratch"' EXIT
export JAVA_HOME="$cache/jdk17" ANDROID_HOME="$cache/android"
export ANDROID_SDK_ROOT="$ANDROID_HOME" GRADLE_USER_HOME="$cache/gradle"
export RUNNER_TEMP="$scratch" TMPDIR="$scratch"
export PATH="$JAVA_HOME/bin:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$cache/flutter/bin:$scratch/bin:$PATH"
mkdir -p "$scratch/bin" "$GRADLE_USER_HOME"
# Same bounded Gradle resources as the reviewed GitLab provider adapter.
printf '%s\n' 'org.gradle.jvmargs=-Xmx4G -XX:MaxMetaspaceSize=1G -XX:ReservedCodeCacheSize=256m -XX:+HeapDumpOnOutOfMemoryError' 'org.gradle.workers.max=2' > "$GRADLE_USER_HOME/gradle.properties"

download() {
  local url="$1" digest="$2" target="$3"
  if [[ -f "$target" ]] && printf '%s  %s\n' "$digest" "$target" | sha256sum -c --quiet; then return; fi
  curl -fLsS --retry 2 --connect-timeout 30 --max-time 900 "$url" -o "$target.part"
  printf '%s  %s\n' "$digest" "$target.part" | sha256sum -c --quiet
  mv "$target.part" "$target"
}
if [[ ! -x "$JAVA_HOME/bin/javac" ]]; then
  download 'https://github.com/adoptium/temurin17-binaries/releases/download/jdk-17.0.21.1%2B2/OpenJDK17U-jdk_x64_linux_hotspot_17.0.21.1_2.tar.gz' \
    0b0ac5eab6db6abaec68c9913bcddb31321e5da411c45073d520d9c125e6f7b4 "$scratch/jdk.tgz"
  mkdir -p "$scratch/jdk"
  tar -xzf "$scratch/jdk.tgz" -C "$scratch/jdk" --strip-components=1
  mv "$scratch/jdk" "$JAVA_HOME"
  rm "$scratch/jdk.tgz"
fi
java -version 2>&1 | grep -F '17.0.21' >/dev/null

if [[ ! -x "$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager" ]]; then
  download https://dl.google.com/android/repository/commandlinetools-linux-15859902_latest.zip \
    4e4c464f145a7512b57d088ac6c278c03c9eea610886b35a5e0804e74eedf583 "$scratch/cli.zip"
  unzip -q "$scratch/cli.zip" -d "$scratch/cli"
  mkdir -p "$ANDROID_HOME/cmdline-tools"
  mv "$scratch/cli/cmdline-tools" "$ANDROID_HOME/cmdline-tools/latest"
  rm "$scratch/cli.zip"
fi
grep -E '^Pkg.Revision[[:space:]]*=[[:space:]]*22\.0[[:space:]]*$' "$ANDROID_HOME/cmdline-tools/latest/source.properties" >/dev/null
# Equivalent to the existing unattended CI toolchain setup; checks sdkmanager's exit.
python3 - <<'PY'
import os, subprocess
sdk = os.environ['ANDROID_HOME']
subprocess.run(['sdkmanager', '--sdk_root='+sdk, '--licenses'], input='y\n'*100,
               text=True, check=True)
subprocess.run(['sdkmanager', '--sdk_root='+sdk, '--install', 'platforms;android-36',
                'build-tools;36.0.0', 'platform-tools'], input='y\n'*100,
               text=True, check=True)
PY
if [[ ! -d "$cache/flutter/.git" ]]; then
  git clone --depth 1 --single-branch --branch 3.44.9 https://github.com/flutter/flutter.git "$scratch/flutter"
  [[ "$(git -C "$scratch/flutter" rev-parse HEAD)" == 6b182d2c7585eba26d4edce0f97630effd256c33 ]]
  mv "$scratch/flutter" "$cache/flutter"
fi
[[ "$(git -C "$cache/flutter" rev-parse HEAD)" == 6b182d2c7585eba26d4edce0f97630effd256c33 ]]
git -C "$cache/flutter" diff --quiet HEAD --
if ! command -v rg >/dev/null; then
  (cd "$scratch" && apt-get download ripgrep && dpkg-deb -x ripgrep_*.deb rg)
  ln -s "$scratch/rg/usr/bin/rg" "$scratch/bin/rg"
fi
flutter config --no-analytics
flutter precache --android
df -h "$root"
bash scripts/portable-android.sh preview-apk
python3 scripts/publish_render_preview.py --expected-commit "$head"
