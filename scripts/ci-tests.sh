#!/usr/bin/env bash
# List CI suites or run one from the repository root. Each job gets its own
# Git config and cache, since tests deliberately mutate both.
set -euo pipefail

platform=${1:?expected macos or linux}
suite=${2:?expected --list or a suite name}
files=()
# Overlap cases within a file, keeping the files themselves sequential.
options=(--jobs 3 --no-parallelize-across-files)

# Keep matrix discovery and file selection on the same code path. Only
# single-file suites use tag filters, always paired with their complement.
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
      linux:tests/init*|linux:tests/completion.bats|linux:tests/trust_*) assign shell ;;
      linux:tests/cmd_*|linux:tests/copy_*) assign commands ;;
      linux:*) assign other ;;

      macos:tests/init.bats)
        assign init '!navigation,!cache,!documented-setup'
        assign navigation navigation
        assign cache cache
        assign documented-setup documented-setup
        ;;
      macos:tests/completion.bats)
        assign completion '!readline-quoting'
        assign readline readline-quoting
        ;;
      macos:tests/trust_storage.bats) assign storage ;;
      macos:tests/cmd_clean.bats|macos:tests/cmd_create*|macos:tests/cmd_pr.bats) assign lifecycle ;;
      macos:tests/hooks.bats|macos:tests/init_*) assign hooks-and-init ;;
      macos:tests/cmd_remove*|macos:tests/cmd_rename*|macos:tests/integration_*|macos:tests/workspace.bats) assign integration ;;
      macos:tests/cmd_*|macos:tests/copy_*) assign commands ;;
      macos:tests/trust_*) assign trust ;;
      macos:tests/core_*|macos:tests/sparse.bats|macos:tests/bare_*) assign core ;;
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
