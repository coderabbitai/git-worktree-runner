#!/usr/bin/env bats

setup() {
  load test_helper
  source "$PROJECT_ROOT/lib/core.sh"

  # Create a temporary git repo for testing
  TEST_REPO=$(mktemp -d)
  git -C "$TEST_REPO" init --quiet
  git -C "$TEST_REPO" config user.name "Test User"
  git -C "$TEST_REPO" config user.email "test@example.com"
  git -C "$TEST_REPO" -c commit.gpgsign=false commit --allow-empty -m "init" --quiet
}

teardown() {
  rm -rf "$TEST_REPO"
}

@test "default base dir is repo-worktrees sibling" {
  result=$(resolve_base_dir "$TEST_REPO")
  expected="$(dirname "$TEST_REPO")/$(basename "$TEST_REPO")-worktrees"
  [ "$result" = "$expected" ]
}

@test "absolute path config is used as-is" {
  # Override cfg_default to return an absolute path
  cfg_default() { printf "/custom/worktrees"; }
  result=$(resolve_base_dir "$TEST_REPO")
  [ "$result" = "/custom/worktrees" ]
}

@test "tilde in path is expanded" {
  cfg_default() { printf "~/my-worktrees"; }
  result=$(resolve_base_dir "$TEST_REPO")
  [ "$result" = "$HOME/my-worktrees" ]
}

@test "relative path is resolved from repo root" {
  cfg_default() { printf ".worktrees"; }
  result=$(resolve_base_dir "$TEST_REPO")
  [ "$result" = "$TEST_REPO/.worktrees" ]
}

# Run resolve_base_dir for an in-repo dir with the given .gitignore content and
# report whether it warned. Sets WARNED=1/0.
_resolve_with_gitignore() {
  local dir="$1" ignore="$2"
  # macOS mktemp returns /var/... but the canonical repo root is /private/var/...
  TEST_REPO=$(cd -P "$TEST_REPO" && pwd)
  cfg_default() { printf "%s" "$dir"; }
  printf '%s\n' "$ignore" >"$TEST_REPO/.gitignore"
  WARN_LOG="$TEST_REPO/.warn.log"
  : >"$WARN_LOG"
  log_warn() { printf '%s\n' "$*" >>"$WARN_LOG"; }
  GIT_CONFIG_GLOBAL=/dev/null resolve_base_dir "$TEST_REPO" >/dev/null
  if [ -s "$WARN_LOG" ]; then WARNED=1; else WARNED=0; fi
}

@test "gitignore check: dot in dir name is literal, not a regex wildcard" {
  _resolve_with_gitignore ".worktrees" "/xworktrees/"
  [ "$WARNED" = 1 ]
}

@test "gitignore check: /.worktrees/ entry suppresses the warning" {
  _resolve_with_gitignore ".worktrees" "/.worktrees/"
  [ "$WARNED" = 0 ]
}

@test "gitignore check: plus in dir name is literal, not a regex quantifier" {
  _resolve_with_gitignore "wt+x" "/wt+x/"
  [ "$WARNED" = 0 ]
}

@test "gitignore check: dollar and Git-escaped brackets follow Git ignore rules" {
  _resolve_with_gitignore 'dir$1' '/dir$1'
  [ "$WARNED" = 0 ]
  # Unescaped [b] is a Git glob character class matching 'ab', not 'a[b]'.
  _resolve_with_gitignore 'a[b]' 'a[b]/*'
  [ "$WARNED" = 1 ]
  _resolve_with_gitignore 'a[b]' 'ab/'
  [ "$WARNED" = 1 ]
  # Escaped \[b\] in .gitignore actually ignores a[b].
  _resolve_with_gitignore 'a[b]' 'a\[b\]/*'
  [ "$WARNED" = 0 ]
}

@test "gitignore check: child-only pattern like gtr-* does not suppress warning for unignored dir" {
  _resolve_with_gitignore "worktrees" "gtr-*"
  [ "$WARNED" = 1 ]
}
