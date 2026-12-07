#!/usr/bin/env bash
# Only the explicitly selected 2133 side-by-side APK may compile test credit.
set -euo pipefail

fail() { printf 'Internal Premium: %s\n' "$*" >&2; exit 3; }
branch='integration/lumo-2133-anruf-weltraum-20261207'
[[ "$#" == 2 && "$1" == 0.15.23 && "$2" == 2133 ]] ||
  fail 'only the reserved version 0.15.23+2133 is supported'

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
