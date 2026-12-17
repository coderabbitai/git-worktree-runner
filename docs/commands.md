# Command reference

[Quick Start](../README.md#quick-start) · [Configuration](configuration.md) · [Troubleshooting](troubleshooting.md)

Use a branch name to select a worktree or `1` for the main checkout.
If multiple worktrees share a branch, use the first field from
[`git gtr list --ids`](#list) as a quoted target.

| Task               | Commands                                                                             |
| ------------------ | ------------------------------------------------------------------------------------ |
| Create or review   | [`new`](#new), [`pr`](#pr)                                                           |
| Find and switch    | [`list`](#list), [`go`](#go), [`gtr cd`](#cd)                                        |
| Work in a checkout | [`run`](#run), [`editor`](#editor), [`ai`](#ai), [`copy`](#copy)                     |
| Rename and remove  | [`mv`](#mv), [`rm`](#rm), [`clean`](#clean)                                          |
| Configure          | [`config`](#config), [`trust`](#trust), [`init`](#init), [`completion`](#completion) |
| Inspect your setup | [`adapter`](#adapter), [`doctor`](#doctor), [`version`](#version), [`help`](#help)   |

## new

`git gtr new <branch> [options]`

Create a worktree. By default, GTR names the folder after the branch and
replaces slashes with hyphens. Use `--folder` to choose a different name.

```bash
git gtr new my-feature
git gtr new hotfix --from v1.2.3             # Start at a tag
git gtr new variant-1 --from-current         # Start at the current branch
git gtr new feature/auth                     # Folder feature-auth
git gtr new feature/search-bar --folder bar  # Folder bar
git gtr new feature/auth --name backend --force
git gtr new search --name prototype          # Folder search-prototype
git gtr new agent-task --porcelain           # Stable output for automation
```

For [multiple checkouts of the same branch](advanced-usage.md#multiple-worktrees-same-branch),
remember that all of them share the branch tip. Use separate branches for
independent edits.

| Option            | Effect                                                                                     |
| ----------------- | ------------------------------------------------------------------------------------------ |
| `--from <ref>`    | Start a new branch at a commit, tag, or branch                                             |
| `--from-current`  | Start a new branch at the tip of the current branch                                        |
| `--remote <name>` | Choose the remote for fetching and the default base                                        |
| `--track <mode>`  | Choose `auto` (default), `remote`, `local`, or `none`                                      |
| `--no-copy`       | Skip file copying                                                                          |
| `--no-fetch`      | Skip git fetch                                                                             |
| `--no-hooks`      | Skip post-create hooks                                                                     |
| `--sparse`        | Inherit sparse-checkout from the base worktree on Git 2.36+, even if disabled in config    |
| `--no-sparse`     | Force a full checkout even when `gtr.sparse.inherit` is on                                 |
| `--force`         | Check out the same branch again. Requires `--name` or `--folder`                           |
| `--name <suffix>` | Append a suffix to the default folder name. Use either `--name` or `--folder`, never both. |
| `--folder <name>` | Custom folder name (replaces default, useful for long branch names)                        |
| `--editor`, `-e`  | Open in editor after creation                                                              |
| `--ai`, `-a`      | Start AI tool after creation                                                               |
| `--yes`           | Non-interactive mode                                                                       |
| `--porcelain`     | Emit stable `key<TAB>value` records. Implies `--yes` and excludes `--editor` and `--ai`    |

By default, new branches start from the selected remote's default branch.
If the repository has no remotes and you have not specified a remote,
GTR skips fetching and uses the local `gtr.defaultBranch` or `HEAD`.
A failed fetch does not switch the base to `HEAD`. To start from the current
commit without fetching, use `git gtr new my-feature --from HEAD --no-fetch`.

When you create another checkout of the same branch, use the target in
the printed commands. For example, after `git gtr new auth --force --name review`,
`git gtr editor auth-review` opens the new checkout. If a branch shadows
the folder name, GTR prints a registered `path:` target instead.

In `auto` mode, GTR uses the local branch if it exists. Otherwise it tracks
a matching remote branch or creates a new branch from the selected base.
Use `--track local` to require an existing local branch or `--track none`
to create a new branch even if a remote branch has the same name.

`--track remote` checks out the selected remote branch and sets it as the upstream.
An existing local branch must have the same tip. GTR sets its upstream to
the selected remote even if it was missing or different. Ahead, behind, or diverged local branches
are rejected without moving them, including with `--force`. Use `--track local` to
check out the existing local tip instead.

On success, `--porcelain` writes exactly three records to stdout for `path`,
`branch`, and `hook_status`. Progress messages and hook output are written to
stderr. If a post-create hook fails, the command exits non-zero and emits no
success records. See [AI agent usage](agent-usage.md) for the format and
recommended safety boundaries.

## pr

`git gtr pr <number|url|branch> [options]`

Create a worktree from a GitHub pull request. GTR uses GitHub CLI (`gh`) for PR lookup.
GTR uses `gh pr checkout --worktree` when available. Its fallback preserves
your configured Git remotes and protocols.
The default local branch is the PR head branch so GitHub CLI can infer the PR from inside the worktree.

```bash
# Choose one of these alternatives
git gtr pr 123                         # Branch and folder from the PR head
git gtr pr 123 --branch review/fix     # Custom local branch
git gtr pr 123 --folder review         # Custom folder name
gtr pr 123 --cd                        # Create and cd with shell integration
```

| Option                  | Effect                                                             |
| ----------------------- | ------------------------------------------------------------------ |
| `--branch <name>`, `-b` | Local branch name to use (default: PR head branch)                 |
| `--repo <repo>`, `-R`   | Repository for `gh pr view`                                        |
| `--remote <name>`       | Override remote/repository used to fetch `refs/pull/<number>/head` |
| `--no-copy`             | Skip file copying                                                  |
| `--no-hooks`            | Skip post-create hooks                                             |
| `--force`               | Check out the same branch again. Requires `--name` or `--folder`   |
| `--name <suffix>`       | Custom folder name suffix                                          |
| `--folder <name>`       | Custom folder name                                                 |
| `--editor`, `-e`        | Open in editor after creation                                      |
| `--ai`, `-a`            | Start AI tool after creation                                       |
| `--yes`                 | Non-interactive mode                                               |

## editor

`git gtr editor <branch> [--editor <name>]`

Open the worktree in the editor selected by `gtr.editor.default` or `--editor`.

```bash
git gtr editor my-feature                    # Uses configured editor
git gtr editor my-feature --editor vscode    # Open in VS Code
```

## ai

`git gtr ai <branch> [--ai <name>] [-- args...]`

Start the agent selected by `gtr.ai.default` or `--ai`. Arguments after `--` go to the agent.

```bash
git gtr ai my-feature                      # Uses configured AI tool
git gtr ai my-feature --ai codex          # Override with different tool
git gtr ai my-feature -- --verbose        # Pass arguments to tool
git gtr ai 1                              # Use AI in main repo
```

## go

`git gtr go <branch>`

Print the worktree path on standard output for use in shell commands.

```bash
cd "$(git gtr go my-feature)"    # Navigate by branch name
cd "$(git gtr go 1)"             # Navigate to main repo
```

## init

`git gtr init <shell> [--as <name>]`

Follow the [Bash, Zsh, or Fish setup](../README.md#git-gtr-go-branch) to
install the `gtr` shell function. Only the function can change the current
shell's directory. Use `--as` if another program already uses the name `gtr`.

```bash
eval "$(git gtr init zsh --as gwtr)"
gwtr cd my-feature
```

### cd

After setup, use the shell function directly.

```bash
gtr new my-feature --cd  # Create and enter a new worktree
gtr pr 123 --cd          # Check out a PR and enter its worktree
gtr cd my-feature        # Switch to an existing worktree
gtr cd 1                 # Return to the main checkout
gtr cd                   # Open the picker (requires fzf)
```

With [fzf](https://github.com/junegunn/fzf) installed, `gtr cd` opens a
picker with a Git log preview. The preview moves below the list in
narrow terminals. Press Enter to switch, Ctrl-N to create a
worktree, Ctrl-E to open an editor, Ctrl-A to launch an agent, Ctrl-D to
remove a worktree, Ctrl-Y to copy files, or Ctrl-R to refresh. Actions use
the selected registered path even when branch names or detached labels repeat.

### Cache and upgrades

`git gtr init <shell>` reuses cached output only when both the installed version and shell integration schema match. Keep the invocation in your shell configuration so upgrades refresh the helpers automatically. If your existing setup sources a cache file directly or checks a hard-coded `init=` value, replace it with the [setup instructions](../README.md#git-gtr-go-branch), then restart your shell or run the matching setup command in the current shell. Upgrades to the v4 trust format require reviewing commands again with `git gtr trust`.

Shell startup can run in any directory. GTR generates the helpers without loading repository settings. The helpers check Git configuration when they use it, including before running `postCd` hooks.

The cache lives under `${XDG_CACHE_HOME:-$HOME/.cache}/gtr/`. New cache directories and files are private to your user. Each invocation checks ownership and write permissions, including parent directories and any XDG symlink targets. If the location is unsafe or unavailable, `git gtr init` returns fresh shell integration without reading or updating that cache.

## run

`git gtr run <branch> [--] <command...>`

Run a command in the worktree directory.

```bash
git gtr run my-feature npm test             # Run tests
git gtr run my-feature npm run dev          # Start dev server
git gtr run feature-auth git status         # Run git commands
git gtr run 1 npm run build                 # Run in main repo
```

## rm

`git gtr rm <branch>... [options]`

Preview the worktree before removing it. By default, `rm` keeps the local
branch. Add `--delete-branch` to request branch deletion or `--yes` to skip
confirmation.

```bash
git gtr rm my-feature --dry-run
git gtr rm my-feature
```

For multiple targets, use `git gtr rm feature/auth feature/api -n`. The preview
reports changes, untracked files, and locks without running removal hooks.
With `--delete-branch` it also checks for commits missing from the default base.

**Check for files you need before removing a worktree.** `--force` can discard
local changes and continue past a failing pre-remove hook. Even without it, Git can delete ignored files and untracked
files hidden by `status.showUntrackedFiles=no`. Locked worktrees remain
blocked. See [removal previews](advanced-usage.md#removal-previews)
for the limits of these checks.

## mv

`git gtr mv <old> <new> [--force] [--yes]`

Rename the worktree directory and its local branch together. You can also use `git gtr rename`.

```bash
git gtr mv feature-wip feature-auth      # Rename worktree and branch
git gtr mv old-name new-name --yes       # Skip confirmation
```

The remote branch stays unchanged. `--force` passes a single `--force` to
`git worktree move`. If the worktree is locked, check why before unlocking
it with `git worktree unlock <path>` and retrying the rename.

## copy

`git gtr copy <target>... [options] [-- <pattern>...]`

Copy files from the main checkout to one or more existing worktrees.
Quote glob patterns so your shell passes them to GTR unchanged.

```bash
git gtr copy my-feature                       # Uses gtr.copy.include patterns
git gtr copy my-feature -- ".env*"            # Explicit pattern
git gtr copy my-feature -- ".env*" "*.json"   # Multiple patterns
git gtr copy -a -- ".env.example"             # Copy to all linked worktrees
git gtr copy my-feature -n -- "**/.env*"      # Dry-run preview
```

| Option            | Effect                                            |
| ----------------- | ------------------------------------------------- |
| `-n, --dry-run`   | Preview without copying                           |
| `-a, --all`       | Copy to all worktrees                             |
| `--from <source>` | Copy from different worktree (default: main repo) |

## list

`git gtr list [--porcelain | --ids]` (alias `ls`)

The table marks the current worktree with `*` and labels the main checkout
with `[main repo]`. Use `--porcelain` for machine-readable output.
Use `--ids` for tab-separated registered identity, branch, and status fields.
Pass the first field as a quoted command target to select one exact worktree.
See [registered identities](advanced-usage.md#multiple-worktrees-same-branch)
for the path escaping rules.

## config

Use `git gtr config` without arguments to list settings. Read all sources by
default, or select one scope. Writes default to the current repository.
The `--system` flag is available only for reads.

```text
git gtr config [list] [--local|--global|--system]
git gtr config get <key> [--local|--global|--system]
git gtr config set <key> <value> [--local|--global]
git gtr config add <key> <value> [--local|--global]
git gtr config unset <key> [--local|--global]
```

Use `set` for a single setting and `add` to append a copy pattern or hook.

```bash
git gtr config set gtr.editor.default cursor
git gtr config set gtr.ai.default claude --global
git gtr config get gtr.editor.default
git gtr config add gtr.copy.include "**/.env.example"
git gtr config list --local
git gtr config unset gtr.editor.default
```

See the [configuration guide](configuration.md) for shared defaults,
environment variables, and examples.

## clean

`git gtr clean [options]`

Run `git gtr clean` to remove empty worktree directories and prune stale
registrations. To clean up after a review, preview matching worktrees first.

```bash
git gtr clean --merged --closed --to main --dry-run
git gtr clean --merged --closed --to main
```

| Option            | Effect                                                                    |
| ----------------- | ------------------------------------------------------------------------- |
| `--merged`        | Remove worktrees whose branches have merged PRs/MRs (keeps the branch)    |
| `--closed`        | Remove worktrees whose branches have closed PRs/MRs (keeps the branch)    |
| `--to <ref>`      | Limit PR/MR cleanup to PRs/MRs targeting the given base ref               |
| `--dry-run`, `-n` | Preview changes without removing                                          |
| `--yes`, `-y`     | Non-interactive mode (skip confirmation prompts)                          |
| `--force`, `-f`   | Force removal even if worktree has uncommitted changes or untracked files |

PR/MR cleanup requires an authenticated GitHub CLI (`gh`) or GitLab CLI
(`glab`). GTR detects the [provider](configuration.md#provider-settings)
from `origin`. Preview with `--dry-run` and avoid moving worktrees during cleanup.

Cleanup keeps local branches, reflogs, and branch configuration. `--force`
can discard local changes. Both `--force` and `--yes` automatically confirm
pruning locked entries whose directories are missing.
See [cleanup safeguards](advanced-usage.md#pr-and-mr-cleanup).

## trust

Run `git gtr trust` to review hooks and editor or AI defaults from
`.gtrconfig`. GTR ignores those entries until you approve them. Review any
scripts they invoke too. Approval covers the command text, so later changes
to those scripts can run without a new prompt.

Changes to the commands, repository identity, or shared history can require
[fresh approval](configuration.md#command-trust). Git configuration
has separate [ownership and permission checks](configuration.md#configuration-safety)
that `git gtr trust` cannot override.

## completion

`git gtr completion <bash|zsh|fish>` prints completion code for your shell.
See [shell completions](configuration.md#shell-completions) for manual setup.

## adapter

`git gtr adapter` (alias `adapters`) lists built-in editor and AI adapters
and their availability. Generic tool names must resolve to safe commands
on `PATH`. GTR rejects paths such as `./tool` and shell wrappers such as
`sh -c ...`. Adapters such as `claude`, `cursor`, and `nano` accept flags.

```bash
git gtr config set gtr.editor.default "nano -w"
git gtr config set gtr.ai.default "claude --continue"
```

## doctor

Run `git gtr doctor` to check Git, the repository, worktree location, editor,
AI tool, and hosting provider. See [troubleshooting](troubleshooting.md)
for help with common failures.

## version

`git gtr version`, `git gtr --version`, and `git gtr -v` print the installed version.

## help

Run `git gtr` or `git gtr help` for a quick start and `git gtr help --all` for
the expanded reference. Git can intercept `git gtr --help` to look for a man page.
For a specific command, use `git gtr help new` or `git gtr new --help`.
