#!/usr/bin/env bats
# Tests for cmd_remove in lib/commands/remove.sh

load test_helper

setup() {
  setup_integration_repo
  source_gtr_commands
}

teardown() {
  teardown_integration_repo
}

@test "rm deletes a dash-prefixed branch selected by folder" {
  create_dash_branch_worktree
  run "$PROJECT_ROOT/bin/gtr" rm sample --delete-branch --yes
  [ "$status" -eq 0 ]
  [ ! -d "$TEST_WT_PATH" ]
  run git show-ref --verify --quiet refs/heads/--force
  [ "$status" -eq 1 ]
}

@test "rm preserves the replacement when a pre-remove hook reuses the branch name" {
  create_dash_branch_worktree
  git commit --allow-empty --quiet -m replacement
  git config gtr.hook.preRemove 'git checkout --quiet --detach && git update-ref refs/heads/--force "$(git -C "$REPO_ROOT" rev-parse HEAD)"'

  run "$PROJECT_ROOT/bin/gtr" rm sample --delete-branch --yes
  [ "$status" -ne 0 ]
  [ -d "$TEST_WT_PATH" ]
  [ "$(git rev-parse --verify refs/heads/--force)" = "$(git rev-parse HEAD)" ]
}

@test "rm keeps a branch advanced by the pre-remove hook" {
  create_test_worktree retained
  git config gtr.hook.preRemove 'git commit --quiet --allow-empty -m advanced'
  run "$PROJECT_ROOT/bin/gtr" rm retained --delete-branch --yes
  [ "$status" -ne 0 ]
  [ ! -d "$TEST_WT_PATH" ]
  [ "$(git log -1 --format=%s refs/heads/retained)" = advanced ]
}

@test "cmd_remove removes a worktree" {
  create_test_worktree "rm-me"
  [ -d "$TEST_WORKTREES_DIR/rm-me" ]
  cmd_remove rm-me
  [ ! -d "$TEST_WORKTREES_DIR/rm-me" ]
}

@test "cmd_remove fails with no arguments" {
  run cmd_remove
  [ "$status" -eq 1 ]
}

@test "cmd_remove fails for an unknown branch" {
  run cmd_remove nonexistent
  [ "$status" -eq 1 ]
}

@test "git gtr rm propagates a failed exit status" {
  run env PATH="$PROJECT_ROOT/bin:$PATH" git gtr rm nonexistent
  [ "$status" -eq 1 ]
}

@test "cmd_remove cannot remove main repo" {
  run cmd_remove 1
  [ "$status" -eq 1 ]
  # Main repo should still exist
  [ -d "$TEST_REPO" ]
}

@test "git gtr rm --force preserves a colliding worktree and skips its hooks" {
  create_test_worktree "feat-login"
  echo keep > "$TEST_WORKTREES_DIR/feat-login/untracked"
  git config gtr.hook.preRemove 'touch hook-ran'

  run "$PROJECT_ROOT/bin/gtr" rm feat/login --force --delete-branch --yes
  [ "$status" -eq 1 ]
  [ "$(cat "$TEST_WORKTREES_DIR/feat-login/untracked")" = keep ]
  [ ! -e "$TEST_WORKTREES_DIR/feat-login/hook-ran" ]
  git show-ref --verify --quiet refs/heads/feat-login
}

@test "git gtr rm rejects parent targets before running hooks" {
  git config gtr.worktrees.dir "$TEST_REPO/worktrees"
  mkdir -p "$TEST_REPO/worktrees"
  git config gtr.hook.preRemove 'touch hook-ran'

  run "$PROJECT_ROOT/bin/gtr" rm .. --force
  [ "$status" -eq 1 ]
  [ -d "$TEST_REPO/.git" ]
  [ ! -e "$TEST_REPO/hook-ran" ]
}

@test "cmd_remove handles multiple worktrees" {
  create_test_worktree "multi-a"
  create_test_worktree "multi-b"
  cmd_remove multi-a multi-b
  [ ! -d "$TEST_WORKTREES_DIR/multi-a" ]
  [ ! -d "$TEST_WORKTREES_DIR/multi-b" ]
}

@test "cmd_remove runs pre-remove hooks" {
  create_test_worktree "hook-rm"
  git config --add gtr.hook.preRemove "touch $TEST_REPO/pre-hook-ran"
  cmd_remove hook-rm
  [ -f "$TEST_REPO/pre-hook-ran" ]
}

@test "cmd_remove pre-remove hook failure blocks removal" {
  create_test_worktree "hook-block"
  git config --add gtr.hook.preRemove "exit 1"
  run cmd_remove hook-block
  [ "$status" -eq 1 ]
  # Worktree should still exist (hook blocked removal)
  [ -d "$TEST_WORKTREES_DIR/hook-block" ]
}

@test "cmd_remove fails when git refuses to remove a dirty worktree" {
  create_test_worktree "dirty-rm"
  touch "$TEST_WORKTREES_DIR/dirty-rm/untracked"

  run cmd_remove dirty-rm

  [ "$status" -eq 1 ]
  [ -d "$TEST_WORKTREES_DIR/dirty-rm" ]
  [[ "$output" == *"contains modified or untracked files"* ]]
}

@test "cmd_remove --force skips failed pre-remove hook" {
  create_test_worktree "force-rm"
  git config --add gtr.hook.preRemove "exit 1"
  cmd_remove --force force-rm
  [ ! -d "$TEST_WORKTREES_DIR/force-rm" ]
}

@test "cmd_remove runs post-remove hooks" {
  create_test_worktree "post-rm"
  git config --add gtr.hook.postRemove "touch $TEST_REPO/post-hook-ran"
  cmd_remove post-rm
  [ -f "$TEST_REPO/post-hook-ran" ]
}

@test "cmd_remove continues on individual failures" {
  create_test_worktree "good-rm"
  # Try to remove both a nonexistent and existing worktree
  run cmd_remove nonexistent good-rm
  [ "$status" -eq 1 ]
  # The good one should have been removed despite the bad one failing
  [ ! -d "$TEST_WORKTREES_DIR/good-rm" ]
}
