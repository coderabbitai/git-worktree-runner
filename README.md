# gtr - Git Worktree Runner

[![Latest release](https://img.shields.io/github/v/release/coderabbitai/git-worktree-runner)](https://github.com/coderabbitai/git-worktree-runner/releases/latest)
[![License](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](LICENSE.txt)
[![Bash](https://img.shields.io/badge/Bash-3.2%2B-green.svg)](https://www.gnu.org/software/bash/)
[![Git](https://img.shields.io/badge/Git-2.17%2B-orange.svg)](https://git-scm.com/)
[![Platform](https://img.shields.io/badge/Platform-macOS%20%7C%20Linux%20%7C%20Windows-lightgrey.svg)](#platform-support)

**Give every branch its own workspace.** Review PRs, run tests, or launch coding agents in parallel.

[Installation](#quick-start) · [Commands](#commands) · [Integrations](#integrations) · [Configuration](#configuration) · [Troubleshooting](docs/troubleshooting.md)

![In a local shop repository, git gtr new auth adds a worktree beside main. The user selects auth with gtr cd and confirms the branch with git status -sb.](docs/assets/worktree-demo.gif)

The demo creates `auth` from `main`, then switches to it. The optional `gtr cd`
picker uses [shell integration](#git-gtr-go-branch) and [fzf](https://github.com/junegunn/fzf).
[Watch at full size](docs/assets/worktree-demo.gif?raw=true)

## Quick Start

**Homebrew on macOS**

```bash
brew tap coderabbitai/tap
brew install git-gtr
```

**From source on macOS, Linux, or Windows Git Bash**

```bash
git clone https://github.com/coderabbitai/git-worktree-runner.git
cd git-worktree-runner
./install.sh
```

<details>
<summary>Windows setup and manual installation options</summary>

On Windows Git Bash, the installer prints a command to add the checkout's `bin`
directory to `PATH`. Add it to `~/.bashrc` or `~/.bash_profile`, reload that file,
and verify with `git gtr version`. Keep the full checkout at the same location.
Copying only `bin/git-gtr` omits the libraries it needs to start.

Run either symlink example from the cloned git-worktree-runner directory.

**macOS (Intel) or Linux**

```bash
sudo mkdir -p /usr/local/bin
sudo ln -s "$(pwd)/bin/git-gtr" /usr/local/bin/git-gtr
```

**User-local install without sudo**

```bash
mkdir -p ~/.local/bin
ln -s "$(pwd)/bin/git-gtr" ~/.local/bin/git-gtr
# Add to ~/.zshrc or ~/.bashrc if ~/.local/bin is not in PATH:
# export PATH="$HOME/.local/bin:$PATH"
```

</details>

### Create your first worktree

In a project with at least one commit, create an `auth` worktree and
check its status without leaving your current directory.

```bash
git gtr new auth
git gtr list
git gtr run auth git status -sb
```

For a project named `shop`, the new folder defaults to `../shop-worktrees/auth`.
The `*` in `git gtr list` marks your current worktree.

In a clone, new branches start from the default remote branch. Since v3.3.0,
GTR starts at `HEAD` in local repositories with no remotes or configured defaults.
To work offline on any version, use `git gtr new auth --from HEAD --no-fetch` instead.

### Switch worktrees

In Bash or Zsh, `cd "$(git gtr go auth)"` works without setup.
With [shell integration](#git-gtr-go-branch), use `gtr cd auth` directly.
To use the picker shown above, install fzf, run `gtr cd`, select `auth`,
and press Enter.

Keep `auth` for the [parallel agent example](#parallel-ai-development).
When you're finished, preview removal with `git gtr rm auth --dry-run` from
the main checkout. Check for local changes and ignored files you want to keep
before running [`git gtr rm auth`](docs/commands.md#rm). This keeps the branch.

### What are git worktrees?

Each worktree gives you a separate folder and index for a branch. Worktrees
share Git history, so you can review a PR without stashing changes in your
current checkout.

### Requirements

- **Git** 2.17+ (for `git worktree move/remove` support)
- **Bash** 3.2+

## Parallel AI Development

Run each agent on its own branch so it can edit and commit independently.
The pane titles show the commands for Claude Code, Codex CLI, OpenCode,
and GitHub Copilot CLI.

![Four tmux panes showing Claude Code in auth, Codex CLI in api, OpenCode in tests, and GitHub Copilot CLI in ui, each with a task typed at the prompt](docs/assets/demo-parallel.png)

[View the full-resolution screenshot](docs/assets/demo-parallel.png?raw=true)

In one terminal, start Claude Code in the `auth` worktree from Quick Start.

```bash
git gtr ai auth --ai claude
```

In a second terminal, create an `api` worktree and start Codex CLI.

```bash
git gtr new api --from HEAD --no-fetch
git gtr ai api --ai codex
```

You can use the same tool in both terminals. The [four-terminal example](docs/advanced-usage.md#parallel-ai-development)
includes the OpenCode and GitHub Copilot CLI commands.

## Integrations

Run `git gtr adapter` to see which tools are available on your `PATH`.

| Tool                                | Launch in the `auth` worktree      |
| ----------------------------------- | ---------------------------------- |
| Claude Code                         | `git gtr ai auth --ai claude`      |
| Codex CLI                           | `git gtr ai auth --ai codex`       |
| OpenCode                            | `git gtr ai auth --ai opencode`    |
| GitHub Copilot CLI                  | `git gtr ai auth --ai copilot`     |
| Antigravity CLI                     | `git gtr ai auth --ai antigravity` |
| Cursor CLI (existing installations) | `git gtr ai auth --ai cursor`      |

To open an editor, use `git gtr editor auth --editor cursor` or choose
VS Code (`vscode`), Zed (`zed`), Antigravity IDE (`antigravity`), or another
[editor](docs/configuration.md#editor-settings). See the [AI tool reference](docs/configuration.md#ai-tool-settings)
for Aider, Auggie CLI, Gemini CLI, legacy adapters, and other commands on `PATH`
such as Grok Build CLI (`--ai grok`).

Set your preferred agent once with `git gtr config set gtr.ai.default codex`.
Then `git gtr new checkout --ai` creates the worktree and starts Codex there.

### AI Agent Usage

Agents with shell access can use `git gtr` directly. In a script, use
`git gtr new <branch> --porcelain` to create a worktree and capture its path,
then run the agent inside that directory.

See [docs/agent-usage.md](docs/agent-usage.md) for a copy-paste `AGENTS.md`
policy, output contract, and safe lifecycle examples.

## Commands

Use the branch name to select a worktree or `1` for the main checkout.
See the [command reference](docs/commands.md) for all options and examples,
or run `git gtr help <command>` for examples. Use `git gtr help --all` for the full reference.

### Why gtr?

| Task                                                | Command                                                         |
| --------------------------------------------------- | --------------------------------------------------------------- |
| Create a worktree and launch your editor and agent  | [`git gtr new checkout -e -a`](docs/commands.md#new)            |
| Review a GitHub pull request in a separate folder   | [`git gtr pr 123`](docs/commands.md#pr)                         |
| Find worktree paths                                 | [`git gtr list`](docs/commands.md#list)                         |
| Run tests without switching directories             | [`git gtr run auth npm test`](docs/commands.md#run)             |
| Preview copying a file into a worktree              | [`git gtr copy auth -n -- .env.example`](docs/commands.md#copy) |
| Rename a worktree and its local branch              | [`git gtr mv auth sign-in`](docs/commands.md#mv)                |
| Preview removal of one worktree                     | [`git gtr rm auth --dry-run`](docs/commands.md#rm)              |
| Preview cleanup of worktrees with merged PRs or MRs | [`git gtr clean --merged --dry-run`](docs/commands.md#clean)    |
| Check your installation                             | [`git gtr doctor`](docs/commands.md#doctor)                     |

### `git gtr go <branch>`

Print the worktree path with `git gtr go auth`. To enable `gtr cd` and the
interactive picker shown in the demo, add the matching line to your shell
configuration and restart your shell.

```bash
# Bash (add to ~/.bashrc)
eval "$(git gtr init bash)"

# Zsh (add to ~/.zshrc)
eval "$(git gtr init zsh)"

# Fish (add to ~/.config/fish/config.fish)
git gtr init fish | source

```

Run `gtr cd auth` to switch to the worktree and `gtr cd 1` to return.
Keep the `git gtr init` invocation in your shell configuration so upgrades
refresh the helpers automatically. See [shell integration](docs/commands.md#init)
for picker shortcuts, custom names, and cache settings.

## Configuration

### Quick Setup

Use [`git gtr config`](docs/commands.md#config) for personal settings.
Changes apply to the current repository by default. Add `--global` to
set a default across repositories.

```bash
git gtr config set gtr.editor.default cursor
git gtr config set gtr.ai.default claude
git gtr config add gtr.copy.include "**/.env.example"
git gtr config add gtr.hook.postCreate "npm install"
```

### Team Configuration (.gtrconfig)

Share defaults by committing a `.gtrconfig` file at the repository root.

```gitconfig
[copy]
    include = **/.env.example

[hooks]
    postCreate = npm install

[defaults]
    editor = cursor
    ai = claude
```

Review shared hooks and tool defaults with [`git gtr trust`](docs/commands.md#trust)
before enabling them. Check the scripts they call too. Those scripts can
change without triggering a new approval prompt.

Local Git settings usually take precedence over team defaults. Copy patterns
and hooks combine values across sources and skip duplicates. See the
[configuration guide](docs/configuration.md) for [precedence](docs/configuration.md#configuration-sources),
[worktree naming](docs/configuration.md#worktree-settings), [workspace files](docs/configuration.md#editor-settings),
and [hook behavior](docs/configuration.md#hooks).

## Shell Completions (Optional)

Homebrew installs Bash, Zsh, and Fish completions automatically.
For source installs, follow the [shell completion instructions](docs/configuration.md#shell-completions).

## Platform Support

| Platform    | Status          | Notes                           |
| ----------- | --------------- | ------------------------------- |
| **macOS**   | Full support    | Ventura+ recommended            |
| **Linux**   | Full support    | Ubuntu, Fedora, Arch, etc.      |
| **Windows** | Git Bash or WSL | Native PowerShell not supported |

Requires Git 2.17+ and Bash 3.2+.

> For troubleshooting, platform-specific notes, and architecture details, see [docs/troubleshooting.md](docs/troubleshooting.md)

## Advanced Usage

- [Run coding agents on separate branches](docs/advanced-usage.md#parallel-ai-development)
- [Check out one branch in multiple folders](docs/advanced-usage.md#multiple-worktrees-same-branch)
- [Set up custom workflows](docs/advanced-usage.md#custom-workflow-scripts)
- [Automate worktrees in CI](docs/advanced-usage.md#cicd-integration)
- [Work across repositories](docs/advanced-usage.md#working-with-multiple-repositories)

## Contributing

Contributions welcome! Areas where help is appreciated:

- **New editor adapters** - Editors that need behavior beyond the safe `PATH` fallback
- **New AI tool adapters** - Agent CLIs that need custom launch or discovery logic
- **Bug reports** - Platform-specific issues
- **Documentation** - Tutorials, examples, use cases

See [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines and [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md) for community standards.

## Maintainers

gtr was created and is maintained by [@helizaga](https://github.com/helizaga).

Much of what gtr supports today came from outside contributors - editor and AI tool adapters, platform
fixes, shell integrations, and documentation. See the
[contributor list](https://github.com/coderabbitai/git-worktree-runner/graphs/contributors) for everyone
who has shipped something here.

## License

This project is licensed under the [Apache License 2.0](LICENSE.txt).

For questions or issues, [open an issue](https://github.com/coderabbitai/git-worktree-runner/issues).
