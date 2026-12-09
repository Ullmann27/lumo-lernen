#!/usr/bin/env bash
# Only the explicitly selected private test APK (2134, 2135, 2136, 2137) may compile test credit.
set -euo pipefail

fail() { printf 'Internal Premium: %s\n' "$*" >&2; exit 3; }
[[ "$#" == 2 && "$1" == 0.15.23 && ( "$2" == 2134 || "$2" == 2135 || "$2" == 2136 || "$2" == 2137 ) ]] ||
  fail 'only the reserved versions 0.15.23+2134, +2135, +2136 and +2137 are supported'
case "$2" in
  2134) branch='integration/lumo-2134-lernreise-20261208' ;;
  2135) branch='integration/lumo-2135-abschluss-20261208' ;;
  2136) branch='integration/lumo-2136-portal-20261208' ;;
  2137) branch='integration/lumo-2137-schreiben-lesen-kart-20261209' ;;
esac

if [[ "${CI:-}" == true || "${GITLAB_CI:-}" == true || -n "${CI_PROJECT_ID:-}" || -n "${GITHUB_ACTIONS:-}" ]]; then
  [[ "${GITLAB_CI:-}" == true && "${CI_PROJECT_ID:-}" == 88341389 &&
     "${CI_COMMIT_BRANCH:-}" == "$branch" && "${LUMO_INTERNAL_PREMIUM_LOCAL:-0}" == 0 ]] ||
    fail 'CI must be the reserved private GitLab test branch'
  exit 0
fi

[[ "${LUMO_INTERNAL_PREMIUM_LOCAL:-0}" == 1 ]] || fail 'local owner build was not explicitly requested'
[[ "$(git symbolic-ref --quiet --short HEAD)" == "$branch" ]] ||
  fail 'the exact private candidate branch must be checked out'
case "$(git config --local --get remote.origin.url)" in
  https://gitlab.com/continuum-devicce-ai-group1/lumo-lernen.git|git@gitlab.com:continuum-devicce-ai-group1/lumo-lernen.git) ;;
  *) fail 'origin is not the approved private LUMO repository' ;;
esac
head="$(git rev-parse --verify HEAD)"
remote_head="$(git rev-parse --verify "refs/remotes/origin/$branch")" ||
  fail 'fetch the private branch using the existing authorized Git access'
[[ "$head" == "$remote_head" && -z "$(git status --porcelain=v1 --untracked-files=normal)" ]] ||
  fail 'use an unchanged checkout at the fetched private branch revision'
