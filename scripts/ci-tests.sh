#!/usr/bin/env bash
# List CI suites or run one from the repository root. Each job gets its own
# Git config and cache, since tests deliberately mutate both.
set -euo pipefail

platform=${1:?expected macos or linux}
suite=${2:?expected --list or a suite name}
files=()
options=()

# Keep matrix discovery and file selection on the same code path. Only
# single-file suites use tag filters, always paired with their complement.
assign() {
  if [[ "$suite" == --list ]]; then
    printf '%s\n' "$1"
  elif [[ "$suite" == "$1" ]]; then
    files+=("$file")
    if [[ -n "${2:-}" ]]; then
      options=(--filter-tags "$2")
    fi
  fi
}

select_suites() {
  local file
  for file in tests/*.bats; do
    # Linux is faster per test and can run whole files in larger groups.
    case "$platform:$file" in
      linux:tests/init.bats|linux:tests/trust_history.bats) assign init ;;
      linux:tests/completion.bats|linux:tests/trust_storage.bats) assign completion ;;
      linux:tests/cmd_remove*|linux:tests/cmd_rename*|linux:tests/*copy*|linux:tests/core_*|linux:tests/sparse.bats) assign worktrees ;;
      linux:tests/cmd_*) assign commands ;;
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
      macos:tests/trust_storage.bats)
        assign storage '!macos-acl'
        assign acl macos-acl
        ;;
      macos:tests/cmd_clean.bats) assign clean ;;
      macos:tests/cmd_create*) assign create ;;
      macos:tests/cmd_remove*|macos:tests/cmd_rename*) assign remove ;;
      macos:tests/*copy*) assign copy ;;
      macos:tests/cmd_*) assign commands ;;
      macos:tests/trust_*) assign trust ;;
      macos:tests/hooks.bats) assign hooks ;;
      macos:tests/integration_*|macos:tests/init_*|macos:tests/workspace.bats) assign integration ;;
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
  # Only overlap tests with independent fixtures. Keep files sequential so
  # suites that write global Git settings cannot affect other files.
  if [[ "$platform" == macos ]]; then
    case "$suite" in
      init|navigation|documented-setup|integration|hooks|remove|storage|trust|core)
        options+=(--jobs 3 --no-parallelize-across-files)
        ;;
    esac
  fi
  # Bash 3.2 treats an empty array as unset under nounset.
  bats ${options[@]+"${options[@]}"} "${files[@]}"
fi
