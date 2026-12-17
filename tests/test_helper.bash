#!/usr/bin/env bash
# Shared test helper — sources libs with minimal stubs for isolated testing

TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$TESTS_DIR/.." && pwd)"

# Start without hints inherited from a developer's interactive shell.
unset GTR_SHELL_FUNCTION GTR_AUTO_CD

# Stubs for ui.sh functions (avoid log output in tests)
log_info() { :; }
log_warn() { :; }
log_error() { :; }
log_step() { :; }
# show_command_help is called by parse_args on -h/--help — stub exits 0
show_command_help() { exit 0; }
export -f log_info log_warn log_error log_step show_command_help

# Stubs for config.sh functions (tests that need real config should source it explicitly)
cfg_default() { printf "%s" "${3:-}"; }
cfg_get_all() { :; }
export -f cfg_default cfg_get_all

# ── Integration test helpers ─────────────────────────────────────────────────

# Set up a disposable git repo for integration tests
# Sets: TEST_REPO, TEST_WORKTREES_DIR
setup_integration_repo() {
  # Canonicalize: on macOS mktemp -d returns a /var path while git records the
  # resolved /private/var one, so uncanonicalized paths never compare equal.
  TEST_REPO=$(cd -P "$(mktemp -d)" && pwd)
  TEST_WORKTREES_DIR="${TEST_REPO}-worktrees"
  git -C "$TEST_REPO" init --quiet
  git -C "$TEST_REPO" config user.name "Test User"
  git -C "$TEST_REPO" config user.email "test@example.com"
  # Cover later fixture commits and linked worktrees as well as the initial commit.
  git -C "$TEST_REPO" config --local commit.gpgsign false
  git -C "$TEST_REPO" commit --allow-empty -m "init" --quiet
  export GTR_DIR="$PROJECT_ROOT"
  cd "$TEST_REPO" || return 1
}

# Clean up: remove worktrees first, then temp dirs
teardown_integration_repo() {
  cd / 2>/dev/null || true
  if [ -d "$TEST_REPO" ]; then
    # Remove worktrees properly before deleting
    git -C "$TEST_REPO" worktree list --porcelain 2>/dev/null | while IFS= read -r line; do
      case "$line" in
        "worktree "*)
          local wt_path="${line#worktree }"
          [ "$wt_path" = "$TEST_REPO" ] && continue
          git -C "$TEST_REPO" worktree remove --force "$wt_path" 2>/dev/null || true
          ;;
      esac
    done
    rm -rf "$TEST_REPO" "$TEST_WORKTREES_DIR"
  fi
}

# Source the full library chain (without running main)
source_gtr_libs() {
  export GTR_DIR="$PROJECT_ROOT"
  # shellcheck disable=SC1091
  . "$PROJECT_ROOT/lib/ui.sh"
  # shellcheck disable=SC1091
  . "$PROJECT_ROOT/lib/args.sh"
  # shellcheck disable=SC1091
  . "$PROJECT_ROOT/lib/config.sh"
  # shellcheck disable=SC1091
  . "$PROJECT_ROOT/lib/platform.sh"
  # shellcheck disable=SC1091
  . "$PROJECT_ROOT/lib/core.sh"
  # shellcheck disable=SC1091
  . "$PROJECT_ROOT/lib/copy.sh"
  # shellcheck disable=SC1091
  . "$PROJECT_ROOT/lib/hooks.sh"
  # shellcheck disable=SC1091
  . "$PROJECT_ROOT/lib/provider.sh"
  # shellcheck disable=SC1091
  . "$PROJECT_ROOT/lib/adapters.sh"
}

# Source command files + launch.sh (for cmd_* function testing)
source_gtr_commands() {
  source_gtr_libs
  # shellcheck disable=SC1091
  . "$PROJECT_ROOT/lib/launch.sh"
  for cmd_file in "$PROJECT_ROOT"/lib/commands/*.sh; do
    # shellcheck disable=SC1090
    . "$cmd_file"
  done
}

# Create a worktree quickly for testing (skips hooks/copy/fetch)
# Usage: create_test_worktree <branch>
# Sets: TEST_WT_PATH (path to created worktree)
create_test_worktree() {
  local branch="$1"
  TEST_WT_PATH=$(create_worktree "$TEST_WORKTREES_DIR" "" "$branch" "HEAD" "none" "1" "0")
}

# Git can store refs that its branch creation porcelain refuses to create.
create_dash_branch_worktree() {
  TEST_WT_PATH="$TEST_WORKTREES_DIR/sample"
  git worktree add --quiet --detach "$TEST_WT_PATH" HEAD
  git update-ref refs/heads/--force HEAD
  git -C "$TEST_WT_PATH" symbolic-ref HEAD refs/heads/--force
}

# Run a function with jq discovery disabled, without hiding other dependencies.
# Usage: without_jq <function> [args...]
# Returns the function status; the subshell keeps discovery unchanged for callers.
without_jq() (
  # Hide only command -v jq; delegate every other invocation to the Bash builtin.
  command() {
    if [ "$1" = "-v" ] && [ "${2:-}" = "jq" ]; then
      return 1
    fi
    builtin command "$@"
  }
  "$@"
)

# Create a stub CLI in PATH for provider testing
# Usage: mock_provider_cli <name> <exit_code> [stdout]
mock_provider_cli() {
  local name="$1" exit_code="${2:-0}" stdout="${3:-}"
  MOCK_BIN_DIR=$(mktemp -d)
  cat > "$MOCK_BIN_DIR/$name" <<SCRIPT
#!/bin/bash
echo "$stdout"
exit $exit_code
SCRIPT
  chmod +x "$MOCK_BIN_DIR/$name"
  export PATH="$MOCK_BIN_DIR:$PATH"
}

# Simulate a minimal system installation in the test process only. The real
# verifier must never accept a configurable search path from the environment.
use_hash_fixture() {
  local bin_dir="$1" state="$2"
  mkdir -p "$bin_dir" || return 1
  ln -s "$(type -P cat)" "$bin_dir/cat" || return 1
  if [ "$state" = malformed ]; then
    printf '#!/bin/sh\necho invalid\n' > "$bin_dir/shasum"
    chmod +x "$bin_dir/shasum"
  else
    ln -s "$(type -P sha256sum)" "$bin_dir/sha256sum" || return 1
    if [ "$state" = broken ]; then
      printf '#!/bin/sh\nexit 127\n' > "$bin_dir/shasum"
      chmod +x "$bin_dir/shasum"
    fi
  fi
  export GTR_TEST_HASH_BIN="$bin_dir"
  sed 's|^  local PATH=/usr/bin:/bin:/usr/sbin:/sbin$|  local PATH="$GTR_TEST_HASH_BIN"|' \
    "$PROJECT_ROOT/lib/trust_history.sh" > "$bin_dir/fixture.sh" || return 1
  grep -q 'local PATH="$GTR_TEST_HASH_BIN"' "$bin_dir/fixture.sh" || return 1
  # shellcheck disable=SC1090
  . "$bin_dir/fixture.sh"
}
