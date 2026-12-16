#!/usr/bin/env bash
# List CI suites or run one from the repository root. Each job gets its own
# Git config and cache, since tests deliberately mutate both.
set -euo pipefail

platform=${1:?expected macos or linux}
suite=${2:?expected --list or a suite name}
files=()
# Overlap subprocess waits, but keep files sequential for fixture isolation.
workers=6
if [[ "$platform" == linux ]]; then
  workers=8
fi
options=(--jobs "$workers" --no-parallelize-across-files --print-output-on-failure)

# Keep matrix discovery and file selection on the same code path.
assign() {
  if [[ "$suite" == --list ]]; then
    printf '%s\n' "$1"
  elif [[ "$suite" == "$1" ]]; then
    files+=("$file")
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
        assign cache wrapper-only
        ;;
      macos:tests/picker_identity.bats) assign init ;;
      macos:tests/hooks.bats|macos:tests/init_hooks.bats|macos:tests/trust_storage.bats|macos:tests/cmd_trust.bats) assign hooks ;;
      macos:tests/cmd_pr.bats|macos:tests/cmd_rename.bats|macos:tests/*copy*|macos:tests/core_*|macos:tests/sparse.bats) assign worktrees ;;
      macos:tests/cmd_*) assign commands ;;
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
  bats "${options[@]}" "${files[@]}"
fi
