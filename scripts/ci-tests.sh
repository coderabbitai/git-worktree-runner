#!/usr/bin/env bash
# List CI suites or run one from the repository root. Each job gets its own
# Git config and cache, since tests deliberately mutate both.
set -euo pipefail

platform=${1:?expected macos or linux}
suite=${2:?expected --list or a suite name}
files=()
concurrent=()
options=(--no-parallelize-across-files --print-output-on-failure)

# Keep matrix discovery and file selection on the same code path.
assign() {
  if [[ "$suite" == --list ]]; then
    printf '%s\n' "$1"
  elif [[ "$suite" == "$1" ]]; then
    if [[ "${3:-}" == concurrent ]]; then
      concurrent+=("$file")
    else
      files+=("$file")
    fi
    if [[ -n "${2:-}" ]]; then
      options+=(--filter-tags "$2")
    fi
  fi
}

select_suites() {
  local file
  for file in tests/*.bats; do
    # Linux is faster per test and can run whole files in larger groups.
    case "$platform:$file" in
      linux:tests/cmd_*|linux:tests/copy_*|linux:tests/core_*|linux:tests/sparse.bats|linux:tests/integration_*|linux:tests/hooks.bats) assign commands ;;
      linux:*) assign other ;;

      # Multiple --filter-tags arguments are alternatives. Pair cache
      # upgrades with wrapper-only completion to separate the two PTY runs.
      macos:tests/init.bats)
        assign init '!cache'
        assign cache cache
        ;;
      macos:tests/completion.bats)
        assign completion '!wrapper-only'
        assign cache wrapper-only concurrent
        ;;
      macos:tests/picker_identity.bats|macos:tests/init_cache.bats) assign init '' concurrent ;;
      macos:tests/init_hooks.bats) assign completion ;;
      macos:tests/trust_storage.bats) assign hooks '' concurrent ;;
      macos:tests/hooks.bats|macos:tests/cmd_trust.bats) assign hooks ;;
      macos:tests/*copy*) assign worktrees '' concurrent ;;
      macos:tests/cmd_pr.bats|macos:tests/cmd_rename.bats|macos:tests/core_*|macos:tests/sparse.bats) assign worktrees ;;
      macos:tests/cmd_create_integration.bats|macos:tests/cmd_clean.bats) assign commands '' concurrent ;;
      macos:tests/cmd_*) assign commands ;;
      macos:tests/trust_history.bats) assign other '' concurrent ;;
      macos:*) assign other ;;
      *) echo "Unknown platform: $platform" >&2; return 1 ;;
    esac
  done
}

if [[ "$suite" == --list ]]; then
  select_suites | LC_ALL=C sort -u | jq -Rsc 'split("\n") | map(select(length > 0))'
else
  select_suites
  if [[ ${#files[@]} -eq 0 ]]; then
    echo "No test files for $platform/$suite" >&2
    exit 1
  fi
  if [[ ${#concurrent[@]} -eq 0 ]]; then
    bats --jobs 8 "${options[@]}" "${files[@]}"
    exit
  fi

  # Split eight workers between two independent BATS runs. Keep the second
  # run's output together and wait for both even if the first one fails.
  scratch=$(mktemp -d)
  trap 'rm -rf "$scratch"' EXIT
  (
    export GIT_CONFIG_GLOBAL="$scratch/global.gitconfig"
    export XDG_CONFIG_HOME="$scratch/config" XDG_CACHE_HOME="$scratch/cache" XDG_DATA_HOME="$scratch/data"
    : > "$GIT_CONFIG_GLOBAL"
    bats --jobs 4 "${options[@]}" "${concurrent[@]}"
  ) > "$scratch/parallel.tap" 2>&1 &
  pid=$!
  failed=0
  bats --jobs 4 "${options[@]}" "${files[@]}" || failed=1
  wait "$pid" || failed=1
  cat "$scratch/parallel.tap"
  exit "$failed"
fi
