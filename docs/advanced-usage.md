# Advanced Usage Guide

> Advanced workflows and patterns for git-worktree-runner

[Back to README](../README.md) | [Configuration](configuration.md) | [Troubleshooting](troubleshooting.md)

---

## Table of Contents

- [Repository Scoping](#repository-scoping)
- [Working with Multiple Branches](#working-with-multiple-branches)
- [Working with Multiple Repositories](#working-with-multiple-repositories)
- [Custom Workflow Scripts](#custom-workflow-scripts)
- [CI/CD Integration](#cicd-integration)
- [Multiple Worktrees Same Branch](#multiple-worktrees-same-branch)
- [Parallel AI Development](#parallel-ai-development)
- [Cleanup Safeguards](#cleanup-safeguards)
- [Sparse-Checkout Inheritance](#sparse-checkout-inheritance)

---

## Repository Scoping

**gtr is repository-scoped** - each git repository has its own independent set of worktrees:

- Run `git gtr` commands from within any git repository
- Worktree folders are named after their branch names
- Each repo manages its own worktrees independently
- Switch repos with `cd`, then run `git gtr` commands for that repo

---

## Working with Multiple Branches

```bash
# Terminal 1: Work on feature
git gtr new feature-a
git gtr editor feature-a

# Terminal 2: Review PR
git gtr pr 123 --editor

# Terminal 3: Navigate to main branch (repo root)
gtr cd 1                  # With shell integration (git gtr init)
cd "$(git gtr go 1)"     # Without shell integration
```

---

## Working with Multiple Repositories

Each repository has its own independent set of worktrees. Switch repos with `cd`:

```bash
# Frontend repo
cd ~/GitHub/frontend
git gtr list
# BRANCH          PATH
# main [main]     ~/GitHub/frontend
# auth-feature    ~/GitHub/frontend-worktrees/auth-feature
# nav-redesign    ~/GitHub/frontend-worktrees/nav-redesign

git gtr editor auth-feature      # Open frontend auth work
git gtr ai nav-redesign          # AI on frontend nav work

# Backend repo (separate worktrees)
cd ~/GitHub/backend
git gtr list
# BRANCH          PATH
# main [main]     ~/GitHub/backend
# api-auth        ~/GitHub/backend-worktrees/api-auth
# websockets      ~/GitHub/backend-worktrees/websockets

git gtr editor api-auth          # Open backend auth work
git gtr ai websockets            # AI on backend websockets

# Switch back to frontend
cd ~/GitHub/frontend
git gtr editor auth-feature      # Opens frontend auth
```

**Key point:** Each repository has its own worktrees. Use branch names to identify worktrees.

---

## Custom Workflow Scripts

Create a `.gtr-setup.sh` in your repo:

```bash
#!/bin/sh
# .gtr-setup.sh - Project-specific git gtr configuration

git gtr config set gtr.worktrees.prefix "dev-"
git gtr config set gtr.editor.default cursor

# Copy configs
git gtr config add gtr.copy.include ".env.example"
git gtr config add gtr.copy.include "docker-compose.yml"

# Setup hooks
git gtr config add gtr.hook.postCreate "docker-compose up -d db"
git gtr config add gtr.hook.postCreate "npm install"
git gtr config add gtr.hook.postCreate "npm run db:migrate"
```

Then run: `sh .gtr-setup.sh`

---

## CI/CD Integration

Perfect for CI/CD or scripts with non-interactive mode:

```bash
# Create worktree without prompts
git gtr new ci-test --yes --no-copy

# Remove without confirmation
git gtr rm ci-test --yes --delete-branch
```

**Flags for automation:**

| Flag              | Description                          |
| ----------------- | ------------------------------------ |
| `--yes`           | Skip all confirmation prompts        |
| `--no-copy`       | Skip file copying (faster)           |
| `--no-fetch`      | Skip git fetch (use existing refs)   |
| `--no-hooks`      | Skip post-create hooks               |
| `--delete-branch` | Delete branch when removing worktree |

---

## Multiple Worktrees Same Branch

Git normally prevents checking out a branch twice. For a second checkout
of the same branch, use `--force` with either `--name` (append a suffix) or
`--folder` (choose the entire folder name).

```bash
git gtr new feature-auth
git gtr new feature-auth --force --name backend  # feature-auth-backend/
git gtr new feature-auth --force --folder preview  # preview/
```

All three checkouts share the same branch tip. Committing in one can leave
the others with stale files and indexes. Use separate branches for
[parallel edits](#parallel-ai-development).

Commands that target a worktree resolve exact checked-out branch names first.
If no branch matches, a literal folder name under the configured worktrees
directory (without the configured prefix) can select a registered worktree,
including a `--name` variant or a custom `--folder`. For example,
`git gtr go feature-auth-backend` selects the named variant above. A slash branch
such as `feature/auth` never selects a different branch just because its folder
is named `feature-auth`. Unregistered directories and `.`/`..` targets are rejected;
ID `1` always selects the main repository.

For an unambiguous target, use the first field of `git gtr list --ids`.
This format emits three tab-separated fields: registered identity, branch, status.
An identity is `path:<absolute registered path>`, escaping backslash as `\\`,
tab as `\t`, and newline as `\n`. For example,
`git gtr editor 'path:/projects/repo-worktrees/feature-auth-backend'` opens that
exact worktree. Pass the identity unchanged as one quoted argument to `go`, `rm`,
`copy` (including `--from`), `editor`, `ai`, or `run`. The picker uses these
identities for every action, so duplicate branches and detached worktrees remain
distinct. Paths must match this repository's current registry; arbitrary
directories, symlink aliases, and stale identities are rejected. Main-repository
removal remains prohibited. The existing `list --porcelain` format is unchanged.
Newline-containing worktree paths require Git with NUL-delimited worktree listings;
older Git versions reject such listings to prevent selecting a truncated path.

---

## Parallel AI Development

Open four terminals in the same clone with a default remote. Each command
pair creates a separate branch and starts an installed agent in that worktree. Give the
agent its task once it opens. You can also use the same agent in every terminal.

```bash
# Terminal 1 — Implement sign-in
git gtr new auth
git gtr ai auth --ai claude

# Terminal 2 — Build API endpoints
git gtr new api
git gtr ai api --ai codex

# Terminal 3 — Write checkout tests
git gtr new tests
git gtr ai tests --ai opencode

# Terminal 4 — Refactor UI components
git gtr new ui
git gtr ai ui --ai copilot
```

Run `git gtr list` to see the paths or `git gtr run api git status -sb`
to inspect one branch. Review and merge the changes from each branch
separately. Worktrees on the same machine can still share resources such
as ports and databases.

---

## Cleanup Safeguards

### Removal previews

`git gtr rm --dry-run` (`-n`) shows each worktree's path, branch or detached
HEAD, tracked changes, untracked files, and lock status. It skips removal,
branch deletion, and the `preRemove` and `postRemove` hooks. Hook approvals
stay unchanged. An invalid target makes the command exit nonzero after it
reports the remaining valid targets.

Before reading status, the preview verifies the worktree registration and
checks Git configuration for the target and its initialized submodules,
including worktree-specific settings and included files. It uses the target's
own index and disables optional index writes. The preview sets
[`core.fsmonitor=false`](https://git-scm.com/docs/git-config#Documentation/git-config.txt-corefsmonitor)
to disable filesystem monitoring on Git 2.36 and later. Older versions may
try to run `false` as a hook, and versions before 2.26 may miss changes.
Git can still run configured clean or process filters, which may write their
own state. Other Git restrictions and hook failures can prevent actual removal.

- Modified tracked files block removal without `--force`. A locked worktree
  remains blocked even with GTR's single `--force`.
- The preview shows untracked files even when `status.showUntrackedFiles=no`
  hides them. With that setting Git can delete them without `--force`.
  Ignored files can also be lost during removal.
- With `--delete-branch`, the preview counts branch commits unreachable from
  the default base selected by `new`. It checks the local remote-tracking ref
  first, then the corresponding local branch, without fetching. Missing refs
  or incomplete history produce an unknown count. Remote-tracking refs can
  be stale, and squash merges or rebases can change commit identities. The
  count alone cannot tell you whether the changes were merged.

### PR and MR cleanup

`git gtr clean --merged --closed --dry-run` checks registered worktrees
without pruning, fetching, running removal hooks, or deleting empty folders.
The preview works even if the configured base directory is missing. Actual
PR/MR removal waits until that directory exists. Avoid moving or replacing
worktrees during cleanup because Git removes by path.

PR/MR cleanup reports each retained branch and preserves its reflog and
configuration. Git's [expected-tip check](https://git-scm.com/docs/git-update-ref)
cannot also guard against concurrent checkouts, and
[`git branch -D`](https://git-scm.com/docs/git-branch) lacks that tip check.
Review branch tips and coordinate other Git operations before deleting branches
separately. `--force` can discard local changes but still checks the provider
tip and protects active worktrees.

Git skips locked entries when pruning. If a locked worktree's directory is
missing, `git gtr clean` offers to unlock and prune that entry. Either `--force`
or `--yes` confirms automatically. Check for unmounted drives before proceeding.

---

## Sparse-Checkout Inheritance

When working in a large monorepo, a base worktree often uses [sparse-checkout](https://git-scm.com/docs/git-sparse-checkout) to materialize only a slice of the tree. `gtr` carries that slice into the worktrees you branch off it, so feature worktrees stay lean instead of exploding into the full repo.

```bash
# my-app is a sparse worktree checking out only apps/my-app + packages.
# A feature branch off it inherits the same cone automatically:
git gtr new my-app-feature-xyz --from my-app

# The new worktree contains only the inherited sparse slice:
ls "$(git gtr go my-app-feature-xyz)"
git -C "$(git gtr go my-app-feature-xyz)" sparse-checkout list

# Opt out for a single command (full checkout):
git gtr new big-refactor --from my-app --no-sparse
```

**How it works:**

- On Git 2.36+, gtr inspects the worktree holding the base ref (`--from`, falling back to the current worktree). If it has valid sparse-checkout settings, gtr creates the new worktree from that source so Git copies its patterns and per-worktree config before checkout — the full tree is never written to disk.
- Git 2.17–2.35 keeps the existing full-checkout behavior. An explicit `--sparse` request prints a warning that inheritance requires Git 2.36+.
- Controlled by `gtr.sparse.inherit` (default on). Use `--sparse` / `--no-sparse` to override per command.
- Full-checkout repositories are unaffected — they always get a full checkout.

> [!NOTE]
> Sparse-checkout is per-worktree, not per-branch. Inheriting "from `my-app`" copies the live sparse settings and worktree-specific Git config of the `my-app` worktree, not anything stored on the branch itself. If the same branch is checked out more than once, gtr prefers the current matching worktree; otherwise it warns and creates a full checkout rather than choosing arbitrarily.

---

[Back to README](../README.md) | [Configuration](configuration.md) | [Troubleshooting](troubleshooting.md)
