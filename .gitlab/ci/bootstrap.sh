#!/usr/bin/env bash
set -euo pipefail
source /etc/os-release
test "$ID" = ubuntu
test "$VERSION_ID" = 24.04
test "${CI_PROJECT_ID:-}" = 88341389
test "$(uname -m)" = x86_64
test -s /etc/apt/sources.list.d/ubuntu.sources
options=(-o Dir::Etc::sourcelist=/etc/apt/sources.list.d/ubuntu.sources
         -o Dir::Etc::sourceparts=- -o Acquire::Retries=3 -o APT::Get::List-Cleanup=0)
if [ "$(id -u)" -eq 0 ]; then
  apt-get "${options[@]}" update -qq
  DEBIAN_FRONTEND=noninteractive apt-get "${options[@]}" install -y \
    ca-certificates curl git unzip xz-utils zip python3 python3-venv sudo jq \
    fontconfig fonts-noto-color-emoji libglu1-mesa libgl1 libegl1 libx11-6 libxcursor1 libxrandr2 \
    libxinerama1 libxi6 libasound2t64 libpulse0
else
  bash scripts/install_ubuntu_ci_packages.sh ca-certificates curl git unzip \
    xz-utils zip python3 python3-venv jq fontconfig fonts-noto-color-emoji libglu1-mesa libgl1 libegl1 \
    libx11-6 libxcursor1 libxrandr2 libxinerama1 libxi6 libasound2t64 libpulse0
fi
test -s /usr/share/fonts/truetype/noto/NotoColorEmoji.ttf
python3 -m venv .ci-tools/python
.ci-tools/python/bin/python -m pip install --disable-pip-version-check PyYAML==6.0.3
java -version
javac -version
df -h "$CI_PROJECT_DIR"
