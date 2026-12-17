#!/usr/bin/env bash

# ── Per-command help functions ───────────────────────────────────────────────
# Each _help_<command>() provides detailed help for a single command.
# Dispatched by cmd_help when a command argument is provided.

# Print usage, options, examples, and repository-root semantics for git gtr new.
_help_new() {
  cat <<'EOF'
git gtr new - Create a new worktree

Usage: git gtr new <branch> [options]

Creates a new git worktree with the given branch name. The worktree folder
is named after the branch (slashes and special chars become hyphens, e.g.,
feature/user-auth becomes folder "feature-user-auth").

New branches start at the default remote branch. With no remotes or
configured defaults, they start at HEAD. Use --from to choose a different base.
To create and enter a worktree, run 'gtr new <branch> --cd' after shell setup
(see 'git gtr help init').

For bare repositories, configuration and copied files come from the bare Git
directory itself. The default worktree directory is its sibling <name>-worktrees.

Options:
  --from <ref>        Create from a specific ref (default: default branch)
  --from-current      Create from the current branch (for parallel variants)
  --remote <name>     Remote used for default base refs (default: gtr.defaultRemote)
  --track <mode>      Branch tracking mode: auto|remote|local|none (default: auto)
                      auto: uses local first, then remote, then creates new
                      remote: requires the remote tip and sets its upstream;
                              existing local branches must have the same tip
  --no-copy           Skip file copying (gtr.copy.include patterns)
  --no-fetch          Skip git fetch before creating
  --no-hooks          Skip post-create hooks
  --sparse            Inherit sparse-checkout from the base worktree (Git 2.36+)
  --no-sparse         Force a full checkout (override gtr.sparse.inherit)
  --force             Allow same branch in multiple worktrees
                      (requires --name or --folder to distinguish them)
  --name <suffix>     Custom folder name suffix (appended after branch name)
  --folder <name>     Custom folder name (replaces default entirely)
  --yes               Non-interactive mode (skip prompts)
  --porcelain         Machine-readable key<TAB>value output (implies --yes)
                      Cannot be combined with --editor or --ai
  -e, --editor        Open in editor after creation
  -a, --ai            Start AI tool after creation

Examples:
  git gtr new feature/user-auth                 # Folder: feature-user-auth
  git gtr new hotfix --from v2.0.0              # Branch from tag
  git gtr new my-feature --from-current         # Branch from current HEAD
  git gtr new agent-task --porcelain             # Stable output for automation
  git gtr new feature -e -a                     # Create, open editor + AI
  git gtr new feature --force --name backend    # Second worktree for same branch
  git gtr new feature --folder my-dir           # Custom folder name
EOF
}

_help_pr() {
  cat <<'EOF'
git gtr pr - Create a worktree for a GitHub pull request

Usage: git gtr pr <number|url|branch> [options]

Creates a worktree from a GitHub pull request, similar to gh pr checkout.
Uses gh's native worktree checkout when available and a compatible fallback
otherwise, preserving configured Git remotes and protocols.
The default local branch is the PR head branch so GitHub CLI can infer the PR
from inside the worktree. Requires GitHub CLI (gh) for PR lookup.

Options:
  -b, --branch <name>  Local branch name to use (default: PR head branch)
  -R, --repo <repo>    Select GitHub repository for gh pr view
  --remote <name>      Override remote/repository used to fetch refs/pull/<number>/head
  --no-copy            Skip file copying (gtr.copy.include patterns)
  --no-hooks           Skip post-create hooks
  --force              Allow same branch in multiple worktrees
                       (requires --name or --folder to distinguish worktrees)
  --name <suffix>      Custom folder name suffix (appended after branch name)
  --folder <name>      Custom folder name (replaces default entirely)
  --yes                Non-interactive mode (skip prompts)
  -e, --editor         Open in editor after creation
  -a, --ai             Start AI tool after creation

Examples:
  git gtr pr 123                         # Branch/folder from PR head branch
  git gtr pr 123 --branch review/fix     # Custom local branch
  git gtr pr https://github.com/OWNER/REPO/pull/123 --folder review
  gtr pr 123 --cd                        # With shell integration
EOF
}

_help_editor() {
  cat <<'EOF'
git gtr editor - Open worktree in editor

Usage: git gtr editor <branch> [--editor <name>]

Opens the specified worktree in your configured editor. Uses the default
editor from gtr.editor.default config, or the --editor flag to override.
Configured workspace files must resolve inside the worktree, including symlinks.
Invalid workspace paths fall back to opening the worktree folder.

Options:
  --editor <name>     Override the default editor for this invocation

Special:
  Use '1' to open the main repo root: git gtr editor 1

Available editors:
  antigravity, cursor, emacs, idea, nano, nvim, pycharm, sublime, vim,
  vscode, webstorm, zed, none (or any safe command in your PATH)
  Legacy compatibility: atom

Examples:
  git gtr editor my-feature                     # Uses default editor
  git gtr editor my-feature --editor vscode     # Override with vscode
  git gtr editor my-feature --editor "nano -w"  # Override-backed adapter with flags
  git gtr editor 1                              # Open main repo
EOF
}

_help_ai() {
  cat <<'EOF'
git gtr ai - Start AI coding tool in worktree

Usage: git gtr ai <branch> [--ai <name>] [-- args...]

Starts your configured AI coding tool in the specified worktree. Uses the
default AI tool from gtr.ai.default config, or the --ai flag to override.
Arguments after -- are passed through to the AI tool.

Options:
  --ai <name>         Override the default AI tool for this invocation

Special:
  Use '1' to start AI in the main repo root: git gtr ai 1

Available AI tools:
  antigravity, aider, auggie, claude, codex, copilot, cursor, gemini,
  opencode, none (or any safe command in your PATH)
  Legacy compatibility: continue

Examples:
  git gtr ai my-feature                         # Uses default AI tool
  git gtr ai my-feature --ai aider              # Override with aider
  git gtr ai my-feature --ai "claude --continue"
  git gtr ai my-feature -- --verbose            # Pass args to AI tool
  git gtr ai 1                                  # AI in main repo
EOF
}

_help_go() {
  cat <<'EOF'
git gtr go - Print worktree path

Usage: git gtr go <branch>

Prints the absolute path to the specified worktree. Useful for navigation
with cd or for scripting. For direct cd support, use shell integration:
  git gtr help init              # see setup instructions
  gtr cd <branch>                # then navigate directly

Special:
  Use '1' for the main repo root: git gtr go 1

Examples:
  git gtr go my-feature                         # Print path
  cd "$(git gtr go my-feature)"                 # Navigate to worktree
  gtr cd my-feature                             # With shell integration
EOF
}

_help_run() {
  cat <<'EOF'
git gtr run - Execute command in worktree

Usage: git gtr run <branch> <command...>

Runs the specified command in the worktree directory. The command and all
its arguments are executed with the worktree as the working directory.

Special:
  Use '1' to run in the main repo root: git gtr run 1 <command>

Examples:
  git gtr run my-feature npm test               # Run tests
  git gtr run my-feature git status             # Check git status
  git gtr run my-feature npm run dev            # Start dev server
  git gtr run 1 npm run build                   # Build in main repo
EOF
}

_help_list() {
  cat <<'EOF'
git gtr list - List all worktrees

Usage: git gtr list [--porcelain | --ids]
       git gtr ls [--porcelain | --ids]

The table marks the current worktree with * and the main checkout with [main repo].

Options:
  --porcelain         Machine-readable output (one worktree per line)
  --ids               TSV: registered identity, branch, status (escaped fields)

Pass the first field from --ids as a quoted target to go, rm, copy, editor,
ai, or run. It selects that exact registered worktree, including duplicates
and detached worktrees. Identity format: path:<absolute path>, with backslash,
tab and newline escaped as \\, \t and \n.
Main-repository removal is still prohibited; unregistered paths are rejected.

Examples:
  git gtr list                                  # Human-readable table
  git gtr ls --porcelain                        # Machine-readable output
EOF
}

_help_rm() {
  cat <<'EOF'
git gtr rm - Remove worktree(s)

Usage: git gtr rm <branch> [<branch>...] [options]

Removes one or more worktrees. Real removal runs pre-remove and post-remove
hooks. --force allows removal to continue after a pre-remove hook fails.

Options:
  --dry-run, -n       Preview paths, changes and locks without running removal hooks
  --delete-branch     Also delete the git branch after removing the worktree
  --force             Force removal even if worktree has uncommitted changes
  --yes               Skip confirmation prompts

Examples:
  git gtr rm my-feature -n --delete-branch       # Preview without removal
  git gtr rm my-feature                         # Remove worktree
  git gtr rm my-feature --delete-branch         # Remove worktree + branch
  git gtr rm feat-1 feat-2 feat-3               # Remove multiple
  git gtr rm my-feature --force --yes           # Force, no prompts

With --delete-branch, the preview counts commits unreachable from the local
default base without fetching. Missing refs or incomplete history give an
unknown count. Squash merges, rebases and stale refs can mislead.
--force can discard uncommitted work. Locked worktrees remain blocked.
Ignored files and untracked files hidden by status.showUntrackedFiles=no
can be deleted even without --force. Git status filters may run during preview.
EOF
}

_help_mv() {
  cat <<'EOF'
git gtr mv - Rename worktree and branch

Usage: git gtr mv <old> <new> [options]
       git gtr rename <old> <new> [options]

Renames both the worktree folder and its local branch. The remote branch
is not renamed (push the new branch and delete the old one manually).

Options:
  --force             Pass --force to git worktree move (unlock first)
  --yes               Skip confirmation prompts

Examples:
  git gtr mv feature-wip feature-auth           # Rename worktree + branch
  git gtr rename old-name new-name              # Alias for mv
  git gtr mv old-name new-name --yes            # Skip confirmation
EOF
}

_help_copy() {
  cat <<'EOF'
git gtr copy - Copy files between worktrees

Usage: git gtr copy <target>... [options] [-- <pattern>...]

Copies files from the main repo (or another worktree) to the specified
target worktree(s). Uses gtr.copy.include/exclude config patterns by
default. Patterns after -- override configured patterns.

Options:
  -n, --dry-run       Preview what would be copied without copying
  -a, --all           Copy to all worktrees
  --from <source>     Copy from a different worktree (default: main repo)

Patterns:
  Glob patterns like ".env*", "*.json", "**/.env*" are supported.
  Configure defaults: git gtr config add gtr.copy.include ".env*"

Examples:
  git gtr copy my-feature                       # Uses configured patterns
  git gtr copy my-feature -- ".env*"            # Explicit pattern
  git gtr copy my-feature -- ".env*" "*.json"   # Multiple patterns
  git gtr copy -a -- ".env*"                    # Update all worktrees
  git gtr copy my-feature -n -- "**/.env*"      # Dry-run preview
  git gtr copy feat --from other-feat           # Copy between worktrees
EOF
}

_help_config() {
  cat <<'EOF'
git gtr config - Manage configuration

Usage: git gtr config [list] [--local|--global|--system]
       git gtr config get <key> [--local|--global|--system]
       git gtr config set <key> <value> [--local|--global]
       git gtr config add <key> <value> [--local|--global]
       git gtr config unset <key> [--local|--global]

Manages gtr configuration stored in git config. Supports local (repo),
global (user), and system scopes. Team defaults can also be set in
.gtrconfig (gitconfig syntax, committed to repo).

Actions:
  list      Show all gtr.* config values (default when no args)
  get       Read a config value (merged from all sources by default)
  set       Set a single value (replaces existing)
  add       Add a value (for multi-valued keys like hooks, copy patterns)
  unset     Remove a config value

Scope flags:
  --local   Target local git config (.git/config)
  --global  Target global git config (~/.gitconfig)
  --system  Read-only for list/get (write requires root)

Examples:
  git gtr config                                # List all config
  git gtr config list --local                   # List local config only
  git gtr config set gtr.editor.default cursor  # Set default editor
  git gtr config set gtr.editor.default "code --wait"
  git gtr config add gtr.copy.include ".env*"   # Add copy pattern
  git gtr config get gtr.ai.default             # Get AI tool setting
  git gtr config unset gtr.worktrees.prefix     # Remove prefix setting

Generic editor/AI defaults must be safe PATH commands. Filesystem paths
such as ./tool and shell-wrapper forms such as sh -c ... are rejected.
Override-backed adapters like claude, cursor, and nano may include flags.
EOF
}

_help_doctor() {
  cat <<'EOF'
git gtr doctor - Health check

Usage: git gtr doctor

Verifies your setup: git installation, repo state, worktrees directory,
configured editor, configured AI tool, OS detection, and hosting provider.
Shows actionable guidance for any issues found.

Examples:
  git gtr doctor                                # Run health check
EOF
}

_help_adapter() {
  cat <<'EOF'
git gtr adapter - List available adapters

Usage: git gtr adapter

Lists all built-in editor and AI tool adapters, along with their availability
on the current system. Safe PATH commands can also be used without a built-in
adapter. Path-based commands like ./tool and shell wrappers like sh -c are
rejected, while override-backed adapters such as claude, cursor, and nano may
include flags.

Examples:
  git gtr adapter                               # Show all adapters
EOF
}

_help_clean() {
  cat <<'EOF'
git gtr clean - Remove stale worktrees

Usage: git gtr clean [options]

Removes empty worktree directories and optionally removes worktrees whose
PRs/MRs have been merged or closed. Auto-detects GitHub (gh) or GitLab
(glab) from the remote URL.

PR/MR cleanup keeps local branches and their metadata, even with --force,
to protect concurrent checkouts. Review and delete retained branches
separately after coordinating other Git operations.

Also detects registry entries that are locked but whose directories no
longer exist (git worktree prune skips locked entries) and offers to
unlock and prune them. Confirmed automatically with --force or --yes.

Options:
  --merged            Also remove worktrees with merged PRs/MRs
  --closed            Also remove worktrees with closed PRs/MRs
  --to <ref>          Only remove worktrees for PRs/MRs targeting <ref>
  --yes, -y           Skip confirmation prompts
  --dry-run, -n       Show what would be removed without removing
  --force, -f         Force removal even if worktree has uncommitted changes or untracked files

Examples:
  git gtr clean                                 # Clean empty directories
  git gtr clean --merged                        # Also clean merged PRs
  git gtr clean --closed                        # Also clean closed PRs
  git gtr clean --merged --closed --to main     # Clean merged or closed PRs targeting main
  git gtr clean --merged --dry-run              # Preview PR cleanup
  git gtr clean --merged --yes                  # Auto-confirm everything
  git gtr clean --merged --force                # Force-clean, ignoring local changes
  git gtr clean --merged --force --yes          # Force-clean and auto-confirm
EOF
}

_help_completion() {
  cat <<'EOF'
git gtr completion - Generate shell completions

Usage: git gtr completion <shell>

Generates shell completion script for the specified shell. Add to your
shell configuration for tab completion of git gtr commands and options.

Supported shells: bash, zsh, fish

Setup:
  Homebrew installs native shell completions automatically.

  # Bash (manual setup, add to ~/.bashrc)
  source <(git gtr completion bash)

  # Zsh (manual setup, add to ~/.zshrc BEFORE compinit)
  eval "$(git gtr completion zsh)"

  # Fish (manual setup)
  mkdir -p ~/.config/fish/completions
  git gtr completion fish > ~/.config/fish/completions/git-gtr.fish
EOF
}

_help_init() {
  cat <<'EOF'
git gtr init - Generate shell integration

Usage: git gtr init <shell> [--as <name>]

Generates shell functions for enhanced features like 'gtr cd <branch>',
'gtr new <branch> --cd', and 'gtr pr <number> --cd', which can change the
current shell directory.
Add to your shell configuration.

Output is cached under ${XDG_CACHE_HOME:-$HOME/.cache}/gtr/.
Each invocation checks the installed version and shell integration schema,
regenerating outdated helpers before returning them.
New cache directories and files are private. Ownership and write permissions
are checked through the parent path; unsafe or unavailable caches are bypassed.
Replace older setup snippets that source a cache directly or check a hard-coded
'init=' value, then restart your shell or run the matching setup command below.
Upgrades to the v4 trust format require reviewing commands with 'git gtr trust'.

Supported shells: bash, zsh, fish

Options:
  --as <name>   Set custom function name (default: gtr)
                Useful if 'gtr' conflicts with another command (e.g., GNU tr)

Setup (validates the cache on each shell startup):
  # Bash (add to ~/.bashrc)
  eval "$(git gtr init bash)"

  # Zsh (add to ~/.zshrc)
  eval "$(git gtr init zsh)"

  # Fish (add to ~/.config/fish/config.fish)
  git gtr init fish | source

  # Custom function name (avoids conflict with coreutils gtr)
  eval "$(git gtr init zsh --as gwtr)"

After setup:
  gtr new my-feature --cd                        # create and cd into worktree
  gtr pr 123 --cd                                # create PR worktree and cd
  gtr cd my-feature                             # cd to worktree
  gtr cd 1                                      # cd to main repo
  gtr cd                                        # interactive picker (requires fzf)
  gtr <command>                                 # same as git gtr <command>

Command palette (gtr cd with no arguments, requires fzf):
  enter       cd into selected worktree
  ctrl-e      open in editor
  ctrl-a      start AI tool
  ctrl-d      remove worktree (with confirmation)
  ctrl-y      copy files to worktree
  ctrl-r      refresh list
  esc         cancel
EOF
}

_help_trust() {
  cat <<'EOF'
git gtr trust - Trust .gtrconfig commands

Usage: git gtr trust

Reviews and approves executable commands defined in the repository's
.gtrconfig file. Hooks and editor/AI defaults from .gtrconfig are not
used until explicitly trusted.

This prevents malicious contributors from injecting arbitrary shell
commands via shared .gtrconfig files. Trust is stored per repository
path, Git and object database directory identities, executable command
definitions, and approved commit history in ~/.config/gtr/trusted/.
Replacing either directory, switching to unrelated history, or changing
those commands requires new approval. Older approvals require renewal.
Normal commits and related branches retain approval. Create an initial
commit before approving commands; missing history is not fetched.

Approval includes scripts and programs invoked by these commands. Their
contents are not hashed or pinned; review delegated code and trust its
contributors before approving.

Trust requires known filesystem birth times for both the common Git
directory and the object database directory. If either is unavailable,
.gtrconfig executable commands remain untrusted.

Hooks and defaults from your local git config (.git/config, ~/.gitconfig)
are always trusted since you control those files directly.

Examples:
  git gtr trust                                 # Review and approve commands
EOF
}

_help_version() {
  cat <<'EOF'
git gtr version - Show version

Usage: git gtr version
EOF
}

# ── Main help command ────────────────────────────────────────────────────────

cmd_help() {
  local command="${1:-}"

  if [ -z "$command" ]; then
    cat <<'EOF'
git gtr - Git worktree runner
Usage: git gtr <command> [options]

QUICK START
  git gtr new auth               Create a worktree for auth
  git gtr list                   Find your worktrees (* marks the current one)
  git gtr run auth git status    Run a command there
  git gtr rm auth --dry-run      Preview removal

SWITCH WORKTREES
  cd "$(git gtr go auth)"        Bash or Zsh, no setup needed
  gtr cd auth                    With shell integration (git gtr help init)
  gtr cd                         Picker with fzf and shell integration

MORE COMMANDS
  pr, editor, ai, copy, mv, clean, config, trust, completion, adapter,
  doctor, version

Run 'git gtr help <command>' for examples or 'git gtr help --all' for details.
EOF
    return 0
  fi

  # Map aliases to canonical names
  case "$command" in
    --all)    command="full" ;;
    ls)       command="list" ;;
    rename)   command="mv" ;;
    adapters) command="adapter" ;;
  esac

  # Dispatch to per-command help function
  local help_func="_help_${command//-/_}"
  if type "$help_func" >/dev/null 2>&1; then
    "$help_func"
  else
    log_error "No help available for: $command"
    echo "Use 'git gtr help' for available commands" >&2
    return 1
  fi
}

# Expanded reference for git gtr help --all
_help_full() {
  cat <<'EOF'
git gtr - Git worktree runner

PHILOSOPHY: Configuration over flags. Set defaults once, then use simple commands.

────────────────────────────────────────────────────────────────────────────────

QUICK START:
  cd ~/your-repo                                   # Navigate to git repo first
  git gtr config set gtr.editor.default cursor     # One-time setup
  git gtr config set gtr.ai.default claude         # One-time setup
  git gtr new my-feature                           # Creates worktree in folder "my-feature"
  git gtr editor my-feature                        # Opens in cursor
  git gtr ai my-feature                            # Starts claude
  git gtr rm my-feature                            # Remove when done

────────────────────────────────────────────────────────────────────────────────

KEY CONCEPTS:
  • Worktree folders are named after the branch name
  • Main repo is accessible via special ID '1' (e.g., git gtr go 1, git gtr editor 1)
  • Commands accept branch names to identify worktrees
    Example: git gtr editor my-feature, git gtr go feature/user-auth
  • Run 'git gtr help <command>' for detailed help on any command

────────────────────────────────────────────────────────────────────────────────

CORE COMMANDS (daily workflow):

  new <branch> [options]
         Create a new worktree (folder named after branch)
         --from <ref>: create from specific ref
         --from-current: create from current branch (for parallel variants)
         --remote <name>: remote used for default base refs
         --track <mode>: tracking mode (auto|remote|local|none)
         --no-copy: skip file copying
         --no-fetch: skip git fetch
         --no-hooks: skip post-create hooks
         --sparse, --no-sparse: inherit sparse checkout or create a full checkout
         --force: allow same branch in multiple worktrees (requires --name or --folder)
         --name <suffix>: custom folder name suffix (e.g., backend, frontend)
         --folder <name>: custom folder name (replaces default, useful for long branches)
         --yes: non-interactive mode
         --porcelain: machine-readable key<TAB>value output (implies --yes)
         -e, --editor: open in editor after creation
         -a, --ai: start AI tool after creation

  pr <number|url|branch> [options]
         Create a worktree from a GitHub pull request (requires gh)
         -b, --branch <name>: local branch name (default: PR head branch)
         -R, --repo <repo>: repository for gh pr view
         --remote <name>: override remote/repository used to fetch refs/pull/<number>/head
         --no-copy: skip file copying
         --no-hooks: skip post-create hooks
         --force: allow same branch in multiple worktrees (requires --name or --folder)
         --name <suffix>: custom folder name suffix
         --folder <name>: custom folder name
         --yes: non-interactive mode
         -e, --editor: open in editor after creation
         -a, --ai: start AI tool after creation

  editor <branch> [--editor <name>]
         Open worktree in editor (uses gtr.editor.default or --editor)
         Special: use '1' to open repo root

  ai <branch> [--ai <name>] [-- args...]
         Start AI coding tool in worktree (uses gtr.ai.default or --ai)
         Special: use '1' to open repo root

  go <branch>
         Print worktree path (tip: use 'gtr cd <branch>' with shell integration)
         Special: use '1' for repo root

  run <branch> <command...>
         Execute command in worktree directory
         Special: use '1' to run in repo root

         Examples:
           git gtr run feature npm test
           git gtr run feature-auth git status
           git gtr run 1 npm run build

  list [--porcelain | --ids]
         List all worktrees
         Aliases: ls

  rm <branch> [<branch>...] [options]
         Remove worktree(s) by branch name
         --dry-run, -n: preview without removal or hooks
         --delete-branch: also delete the branch
         --force: force removal (dirty worktree)
         --yes: skip confirmation

  mv <old> <new> [--force] [--yes]
         Rename worktree and its branch
         Aliases: rename
         --force: pass --force once to git worktree move (unlock first)
         --yes: skip confirmation
         Note: Only renames local branch. Remote branch unchanged.

         Examples:
           git gtr mv feature-wip feature-auth
           git gtr rename old-name new-name

  copy <target>... [options] [-- <pattern>...]
         Copy files from main repo to worktree(s)
         -n, --dry-run: preview without copying
         -a, --all: copy to all worktrees
         --from <source>: copy from different worktree (default: main repo)
         Patterns after -- override gtr.copy.include config

         Examples:
           git gtr copy my-feature                       # Uses configured patterns
           git gtr copy my-feature -- ".env*"            # Explicit pattern
           git gtr copy my-feature -- ".env*" "*.json"   # Multiple patterns
           git gtr copy -a -- ".env*"                    # Update all worktrees
           git gtr copy my-feature -n -- "**/.env*"      # Dry-run preview

────────────────────────────────────────────────────────────────────────────────

SETUP & MAINTENANCE:

  config [list] [--local|--global|--system]
  config get <key> [--local|--global|--system]
  config {set|add|unset} <key> [value] [--local|--global]
         Manage configuration
         - list: show all gtr.* config values (default when no args)
         - get: read a config value (merged from all sources by default)
         - set: set a single value (replaces existing)
         - add: add a value (for multi-valued configs like hooks, copy patterns)
         - unset: remove a config value
         Without scope flag, list/get show merged config from all sources
         Use --local/--global to target a specific scope for write operations

  doctor
         Health check (verify git, editors, AI tools)

  adapter
         List available editor & AI tool adapters
         Note: Safe PATH commands can be used (e.g., code --wait, bunx @github/copilot@latest)

  clean [options]
         Remove stale/prunable worktrees and empty directories
         PR/MR cleanup retains branches and metadata, even with --force
         --merged: also remove worktrees with merged PRs/MRs
         --closed: also remove worktrees with closed PRs/MRs
         --to <ref>: limit PR cleanup to PRs/MRs targeting <ref>
                   Auto-detects GitHub (gh) or GitLab (glab) from remote URL
                   Override: git gtr config set gtr.provider gitlab
         --yes, -y: skip confirmation prompts
         --dry-run, -n: show what would be removed without removing
         --force, -f: force removal even if worktree has uncommitted changes or untracked files

  trust
         Review and approve .gtrconfig executable commands
         Hooks and editor/AI defaults from .gtrconfig are not used until trusted
         Trust is re-required when executable command entries change

  completion <shell>
         Generate shell completions (bash, zsh, fish)
         Usage: eval "$(git gtr completion zsh)"

  init <shell> [--as <name>]
         Generate shell integration for gtr cd, gtr new --cd, and gtr pr --cd (bash, zsh, fish)
         --as <name>: custom function name (default: gtr)
         Output is cached for fast startup (refreshes when 'git gtr init' runs)
         See git gtr help init for recommended setup
         With fzf: 'gtr cd' opens a command palette (preview, editor, AI, delete)

  version
         Show version

────────────────────────────────────────────────────────────────────────────────

WORKFLOW EXAMPLES:

  # One-time repo setup
  cd ~/GitHub/my-project
  git gtr config set gtr.editor.default cursor
  git gtr config set gtr.ai.default claude

  # Daily workflow
  git gtr new feature/user-auth               # Create worktree (folder: feature-user-auth)
  git gtr pr 123                              # Create worktree for pull request #123
  git gtr editor feature/user-auth            # Open in editor
  git gtr ai feature/user-auth                # Start AI tool

  # Run commands in worktree
  git gtr run feature/user-auth npm test      # Run tests
  git gtr run feature/user-auth npm run dev   # Start dev server

  # Navigate to worktree directory
  gtr new hotfix --cd                          # Create and cd into worktree (with shell integration)
  gtr pr 123 --cd                              # Create PR worktree and cd
  gtr cd                                    # Interactive picker (requires fzf)
  gtr cd feature/user-auth                  # With shell integration (git gtr init)
  cd "$(git gtr go feature/user-auth)"      # Without shell integration

  # Override defaults with flags
  git gtr editor feature/user-auth --editor vscode
  git gtr ai feature/user-auth --ai aider

  # Chain commands together
  git gtr new hotfix && git gtr editor hotfix && git gtr ai hotfix

  # Create variant worktrees from current branch (for parallel work)
  git checkout feature/user-auth
  git gtr new variant-1 --from-current        # Creates variant-1 from feature/user-auth
  git gtr new variant-2 --from-current        # Creates variant-2 from feature/user-auth

  # When finished
  git gtr rm feature/user-auth --delete-branch

  # Check setup and available tools
  git gtr doctor
  git gtr adapter

────────────────────────────────────────────────────────────────────────────────

CONFIGURATION OPTIONS:

  gtr.worktrees.dir        Base directory ({repo} expands to the main repository name)
  gtr.worktrees.prefix     Folder name prefix, no / or \ (default: "")
  gtr.defaultBranch        Default branch (default: auto)
  gtr.defaultRemote        Default remote (default: origin)
  gtr.editor.default       Default editor
                           Options: antigravity, cursor, emacs, idea, nano,
                           nvim, pycharm, sublime, vim, vscode, webstorm,
                           zed, none (legacy: atom)
  gtr.editor.workspace     Workspace file for VS Code/Cursor/Antigravity
                           (path inside worktree, auto-detects, or "none")
  gtr.ai.default           Default AI tool
                           Options: antigravity, aider, auggie, claude,
                           codex, copilot, cursor, gemini, opencode, none
                           (legacy: continue)
  gtr.copy.include         Files to copy (multi-valued)
  gtr.copy.exclude         Files to exclude (multi-valued)
  gtr.copy.includeDirs     Directories to copy (multi-valued)
                           Example: node_modules, .venv, vendor
                           Supports repo-relative globs; ** matches recursively
                           WARNING: May include sensitive files!
                           Use gtr.copy.excludeDirs to exclude them.
  gtr.copy.excludeDirs     Directories to exclude (multi-valued)
                           Supports glob patterns (e.g., "node_modules/.cache", "*/.npm")
  gtr.hook.postCreate      Post-create hooks (multi-valued)
  gtr.hook.preRemove       Pre-remove hooks (multi-valued, abort on failure)
  gtr.hook.postRemove      Post-remove hooks (multi-valued)
  gtr.hook.postCd          Post-cd hooks (multi-valued, gtr cd / gtr new --cd / gtr pr --cd only)
  gtr.ui.color             Color output mode (auto, always, never; default: auto)

────────────────────────────────────────────────────────────────────────────────

MORE INFO: https://github.com/coderabbitai/git-worktree-runner
EOF
}
