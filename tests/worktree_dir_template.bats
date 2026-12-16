#!/usr/bin/env bats

load test_helper

setup() {
  source_gtr_libs
  local root
  root=$(cd -P "$BATS_TEST_TMPDIR" && pwd)
  export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL="$root/global" HOME="$root"
  unset GTR_WORKTREES_DIR
  REPO="$root/foo"
  git init -q "$REPO"
  cd "$REPO"
}

@test "repo placeholder selects a sibling from the main checkout and a linked subdirectory" {
  git -c user.name=Test -c user.email=test@example.org commit -qm initial --allow-empty
  git config -f "$GIT_CONFIG_GLOBAL" gtr.worktrees.dir '../{repo}-workspace'
  git config gtr.worktrees.prefix dev-
  git worktree add -q -b topic "$REPO-linked"
  mkdir "$REPO-linked/sub"
  run resolve_base_dir "$REPO"
  [ "$status" -eq 0 ]
  [ "$output" = "$REPO-workspace" ]
  cd "$REPO-linked/sub"
  run "$PROJECT_ROOT/bin/gtr" new feature/auth --folder review --from HEAD --no-fetch --no-copy --no-hooks --yes
  [ "$status" -eq 0 ]
  [[ "$output" != *"Worktrees are inside"* ]]
  [ -f "$REPO-workspace/dev-review/.git" ]
  [ -f "$REPO-linked/.git" ]
}

@test "a template returning to the checkout warns before creating nested directories" {
  local template
  for template in '.././{repo}/new/trees' '../missing/../{repo}/new/trees'; do
    git config gtr.worktrees.dir "$template"
    run resolve_base_dir "$REPO"
    [ "$status" -eq 0 ]
    [[ "$output" == *"Worktrees are inside repository at: new/trees"* ]]
    [ ! -e "$REPO/new" ]
  done
}

@test "a template pointing to the repository itself warns before creation" {
  git config gtr.worktrees.dir '../missing/../{repo}'
  run resolve_base_dir "$REPO"
  [ "$status" -eq 0 ]
  [[ "$output" == *"directly inside the main repository"* ]]
  [ ! -e "${REPO%/*}/missing" ]
}

@test "template containment follows a symlink after a missing path component" {
  ln -s "$REPO" "$REPO-link"
  git config gtr.worktrees.dir '../missing/../{repo}-link/trees'
  run resolve_base_dir "$REPO"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Worktrees are inside repository at: trees"* ]]
}

@test "repo placeholder follows normal config precedence for absolute, relative and home paths" {
  export GTR_WORKTREES_DIR="$REPO-env/{repo}/{repo}"
  [ "$(resolve_base_dir "$REPO")" = "$REPO-env/foo/foo" ]
  git config -f "$GIT_CONFIG_GLOBAL" gtr.worktrees.dir '~/trees/{repo}'
  [ "$(resolve_base_dir "$REPO")" = "$HOME/trees/foo" ]
  git config -f .gtrconfig worktrees.dir 'team/{repo}'
  [ "$(resolve_base_dir "$REPO")" = "$REPO/team/foo" ]
  git config gtr.worktrees.dir 'local/{repo}'
  [ "$(resolve_base_dir "$REPO")" = "$REPO/local/foo" ]
}

@test "doubled braces keep a literal repo token and other placeholders stay unchanged" {
  shopt -s nocasematch
  git config gtr.worktrees.dir 'trees/{{repo}}/{REPO}/{other}/{repo}{repo}'
  [ "$(resolve_base_dir "$REPO")" = "$REPO/trees/{repo}/{REPO}/{other}/foofoo" ]
}

@test "repo names are inserted literally without recursively expanding their contents" {
  local name='app & {repo} [test]'
  mv "$REPO" "$REPO-$name"
  REPO="$REPO-$name"
  cd "$REPO"
  git config gtr.worktrees.dir '{repo}-trees'
  [ "$(resolve_base_dir "$REPO")" = "$REPO/foo-$name-trees" ]
}

@test "a repository named tilde cannot redirect a relative template into HOME" {
  mv "$REPO" "${REPO%/*}/~"
  REPO="${REPO%/*}/~"
  cd "$REPO"
  git config gtr.worktrees.dir '{repo}/trees'
  [ "$(resolve_base_dir "$REPO")" = "$REPO/~/trees" ]
}
