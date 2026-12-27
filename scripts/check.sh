#!/usr/bin/env bash
# Validates and tests root configurations without AWS credentials.
#   scripts/check.sh                      everything
#   scripts/check.sh examples/04-vpc ...  only these
set -euo pipefail
cd "$(dirname "$0")/.."

export TF=${TF:-terraform}
export TF_IN_AUTOMATION=1 CHECKPOINT_DISABLE=1

# Share one copy of the (large) AWS provider between all directories.
export TF_PLUGIN_CACHE_DIR=${TF_PLUGIN_CACHE_DIR:-$PWD/.cache/plugins}
mkdir -p "$TF_PLUGIN_CACHE_DIR"

dirs=("$@")
[ ${#dirs[@]} -gt 0 ] || dirs=(bootstrap examples/*/ live/*/)

# The plugin cache is not safe for parallel downloads, so init one at a time.
for dir in "${dirs[@]}"; do
  if ! out=$("$TF" -chdir="$dir" init -backend=false -input=false -no-color 2>&1); then
    printf 'FAIL  %s (init)\n%s\n' "$dir" "$out"
    exit 1
  fi
done

check() {
  local dir=${1%/} out
  if out=$("$TF" -chdir="$dir" validate -no-color 2>&1 && "$TF" -chdir="$dir" test -no-color 2>&1); then
    echo "ok    $dir - $(tail -n 1 <<<"$out")"
  else
    printf 'FAIL  %s\n%s\n' "$dir" "$out"
    return 1
  fi
}
export -f check

# Each job runs its own AWS provider (several hundred MB of memory).
printf '%s\0' "${dirs[@]}" | xargs -0 -n1 -P "${JOBS:-4}" bash -c 'check "$1"' _
