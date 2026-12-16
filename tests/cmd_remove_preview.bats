#!/usr/bin/env bats

load test_helper

setup() {
  setup_integration_repo
  git branch -M main
  source_gtr_commands
  export XDG_CONFIG_HOME="$TEST_REPO/xdg"
}

teardown() {
  teardown_integration_repo
}

preview() {
  "$PROJECT_ROOT/bin/gtr" rm "$@"
}

@test "rm preview preserves files refs registry index and trust without executing hooks" {
  create_test_worktree topic
  git config gtr.hook.preRemove "touch '$TEST_REPO/pre-ran'"
  git config gtr.hook.postRemove "touch '$TEST_REPO/post-ran'"
  printf '[hooks]\n preRemove = touch team-pre\n postRemove = touch team-post\n' > "$TEST_REPO/.gtrconfig"
  cp "$TEST_REPO/.gtrconfig" "$TEST_WT_PATH/.gtrconfig"
  mkdir -p "$XDG_CONFIG_HOME/gtr/trusted"
  echo marker > "$XDG_CONFIG_HOME/gtr/trusted/existing"
  echo keep > "$TEST_WT_PATH/untracked"
  echo original > "$TEST_WT_PATH/tracked"
  git -C "$TEST_WT_PATH" add tracked
  git -C "$TEST_WT_PATH" commit -qm tracked
  # Make cached stat data stale without changing content before hashing the index.
  touch -t 200001010000 "$TEST_WT_PATH/tracked"
  local before_refs before_registry before_index
  before_refs=$(git show-ref)
  before_registry=$(git worktree list --porcelain)
  before_index=$(git hash-object "$TEST_REPO/.git/worktrees/topic/index")
  run preview topic -n --force --delete-branch --yes
  [ "$status" -eq 0 ]
  [[ "$output" == *"$TEST_WT_PATH"* ]]
  [[ "$output" == *"Branch: topic"* ]]
  [ "$(git show-ref)" = "$before_refs" ]
  [ "$(git worktree list --porcelain)" = "$before_registry" ]
  [ "$(git hash-object "$TEST_REPO/.git/worktrees/topic/index")" = "$before_index" ]
  [ "$(cat "$TEST_WT_PATH/untracked")" = keep ]
  [ "$(cat "$XDG_CONFIG_HOME/gtr/trusted/existing")" = marker ]
  [ "$(find "$XDG_CONFIG_HOME" -type f | wc -l)" -eq 1 ]
  [ ! -e "$TEST_REPO/pre-ran" ]
  [ ! -e "$TEST_REPO/post-ran" ]
  [ ! -e "$TEST_WT_PATH/team-pre" ]
  [ ! -e "$TEST_REPO/team-post" ]
}

@test "rm preview does not create absent trust storage or invoke fsmonitor" {
  create_test_worktree topic
  printf '[hooks]\n preRemove = exit 1\n' > "$TEST_REPO/.gtrconfig"
  git config core.fsmonitor "touch '$TEST_REPO/fsmonitor-ran'"
  run preview topic --dry-run
  [ "$status" -eq 0 ]
  [ ! -e "$XDG_CONFIG_HOME" ]
  [ ! -e "$TEST_REPO/fsmonitor-ran" ]
}

@test "rm preview uses the target index even with inherited repository overrides" {
  create_test_worktree topic
  # Only the target index knows about this staged file.
  echo staged > "$TEST_WT_PATH/tracked"
  git -C "$TEST_WT_PATH" add tracked
  rm "$TEST_WT_PATH/tracked"

  run env GIT_INDEX_FILE="$TEST_REPO/.git/index" "$PROJECT_ROOT/bin/gtr" rm topic -n
  [ "$status" -eq 0 ]
  [[ "$output" == *"Dirty (tracked): yes"* ]]
  run env GIT_DIR="$TEST_REPO/.git" GIT_WORK_TREE="$TEST_REPO" "$PROJECT_ROOT/bin/gtr" rm topic -n
  [ "$status" -eq 0 ]
  [[ "$output" == *"Dirty (tracked): yes"* ]]
  [ "$(git -C "$TEST_WT_PATH" show :tracked)" = staged ]
}

@test "rm preview checks target includes even with inherited GIT_CONFIG" {
  git config extensions.worktreeConfig true
  create_test_worktree topic
  local include="$TEST_REPO/extra.config"
  git config -f "$include" status.showUntrackedFiles no
  git -C "$TEST_WT_PATH" config --worktree include.path "$include"
  chmod 0660 "$include"
  run env GIT_CONFIG="$TEST_REPO/.git/config" "$PROJECT_ROOT/bin/gtr" rm topic --dry-run --force
  chmod 0600 "$include"
  [ "$status" -ne 0 ]
  [[ "$output" == *"Unsafe Git configuration"* ]]
  [[ "$output" != *"Dirty (tracked)"* ]]
}

@test "rm preview reports tracked and untracked changes and force risk" {
  create_test_worktree topic
  echo original > "$TEST_WT_PATH/tracked"
  git -C "$TEST_WT_PATH" add tracked
  git -C "$TEST_WT_PATH" commit -qm tracked
  echo modified > "$TEST_WT_PATH/tracked"
  echo keep > "$TEST_WT_PATH/untracked"
  run preview topic --dry-run
  [ "$status" -eq 0 ]
  [[ "$output" == *"Dirty (tracked): yes; untracked: yes; locked: no"* ]]
  [[ "$output" == *"Blocked without --force"* ]]
  [[ "$output" == *"discard uncommitted changes and untracked files"* ]]
  run preview topic -n --force
  [ "$status" -eq 0 ]
  [[ "$output" != *"Blocked without --force"* ]]
  [ "$(cat "$TEST_WT_PATH/tracked")" = modified ]
}

@test "rm preview does not count ignored files as blocking" {
  create_test_worktree topic
  echo ignored > "$TEST_REPO/.git/info/exclude"
  touch "$TEST_WT_PATH/ignored"
  run preview topic -n
  [ "$status" -eq 0 ]
  [[ "$output" == *"Dirty (tracked): no; untracked: no"* ]]
  [[ "$output" == *"Ignored files can be deleted even without --force"* ]]
  [ -f "$TEST_WT_PATH/ignored" ]
}

@test "rm preview reports locked worktrees blocked even with force" {
  create_test_worktree topic
  git worktree lock "$TEST_WT_PATH"
  run preview topic -n --force
  [ "$status" -eq 0 ]
  [[ "$output" == *"locked: yes"* ]]
  [[ "$output" == *"single --force cannot remove"* ]]
  git worktree list --porcelain | grep '^locked'
  git worktree unlock "$TEST_WT_PATH"
}

@test "rm preview prevents lazy fetches and optional writes only during preview" {
  create_test_worktree topic
  unset GIT_NO_LAZY_FETCH GIT_ALLOW_PROTOCOL GIT_OPTIONAL_LOCKS
  git() {
    case " $* " in
      *" status --porcelain=v1 "*|*" rev-list --count "*)
        if [ "${GIT_NO_LAZY_FETCH:-}" = 1 ] && [ "${GIT_ALLOW_PROTOCOL-unset}" = "" ] &&
          [ "${GIT_OPTIONAL_LOCKS:-}" = 0 ]; then
          printf '%s\n' "$*" >> "$BATS_TEST_TMPDIR/local-only"
        fi
        ;;
    esac
    command git "$@"
  }
  cmd_remove topic --dry-run --delete-branch
  grep -q 'status --porcelain=v1' "$BATS_TEST_TMPDIR/local-only"
  grep -q 'rev-list --count' "$BATS_TEST_TMPDIR/local-only"
  [ -z "${GIT_NO_LAZY_FETCH+x}${GIT_ALLOW_PROTOCOL+x}${GIT_OPTIONAL_LOCKS+x}" ]
}

@test "rm preview uses verified local default branch when no remote ref exists" {
  create_test_worktree topic
  git -C "$TEST_WT_PATH" commit --allow-empty -qm extra
  run preview topic -n --delete-branch
  [ "$status" -eq 0 ]
  [[ "$output" == *"Commits not reachable from refs/heads/main: 1"* ]]
}

@test "rm preview prefers configured remote and branch over local branch" {
  create_test_worktree topic
  git -C "$TEST_WT_PATH" commit --allow-empty -qm extra
  git branch release main
  git update-ref refs/remotes/upstream/release topic
  git config gtr.defaultRemote upstream
  git config gtr.defaultBranch release
  run preview topic -n --delete-branch
  [ "$status" -eq 0 ]
  [[ "$output" == *"Commits not reachable from refs/remotes/upstream/release: 0"* ]]
}

@test "rm preview follows selected remote HEAD default branch" {
  create_test_worktree topic
  git update-ref refs/remotes/upstream/develop main
  git symbolic-ref refs/remotes/upstream/HEAD refs/remotes/upstream/develop
  git config gtr.defaultRemote upstream
  run preview topic -n --delete-branch
  [ "$status" -eq 0 ]
  [[ "$output" == *"Commits not reachable from refs/remotes/upstream/develop: 0"* ]]
}

@test "rm preview falls back from a missing remote tip to selected local branch" {
  create_test_worktree topic
  git branch release main
  git config gtr.defaultBranch release
  run preview topic -n --delete-branch
  [ "$status" -eq 0 ]
  [[ "$output" == *"Commits not reachable from refs/heads/release: 0"* ]]
}

@test "rm preview reports unknown for missing base and does not accept a same-name tag" {
  create_test_worktree topic
  git config gtr.defaultBranch absent
  git tag absent
  run preview topic -n --delete-branch
  [ "$status" -eq 0 ]
  [[ "$output" == *"base: unknown"* ]]
  [[ "$output" != *"refs/heads/main:"* ]]
}

@test "rm preview reports unknown when a shallow clone has both tips but hides commits" {
  git branch topic main
  git checkout -q topic
  git commit --allow-empty -qm first
  git commit --allow-empty -qm second
  git checkout -q main
  [ "$(git rev-list --count main..topic)" -eq 2 ]

  local shallow_repo="$TEST_REPO/shallow"
  git clone -q --depth 1 --no-single-branch "file://$TEST_REPO" "$shallow_repo"
  cd "$shallow_repo"
  git config gtr.worktrees.dir "$TEST_WORKTREES_DIR"
  git branch --no-track topic origin/topic
  git worktree add -q "$TEST_WORKTREES_DIR/topic" topic
  [ "$(git rev-list --count origin/main..topic)" -eq 1 ]

  run preview topic -n --delete-branch
  [ "$status" -eq 0 ]
  [[ "$output" == *"Commits not reachable from base: unknown (incomplete history)."* ]]
  [[ "$output" != *"refs/remotes/origin/main: 1"* ]]
}

@test "rm preview warns on reachability after squash merge without merge verdict" {
  create_test_worktree topic
  echo change > "$TEST_WT_PATH/file"
  git -C "$TEST_WT_PATH" add file
  git -C "$TEST_WT_PATH" commit -qm feature
  git merge --squash topic
  git commit -qm squash
  run preview topic -n --delete-branch
  [ "$status" -eq 0 ]
  [[ "$output" == *"Commits not reachable from refs/heads/main: 1"* ]]
  [[ "$output" == *"not a merged/unmerged judgment; squash/rebase can mislead"* ]]
}

@test "rm preview distinguishes a literal (detached) branch from a detached checkout" {
  git worktree add -q -b '(detached)' "$TEST_WORKTREES_DIR/attached" HEAD
  git worktree add -q --detach "$TEST_WORKTREES_DIR/loose" HEAD
  run preview '(detached)' loose -n --delete-branch
  [ "$status" -eq 0 ]
  [[ "$output" == *"Branch deletion requested: (detached) (git branch -D)."* ]]
  [[ "$output" == *"Branch deletion: none (detached HEAD)."* ]]
  git show-ref --verify --quiet 'refs/heads/(detached)'
  [ -d "$TEST_WORKTREES_DIR/attached" ]
  [ -d "$TEST_WORKTREES_DIR/loose" ]
}

@test "rm preview requires an exact default ref instead of a revision expression" {
  git commit --allow-empty -qm second
  create_test_worktree topic
  git config gtr.defaultBranch 'main~1'
  run preview topic --dry-run --delete-branch
  [ "$status" -eq 0 ]
  [[ "$output" == *"base: unknown"* ]]
  [[ "$output" != *"refs/heads/main~1: 1"* ]]
}

@test "rm preview handles detached HEAD without proposing branch deletion" {
  git worktree add --detach "$TEST_WORKTREES_DIR/detached" HEAD
  run preview detached -n --delete-branch
  [ "$status" -eq 0 ]
  [[ "$output" == *"Branch: detached HEAD"* ]]
  [[ "$output" == *"Branch deletion: none (detached HEAD)"* ]]
  [ -d "$TEST_WORKTREES_DIR/detached" ]
}

@test "rm preview reports valid targets on either side of invalid targets" {
  create_test_worktree first
  create_test_worktree last
  run env PATH="$PROJECT_ROOT/bin:$PATH" git gtr rm first nonexistent 1 last -n
  [ "$status" -ne 0 ]
  [[ "$output" == *"Branch: first"* ]]
  [[ "$output" == *"Cannot remove main repository"* ]]
  [[ "$output" == *"Branch: last"* ]]
  [ -d "$TEST_WORKTREES_DIR/first" ]
  [ -d "$TEST_WORKTREES_DIR/last" ]
}

@test "rm preview fails for missing registered directory and continues" {
  create_test_worktree missing
  rm -rf "$TEST_WT_PATH"
  create_test_worktree topic
  run preview missing topic -n
  [ "$status" -ne 0 ]
  [[ "$output" == *"Branch: topic"* ]]
  [ -d "$TEST_WT_PATH" ]
}

@test "rm preview accepts relative worktree links when supported" {
  local help
  help=$(git worktree add -h 2>&1 || true)
  [[ "$help" == *relative-paths* ]] || skip "relative links unavailable"
  git worktree add -q --relative-paths -b relative "$TEST_WORKTREES_DIR/relative" HEAD
  run preview relative -n
  [ "$status" -eq 0 ]
  [[ "$output" == *"Branch: relative"* ]]
  [ -f "$TEST_WORKTREES_DIR/relative/.git" ]
}

@test "rm preview preserves trailing newlines in an exact path identity" {
  git worktree list --porcelain -z >/dev/null 2>&1 || skip "NUL worktree listing unavailable"
  local path="$TEST_WORKTREES_DIR/loose"$'\n\n' identity
  git worktree add -q --detach "$TEST_WORKTREES_DIR/loose" HEAD
  git worktree move "$TEST_WORKTREES_DIR/loose" "$path"
  identity="path:$(_tsv_escape_field "$path")"
  run preview "$identity" --dry-run
  [ "$status" -eq 0 ]
  [[ "$output" == *"Worktree: ${identity#path:}"* ]]
  [ -f "$path/.git" ]
}

@test "rm preview rejects a replacement repository but continues to valid targets" {
  create_test_worktree replaced
  local replaced="$TEST_WT_PATH"
  create_test_worktree valid
  mv "$replaced" "$replaced.saved"
  git init -q "$replaced"
  run preview replaced valid -n --force
  [ "$status" -ne 0 ]
  [[ "$output" == *"Cannot inspect worktree"* ]]
  [[ "$output" == *"Branch: valid"* ]]
  [ "$(printf '%s\n' "$output" | grep -c 'Dirty (tracked)')" -eq 1 ]
  [ -d "$replaced/.git" ]
  [ -d "$TEST_WT_PATH" ]
}

@test "rm preview refuses a sibling worktree's copied gitfile" {
  create_test_worktree first
  local first="$TEST_WT_PATH"
  create_test_worktree second
  cp "$TEST_WT_PATH/.git" "$first/.git"
  run preview first -n
  [ "$status" -ne 0 ]
  [[ "$output" == *"Cannot inspect worktree"* ]]
  [[ "$output" != *"Dirty (tracked)"* ]]
}

@test "rm preview checks target worktree config and includes even with force" {
  git config extensions.worktreeConfig true
  create_test_worktree topic
  local config_file include="$TEST_REPO/extra.config"
  config_file=$(git -C "$TEST_WT_PATH" rev-parse --git-path config.worktree)
  git config -f "$include" status.showUntrackedFiles no
  git -C "$TEST_WT_PATH" config --worktree include.path "$include"
  local file
  for file in "$config_file" "$include"; do
    chmod 0660 "$file"
    run preview topic --dry-run --force
    chmod 0600 "$file"
    [ "$status" -ne 0 ]
    [[ "$output" == *"Unsafe Git configuration"* ]]
    [[ "$output" != *"Dirty (tracked)"* ]]
  done
  run preview topic -n
  [ "$status" -eq 0 ]
  [[ "$output" == *"Dirty (tracked)"* ]]
}

@test "rm preview validates nested submodule config and includes before status" {
  create_test_worktree topic
  local source_repo="$BATS_TEST_TMPDIR/source" child="$TEST_WT_PATH/child module"
  local nested="$child/nested" config_file include="$BATS_TEST_TMPDIR/included config"
  git init -q "$source_repo"
  printf 'original\n' > "$source_repo/tracked"
  git -C "$source_repo" add tracked
  git -C "$source_repo" -c user.name=Test -c user.email=test@example.org -c commit.gpgsign=false commit -qm initial
  git -C "$TEST_WT_PATH" -c protocol.file.allow=always submodule add -q "$source_repo" "child module"
  git -C "$child" -c protocol.file.allow=always submodule add -q "$source_repo" nested
  git -C "$child" -c user.name=Test -c user.email=test@example.org -c commit.gpgsign=false commit -qam nested
  git -C "$TEST_WT_PATH" add "child module"
  git -C "$TEST_WT_PATH" commit -qm modules

  config_file=$(git -C "$nested" rev-parse --absolute-git-dir)/config
  git config -f "$include" status.showUntrackedFiles no
  git -C "$nested" config include.path "$include"
  printf 'changed\n' > "$nested/tracked"

  # Record the boundary directly, without relying on a filter being invoked.
  git() {
    if [[ " $* " == *" status --porcelain=v1 "* ]]; then
      touch "$BATS_TEST_TMPDIR/status-ran"
    fi
    command git "$@"
  }
  local file
  for file in "$config_file" "$include"; do
    chmod 0660 "$file"
    run cmd_remove topic -n --force
    chmod 0600 "$file"
    [ "$status" -ne 0 ]
    [[ "$output" == *"Unsafe Git configuration"* ]]
    [ ! -e "$BATS_TEST_TMPDIR/status-ran" ]
  done
  run cmd_remove topic -n
  [ "$status" -eq 0 ]
  [ -f "$BATS_TEST_TMPDIR/status-ran" ]
  [[ "$output" == *"Dirty (tracked): yes"* ]]
  [ "$(cat "$nested/tracked")" = changed ]
}

@test "rm preview reports untracked files even when Git status hides them" {
  create_test_worktree topic
  git config status.showUntrackedFiles no
  echo keep > "$TEST_WT_PATH/untracked"
  run preview topic -n
  [ "$status" -eq 0 ]
  [[ "$output" == *"untracked: yes"* ]]
  [[ "$output" == *"status.showUntrackedFiles=no can allow removal to delete untracked files even without --force"* ]]
  [[ "$output" != *"Blocked without --force"* ]]
  [ "$(cat "$TEST_WT_PATH/untracked")" = keep ]
}
