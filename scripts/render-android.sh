#!/usr/bin/env bash
# Render-only adapter; build the unmodified canonical candidate in a fresh worktree.
set -Eeuo pipefail
umask 077
readonly canonical=1407cb669dbd7f3d115bd8ed2457649fdc6d93a0
readonly canonical_tree=6ec45364d64609b6726f9d603284f0faed8e0dd4
root="$(git --no-replace-objects rev-parse --show-toplevel)"
cd "$root"
deployment="$(git --no-replace-objects rev-parse HEAD)"
[[ "$(printenv RENDER_GIT_COMMIT || true)" == "$deployment" ]] || { echo 'Render adapter checkout mismatch' >&2; exit 2; }
[[ "$(git hash-object --no-filters scripts/render-android.sh)" == "$(git --no-replace-objects rev-parse "$deployment:scripts/render-android.sh")" ]] || { echo 'Render adapter bytes differ from deployment blob' >&2; exit 2; }
if ! git --no-replace-objects cat-file -e "$canonical^{commit}" 2>/dev/null; then
  git --no-replace-objects fetch --no-tags --depth=1 https://github.com/Ullmann27/lumo-lernen.git "$canonical"
fi
[[ "$(git --no-replace-objects rev-parse "$canonical^{tree}")" == "$canonical_tree" ]] || { echo 'Canonical tree mismatch' >&2; exit 2; }
# Do not clean, reset, or delete anything from Render's initial checkout.
# Only this temporary worktree is disposable, and all original build gates run there.
scratch="$(mktemp -d /tmp/lumo-canonical-render.XXXXXXXX)"
checkout="$scratch/source"
staging=''
cleanup() {
  git -C "$root" worktree remove --force "$checkout" >/dev/null 2>&1 || true
  rm -rf -- "$scratch"
  if [[ -n "$staging" ]]; then rm -rf -- "$staging"; fi
}
trap cleanup EXIT
git --no-replace-objects -c core.hooksPath=/dev/null worktree add --detach "$checkout" "$canonical"
[[ "$(git -C "$checkout" --no-replace-objects rev-parse HEAD)" == "$canonical" ]]
[[ "$(git -C "$checkout" --no-replace-objects rev-parse 'HEAD^{tree}')" == "$canonical_tree" ]]
[[ -z "$(git -C "$checkout" --no-replace-objects status --porcelain --untracked-files=normal)" ]] || { echo 'Fresh worktree is not clean' >&2; exit 2; }
printf 'RENDER_CANONICAL_BUILD deployment=%s source=%s tree=%s\n' "$deployment" "$canonical" "$canonical_tree"
(cd "$checkout" && RENDER_GIT_COMMIT="$canonical" bash scripts/render-android.sh)
[[ "$(git -C "$checkout" --no-replace-objects rev-parse HEAD)" == "$canonical" ]]
git -C "$checkout" --no-replace-objects diff --quiet "$canonical" --
# The original publisher verifies the signed APK and test receipts. Recheck
# the published bytes and source binding before handing them to the static site.
target="$root/render-apk-public"
[[ ! -e "$target" && ! -L "$target" ]] || { echo 'Existing output retained; refusing overwrite' >&2; exit 2; }
staging="$(mktemp -d "$root/.render-canonical-publish.XXXXXXXX")"
cp -a "$checkout/render-apk-public/." "$staging/"
python3 - "$staging" "$canonical" "$canonical_tree" "$deployment" <<'PY'
import hashlib
import json
from pathlib import Path
import sys
root = Path(sys.argv[1])
source, tree, deployment = sys.argv[2:]
def read(name):
    p = root / name
    if not p.is_file() or p.is_symlink():
        raise ValueError(f'Invalid evidence file: {name}')
    return json.loads(p.read_text(encoding='utf-8'))
status = read('status.json')
evidence = read('PORTABLE-BUILD-EVIDENCE.json')
proof = read('BUILD-PROVENANCE.json')
if (status['source_commit'] != source or evidence['flutter_source_commit'] != source
        or evidence['flutter_source_tree'] != tree or proof['flutter_source_commit'] != source
        or proof['tracked_source_clean'] is not True):
    raise ValueError('Canonical publication identity mismatch')
name = status['apk']
if not isinstance(name, str) or Path(name).name != name or not name.endswith('.apk'):
    raise ValueError('Invalid APK filename')
apk = root / name
if not apk.is_file() or apk.is_symlink():
    raise ValueError('Missing APK')
with apk.open('rb') as stream:
    digest = hashlib.file_digest(stream, 'sha256').hexdigest()
size = apk.stat().st_size
if size <= 0 or any(d['sha256'] != digest or d['bytes'] != size for d in (status, proof)):
    raise ValueError('Published APK differs from verified bytes')
(root / 'RENDER-CANONICAL-CHECKOUT.json').write_text(json.dumps({
    'render_deployment_commit': deployment, 'source_commit': source,
    'source_tree': tree, 'sha256': digest, 'bytes': size,
    'scope': 'Render adapter and canonical source identity, not device acceptance'
}, indent=2) + '\n', encoding='utf-8')
PY
chmod 0755 "$staging"
chmod 0644 "$staging/RENDER-CANONICAL-CHECKOUT.json"
mv -T --no-clobber "$staging" "$target"
[[ ! -e "$staging" ]] || { echo 'Publication target appeared; refusing overwrite' >&2; exit 2; }
staging=''
echo 'Canonical Render output staged for deployment.'
