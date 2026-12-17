# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com), and this project adheres to [Semantic Versioning](https://semver.org).

## [Unreleased]

## [3.3.2] - 2026-12-17

### Fixed

- `git gtr new` and the PR checkout fallback now require a named Git remote when fetching from a shared default. Use `git remote add` to configure the remote first.
- For existing branches with names starting with a dash, `new --from-current` uses the local tip, `rm --delete-branch` targets the selected branch, and `mv` refuses the rename before changing either checkout.
- `rm --delete-branch` stops if a pre-remove hook switches branches and keeps the branch if its tip changes before deletion.

## [3.3.1] - 2026-12-17

### Changed

- Bash, Zsh, and Fish start faster with `git gtr init`. GTR skips loading repository settings during shell startup and checks cache permissions in one batch for ordinary paths on Linux and macOS.

## [3.3.0] - 2026-12-17

### Changed

- `git gtr new` skips fetching in repositories without remotes and starts new branches at the current commit unless a different base or remote is selected.
- `git gtr list` marks the current worktree with `*`. Creation now reports success once and suggests a navigation command for your shell setup.
- `git gtr` shows a quick start. Use `git gtr help --all` for the expanded reference. The `gtr cd` picker moves the preview below the list on narrower terminals.

### Fixed

- After `git gtr new` or `git gtr pr`, navigation, editor, and agent suggestions target the checkout just created, including when multiple worktrees share a branch.
- Duplicate-worktree errors now suggest how to open the matching checkout. If setup fails after Git adds a worktree, GTR reports its path before you retry.

## [3.2.2] - 2026-12-17

### Fixed

- On macOS, GTR now accepts Homebrew Git's group-writable configuration path when the Mac uses only the local directory and GTR can verify that every member of the `admin` group is the current user or root ([#272](https://github.com/coderabbitai/git-worktree-runner/pull/272)).

## [3.2.1] - 2026-12-16

### Fixed

- On Bash 3.2, file copying now detects recursive `**` patterns with a built-in string match, avoiding a race that could cause missed matches when `pipefail` is enabled ([`8c1f65d`](https://github.com/coderabbitai/git-worktree-runner/commit/8c1f65d012e743a91fa7d4ad775f71b979fe55a3)).

## [3.2.0] - 2026-12-15

### Added

- `gtr.worktrees.dir` accepts `{repo}` for the main repository directory name. For example, `../{repo}-workspace` gives each repository a sibling workspace ([#271](https://github.com/coderabbitai/git-worktree-runner/pull/271)).
- `git gtr rm --dry-run` (`-n`) previews selected worktrees, local changes, locks, and optional branch deletion without running removal hooks ([#237](https://github.com/coderabbitai/git-worktree-runner/pull/237)).

### Changed

- Bash, Zsh, and Fish complete `gtr cd` branches directly from Git on versions supporting NUL-delimited worktree listings ([#201](https://github.com/coderabbitai/git-worktree-runner/pull/201)).

### Fixed

- `git gtr clean --dry-run` leaves empty directories and registry entries intact and skips fetching. Cleanup preserves newlines in paths, resolves shorthand `--to` filters before fetching, and rechecks checkout identity around removal hooks ([#271](https://github.com/coderabbitai/git-worktree-runner/pull/271)).
- Worktree creation rejects branch names starting with a dash, including names supplied interactively or by a PR provider ([#269](https://github.com/coderabbitai/git-worktree-runner/pull/269)).
- Warnings for worktrees inside a repository use Git’s ignore rules, including for directory names containing dots, plus signs, or brackets ([#270](https://github.com/coderabbitai/git-worktree-runner/pull/270)).
- `git gtr trust` and the Bash, Zsh, and Fish helpers use system directories for hashing and fall back to `sha256sum` when `shasum` is missing or fails. Existing approvals remain valid with either tool ([#204](https://github.com/coderabbitai/git-worktree-runner/pull/204)).
- `git gtr new --porcelain` reports which hooks ran or were skipped at dispatch, even if the configuration changed during creation.
- `git gtr init` reads the cache stamp and shell helper together so concurrent upgrades cannot mix versions.

### Upgrading

- If your configured directory already contains the literal text `{repo}`, use `{{repo}}` to preserve it. Upgrade all clients and automation sharing a checkout before enabling templates. Existing worktrees stay in place.
- Restart your shell to load the updated `gtr cd` completions.

## [3.1.0] - 2026-11-17

### Security

- Command approval now binds to the common Git directory, object database directory, and shared commit history. Replacing the object database or switching to unrelated history requires new approval; replace refs, grafts, and commit-graph caches cannot establish trusted history ([#266](https://github.com/coderabbitai/git-worktree-runner/pull/266)).
- Git configuration, hook trust storage, and executable shell integration caches are checked for unsafe ownership, permissions, symlinks, and macOS ACLs before use. Unsafe configuration stops execution; unsafe caches are bypassed in favor of freshly generated integration.
- File and directory copying enforces worktree boundaries, checks for replaced symlink destinations, applies file exclusions inside included directories, and preserves directory permissions. Copy discovery or publication failures stop post-create hooks and automatic tool launches.
- Worktree targets resolve through Git's registry rather than sanitized directory names. Unregistered directories and `.`/`..` targets are rejected; configured worktree prefixes cannot contain path separators.
- Editor workspace files must resolve inside the selected worktree. Invalid or outside-worktree paths open the worktree folder instead.
- Shell completion treats branch names literally, and suggested creation and rename commands quote shell arguments.

### Added

- `git gtr list --ids` exposes escaped `path:` identities for selecting exact registered worktrees, including duplicate branches and detached checkouts. Interactive picker actions use these identities ([#244](https://github.com/coderabbitai/git-worktree-runner/pull/244)).

### Changed

- **Upgrade:** The v4 trust format invalidates older command approvals. Review commands again with `git gtr trust`; both Git directories must expose known filesystem birth times, and the repository must have an initial commit.
- **Shell setup:** Replace direct-cache or hard-coded `init=` startup snippets with the current [shell integration setup](README.md#git-gtr-go-branch), then restart or reload your shell. Use `eval "$(git gtr init bash)"` for Bash, `eval "$(git gtr init zsh)"` for Zsh, or `git gtr init fish | source` for Fish. Already-loaded functions require reloading.
- `git gtr clean --merged` and `--closed` retain local branches, reflogs, and branch configuration, including with `--force`, to avoid deleting a branch concurrently checked out by another Git process ([#261](https://github.com/coderabbitai/git-worktree-runner/pull/261)).
- `git gtr new --track remote` requires an existing local branch to match the selected remote tip and sets that remote as its upstream. Ahead, behind, or diverged local branches are rejected without moving them; use `--track local` to keep the local tip.

### Fixed

- PR checkout validates existing branches and fetched PR identity, including concurrent fetches, and handles native `gh pr checkout --worktree` failures without silently continuing.
- PR/MR cleanup validates commit tips and GitLab MR state and parses GitLab SHAs structurally even when `jq` is unavailable.
- Multiline hooks preserve record boundaries in CLI and Bash/Zsh/Fish integration; failed hook dispatch stops automatic AI launch.
- Registered worktree paths preserve trailing newlines, detached HEAD is kept separate from branch identity, and `git gtr copy --all` visits every registered destination.
- Bare repositories use their own Git directory for configuration and copy sources. Separate-Git-directory checkouts resolve the main checkout using `core.worktree` where needed.
- Input prompts and their colors stay on stderr instead of becoming part of captured answers. Bash 3.2 quoting and debug traps work with the macOS system shell.
- Windows Git Bash installation instructions retain the full checkout on `PATH` rather than copying an entrypoint without its libraries.
- Homebrew formula updates repair an incorrect checksum even when the release URL already matches.
- The CLI reports `3.1.0`, correcting the stale `2.11.1` version string carried by the `v3.0.0` release.

## [3.0.0] - 2026-10-28

### Security

- Configured remotes cannot inject fetch options, directory exclusions do not traverse symlink targets, and configured copies stay within worktree paths.
- Command approval is bound to repository identity and unambiguous command snapshots; macOS terminal directory commands quote their paths.

### Fixed

- Restored startup compatibility with macOS Bash 3.2.
- The integration test helper now canonicalizes its temporary repository path. On macOS `mktemp -d` returns a `/var` path while git records the resolved `/private/var` one, so `cmd_clean --merged uses nested registered worktree path` compared two spellings of the same directory and failed locally while passing in CI.

## [2.11.1] - 2026-09-14

### Changed

- The README documents `--sparse`/`--no-sparse` under `git gtr new` and lists the Maintainers section in its table of contents.
- `docs/agent-usage.md` explains how to suppress hooks, file copying, and fetching for bare automation worktrees.
- `docs/configuration.md` lists the remaining `GTR_*` fallback variables and now separates them from the variables read directly (`GTR_DIR`, `GTR_EDITOR_CMD`, `GTR_AI_CMD`, `GTR_COLOR`, `NO_COLOR`), which do not follow the configuration precedence order.
- `docs/troubleshooting.md` replaces a `bash -x git gtr` instruction that cannot work with a trace of the real script, and documents `GTR_DEBUG`.
- `AGENTS.md` and `CLAUDE.md` now cover the `pr` and `trust` commands, `clean --closed`, sparse-checkout inheritance, `postCd` hooks, and the current test suite layout, and describe the completion files as generated by `scripts/generate-completions.sh`.
- `.github/copilot-instructions.md` rewritten for the current `bin/git-gtr` and `lib/` layout; it had described a single-file `bin/gtr` with an `open` command since before the modularization.
- `.github/instructions/*.instructions.md` and `CONTRIBUTING.md` now state that `completions/*` are generated by `scripts/generate-completions.sh` rather than hand-edited, name `editor` instead of the removed `open` command, list the BATS, ShellCheck, and completions CI gates, include `.gtrconfig` in the config precedence, and point at `bin/git-gtr` for `set -e`.
- The same guidance now describes the `lib/hooks.sh` dispatchers accurately, distinguishes the `postCd` paths (the AI launch path runs them when the tool starts, while the shell functions generated by `init` run them for `gtr cd` and the `--cd` flows), and records that `git gtr completion zsh` emits an fpath snippet rather than the generated file.

### Fixed

- `GTR_DEBUG=1` now reports the file, line and function of an unexpected failure. `bin/git-gtr` installed an `ERR` trap but ran under `set -e` alone, so the trap was never inherited by functions; since every command runs inside `main()` and a `cmd_*` handler, the variable had no observable effect. The script now uses `set -eE`, which changes nothing when the trap is not installed.
- `AGENTS.md` referenced a nonexistent `adapters/ai/Codex.sh`; it now points at `adapters/ai/claude.sh`.
- The architecture diagram in `docs/troubleshooting.md` described `bin/git-gtr` as a wrapper around `bin/gtr`; the roles are reversed and the remaining `lib/` modules are listed.
- `AGENTS.md` and `CLAUDE.md` attributed `postCd` hooks to `run_hooks_in`; they now describe `run_hooks_export` and the `init`-generated shell functions, and distinguish the paths: the AI launch path runs them when the tool starts, while the shell functions generated by `init` run them for `gtr cd` and the `--cd` flows.

## [2.11.0] - 2026-08-19

### Added

- Antigravity's terminal agent is available as the `antigravity` AI adapter, while other safe agent commands continue to work through the generic `PATH` fallback.

### Changed

- Antigravity editor launches now use the current `agy-ide` command, and the Cursor AI adapter prefers the current `agent` command while retaining legacy fallbacks.
- Editor and AI documentation now uses current installation commands and labels retired or unmaintained integrations as legacy compatibility.
- The README now leads with PR review and coding-agent workflows, surfaces agent automation earlier, and documents the complete configuration precedence.

## [2.10.0] - 2026-08-12

### Added

- `git gtr new --porcelain` emits stable worktree path, branch, and hook-status records for shell automation and coding agents, with incidental output isolated on stderr.
- Agent integration guidance documents the machine-readable contract and recommended trust and cleanup boundaries.

## [2.9.0] - 2026-08-12

### Added

- `git gtr pr <number|url|branch>` creates GitHub pull request worktrees with GTR-managed paths, copy and hook automation, editor/AI launch options, and shell `--cd` integration; newer GitHub CLI versions use native worktree checkout while older versions retain a compatible fallback ([#187](https://github.com/coderabbitai/git-worktree-runner/pull/187))
- `git gtr new` now inherits sparse-checkout configuration from the selected base worktree on Git 2.36+, with `--sparse`, `--no-sparse`, and `gtr.sparse.inherit` controls ([#186](https://github.com/coderabbitai/git-worktree-runner/pull/186))

### Changed

- Fork pull requests now run ShellCheck, completion verification, and BATS with a least-privilege, non-persisted workflow token after maintainer approval ([#185](https://github.com/coderabbitai/git-worktree-runner/pull/185))

## [2.8.2] - 2026-08-12

### Fixed

- `gtr.copy.includeDirs` now resolves literal paths without full-repository scans, batches unavoidable recursive discovery, and reuses results across `git gtr copy --all` targets while preserving nested basename matching ([#191](https://github.com/coderabbitai/git-worktree-runner/pull/191))

## [2.8.1] - 2026-08-12

### Fixed

- `git gtr rm` now returns a non-zero exit status when any requested worktree cannot be resolved or removed, or when a pre-remove hook blocks removal, while still processing later targets ([#190](https://github.com/coderabbitai/git-worktree-runner/pull/190))

## [2.8.0] - 2026-06-12

### Added

- `git gtr clean --closed` to remove worktrees whose PRs/MRs were closed without merging; combine with `--merged` to match either state, and `--to <ref>` now filters both modes by target base ref ([#183](https://github.com/coderabbitai/git-worktree-runner/pull/183))

### Fixed

- `git gtr clean` now detects registry entries that are locked but whose directories no longer exist and offers to unlock and prune them ([#182](https://github.com/coderabbitai/git-worktree-runner/pull/182))
- GitLab MR branch-tip matching now validates head SHAs structurally instead of substring matching, preventing false matches on unrelated JSON fields ([#183](https://github.com/coderabbitai/git-worktree-runner/pull/183))

## [2.7.3] - 2026-05-05

### Fixed

- Worktree inventory now uses Git's registered worktree list so nested registered worktrees are listed, resolved, copied, and cleaned correctly without bogus parent-directory entries ([#178](https://github.com/coderabbitai/git-worktree-runner/pull/178)).

## [2.7.2] - 2026-04-28

### Fixed

- Directory copying now skips excluded child subtrees during copy instead of cloning them and deleting them afterward ([#176](https://github.com/coderabbitai/git-worktree-runner/pull/176)).

## [2.7.1] - 2026-04-28

### Added

- `git gtr trust` now covers `.gtrconfig` hooks, `defaults.editor`, and `defaults.ai` entries as executable commands, preventing shared config from running hooks or selecting editor/AI commands until reviewed.

### Fixed

- Fish shell integration now resolves linked-worktree `.gtrconfig` files correctly and preserves the target worktree directory while checking trust.
- Fish shell integration now computes trust hashes consistently with `git gtr trust` for multi-entry `.gtrconfig` files.

## [2.7.0] - 2026-04-27

### Added

- `git gtr new --remote` and `gtr.defaultRemote` / `GTR_DEFAULT_REMOTE` to choose the remote used for default branch detection, fetches, and tracked branch creation ([#171](https://github.com/coderabbitai/git-worktree-runner/pull/171))
- `--to <ref>` for `git gtr clean --merged` to limit cleanup to PRs/MRs merged into a specific target ref, with branch-tip matching for reused branch names ([#167](https://github.com/coderabbitai/git-worktree-runner/pull/167))

### Fixed

- Repo root resolution now works correctly from subdirectories ([#166](https://github.com/coderabbitai/git-worktree-runner/pull/166))
- Hooks that read stdin no longer drain input and skip later hooks ([#165](https://github.com/coderabbitai/git-worktree-runner/pull/165))
- Fish `git gtr cd` fzf picker now changes directory when pressing Enter ([#172](https://github.com/coderabbitai/git-worktree-runner/pull/172))
- `git gtr copy` now honors configured `gtr.copy.includeDirs` and `gtr.copy.excludeDirs`, including dry-run, `--all`, and `--from` flows ([#173](https://github.com/coderabbitai/git-worktree-runner/pull/173))

## [2.6.0] - 2026-03-19

### Added

- `--force` for `git gtr clean --merged` to remove dirty merged worktrees, including ones with untracked files ([#158](https://github.com/coderabbitai/git-worktree-runner/pull/158))

### Fixed

- Bash wrapper completions now preserve delegated completion context correctly ([#159](https://github.com/coderabbitai/git-worktree-runner/pull/159))

## [2.5.0] - 2026-03-11

### Added

- `git gtr new --cd` shell integration so newly created worktrees can open in the current shell ([#151](https://github.com/coderabbitai/git-worktree-runner/pull/151))
- Cached `git gtr init` output for faster shell startup ([#142](https://github.com/coderabbitai/git-worktree-runner/pull/142))
- `ctrl-n` keybinding in the interactive `git gtr cd` picker to create a new worktree inline ([#141](https://github.com/coderabbitai/git-worktree-runner/pull/141))

### Changed

- `git gtr ai` now runs `postCd` hooks before launching AI tools ([#145](https://github.com/coderabbitai/git-worktree-runner/pull/145))
- Improved interactive picker discoverability and empty-state guidance ([#139](https://github.com/coderabbitai/git-worktree-runner/pull/139))

### Fixed

- AI/editor launches from the fzf picker now run after fzf exits so terminal apps get a full terminal session ([#140](https://github.com/coderabbitai/git-worktree-runner/pull/140))
- `--from` refs now resolve to SHAs to prevent Git DWIM from choosing the wrong branch ([#147](https://github.com/coderabbitai/git-worktree-runner/pull/147))
- Default-branch tracking now uses `origin/<branch>` when branching from the remote default branch ([#149](https://github.com/coderabbitai/git-worktree-runner/pull/149))
- Homebrew-installed completion assets now work with `git gtr completion <shell>` ([#155](https://github.com/coderabbitai/git-worktree-runner/pull/155))

## [2.4.0] - 2026-02-24

### Added

- Interactive fzf worktree picker for `git gtr cd` with preview, keybindings, and multi-action support ([#136](https://github.com/coderabbitai/git-worktree-runner/pull/136))
- Helpful error message when running `git gtr cd` explaining shell integration requirement ([#137](https://github.com/coderabbitai/git-worktree-runner/pull/137))

### Changed

- Limit `find` depth for simple directory copy patterns for better performance ([#130](https://github.com/coderabbitai/git-worktree-runner/pull/130))

### Fixed

- Root-level files now matched correctly for `**` glob patterns on Bash 3.2 ([#133](https://github.com/coderabbitai/git-worktree-runner/pull/133))
- Antigravity adapter support ([#131](https://github.com/coderabbitai/git-worktree-runner/pull/131))

## [2.3.1] - 2026-02-17

### Added

- Google Antigravity adapter ([#121](https://github.com/coderabbitai/git-worktree-runner/pull/121))

### Changed

- Copy-on-write (CoW) cloning for directory copies on supported filesystems ([#122](https://github.com/coderabbitai/git-worktree-runner/pull/122))

### Fixed

- `gtr`/coreutils naming conflict resolved and `cd` completions added ([#125](https://github.com/coderabbitai/git-worktree-runner/pull/125))
- Main repo root resolved correctly from inside worktrees ([#126](https://github.com/coderabbitai/git-worktree-runner/pull/126))
- `resolve_target` fallback via `git worktree list` for external worktrees ([#128](https://github.com/coderabbitai/git-worktree-runner/pull/128))

## [2.3.0] - 2026-02-12

### Added

- Color output with `NO_COLOR`/`GTR_COLOR`/`gtr.ui.color` config support ([#120](https://github.com/coderabbitai/git-worktree-runner/pull/120))
- Per-command help system with `_help_<command>()` functions ([#120](https://github.com/coderabbitai/git-worktree-runner/pull/120))
- BATS test suite with 174 automated tests ([#119](https://github.com/coderabbitai/git-worktree-runner/pull/119))

### Changed

- Modularized monolithic `bin/gtr` into `lib/*.sh` libraries and `lib/commands/*.sh` ([#119](https://github.com/coderabbitai/git-worktree-runner/pull/119))
- Unified adapter loading for editors and AI tools ([#116](https://github.com/coderabbitai/git-worktree-runner/pull/116))
- Unified bidirectional config key mapping ([#115](https://github.com/coderabbitai/git-worktree-runner/pull/115))

### Fixed

- Removed ghost completion flag and added missing completions ([#111](https://github.com/coderabbitai/git-worktree-runner/pull/111))

## [2.2.0] - 2026-02-10

### Added

- `mv`/`rename` command for worktree renaming ([#95](https://github.com/coderabbitai/git-worktree-runner/pull/95))
- Shell integration via `git gtr init` with `git gtr cd` navigation ([#104](https://github.com/coderabbitai/git-worktree-runner/pull/104))
- `postCd` hook for shell integration ([#109](https://github.com/coderabbitai/git-worktree-runner/pull/109))
- GitLab support for `clean --merged` ([#105](https://github.com/coderabbitai/git-worktree-runner/pull/105))
- `--folder` flag for custom worktree folder names ([#82](https://github.com/coderabbitai/git-worktree-runner/pull/82))
- `--no-hooks` flag to skip post-create hooks ([#91](https://github.com/coderabbitai/git-worktree-runner/pull/91))
- Auggie CLI adapter ([#84](https://github.com/coderabbitai/git-worktree-runner/pull/84))
- `$HOME/.local/bin` as install path option ([#100](https://github.com/coderabbitai/git-worktree-runner/pull/100))

### Fixed

- Base directory excluded from worktree list output ([#86](https://github.com/coderabbitai/git-worktree-runner/pull/86))
- Zsh completion timing issue resolved with `git gtr completion` command ([#87](https://github.com/coderabbitai/git-worktree-runner/pull/87))
- `.gtrconfig` file key auto-mapping in `cfg_default` ([#88](https://github.com/coderabbitai/git-worktree-runner/pull/88))
- Paths with slashes in `includeDirs` now handled correctly ([#103](https://github.com/coderabbitai/git-worktree-runner/pull/103))

## [2.1.0] - 2026-01-14

### Added

- `.code-workspace` file support for VS Code/Cursor editors ([#78](https://github.com/coderabbitai/git-worktree-runner/pull/78))
- `--editor` and `--ai` flags to `new` command for immediate editor/AI tool launch ([#72](https://github.com/coderabbitai/git-worktree-runner/pull/72))
- `config list` action with improved scope handling ([#68](https://github.com/coderabbitai/git-worktree-runner/pull/68))
- `--merged` flag to `clean` command for squash-merged PR detection ([#64](https://github.com/coderabbitai/git-worktree-runner/pull/64))
- GitHub Copilot CLI adapter ([#56](https://github.com/coderabbitai/git-worktree-runner/pull/56))
- `preRemove` hooks to run commands before worktree removal, with abort on failure unless `--force` ([#48](https://github.com/coderabbitai/git-worktree-runner/pull/48))
- `copy` command for syncing files to existing worktrees with `--all` and `--dry-run` options ([#39](https://github.com/coderabbitai/git-worktree-runner/pull/39))
- `.gtrconfig` file support for declarative team configuration using gitconfig syntax ([#38](https://github.com/coderabbitai/git-worktree-runner/pull/38))
- `.worktreeinclude` file support for pattern-based file copying ([#28](https://github.com/coderabbitai/git-worktree-runner/pull/28))
- Install script with platform detection ([#63](https://github.com/coderabbitai/git-worktree-runner/pull/63))

### Fixed

- Fish completion renamed to `git-gtr.fish` for proper git subcommand detection ([#71](https://github.com/coderabbitai/git-worktree-runner/pull/71))
- Git error messages now surfaced on worktree removal failure ([#55](https://github.com/coderabbitai/git-worktree-runner/pull/55))
- `rm` command now displays folder name instead of branch name for clarity ([#53](https://github.com/coderabbitai/git-worktree-runner/pull/53))
- Branch names with `#` now sanitized to prevent shebang issues in folder names ([#44](https://github.com/coderabbitai/git-worktree-runner/pull/44))
- Symlinks preserved when copying directories ([#46](https://github.com/coderabbitai/git-worktree-runner/pull/46))
- `config get/unset` now handle multi-value keys correctly ([#37](https://github.com/coderabbitai/git-worktree-runner/pull/37))
- Branch track output silenced in auto mode ([#33](https://github.com/coderabbitai/git-worktree-runner/pull/33))

## [2.0.0] - 2025-11-24

### Added

- `run` command to execute commands in worktrees without navigation (e.g., `git gtr run <branch> npm test`)
- `--from-current` flag for `git gtr new` command to create worktrees from the current branch instead of the default branch (useful for creating parallel variant worktrees)
- Directory copying support via `gtr.copy.includeDirs` and `gtr.copy.excludeDirs` to copy entire directories (e.g., `node_modules`, `.venv`, `vendor`) when creating worktrees, avoiding dependency reinstallation
- OpenCode AI adapter
- Pull request template (`.github/PULL_REQUEST_TEMPLATE.md`)
- Path canonicalization to properly resolve symlinks and compare paths

### Changed

- **BREAKING:** Migrated primary command from `gtr` to `git gtr` subcommand to resolve coreutils conflict with `gtr` command
- `git-gtr` wrapper now properly resolves symlinks and delegates to main `gtr` script
- Version output now displays as "git gtr version X.X.X" instead of "gtr version X.X.X"
- Help messages and error output now reference `git gtr` instead of `gtr`
- Base directory resolution now canonicalizes paths before comparison to handle symlinks correctly
- README extensively reorganized and expanded with clearer examples and better structure

### Fixed

- Claude AI adapter now supports shell function definitions (e.g., `eval "$(ssh-agent -s)"`) in shell initialization files
- Path comparison logic now canonicalizes paths before checking if worktrees are inside repository
- `.gitignore` warnings now work correctly with symlinked paths
- Zsh completion: Fixed word array normalization to correctly handle `gtr` and `git-gtr` direct invocations (not just `git gtr`)
- Zsh completion: Fixed `new` command options to complete at any position, not just after the first argument
- Zsh completion: Added `--editor` completion for `editor` command with list of available editors
- Zsh completion: Added `--ai` completion for `ai` command with list of available AI tools
- Zsh completion: Added `--porcelain` completion for `list`/`ls` commands
- Zsh completion: Added `--global` completion for `config` command

## [1.0.0] - 2025-11-14

### Added

- Initial release of `gtr` (Git Worktree Runner)
- Core commands: `new`, `rm`, `go`, `open`, `ai`, `list`, `clean`, `doctor`, `config`, `adapter`, `help`, `version`
- Worktree creation with branch sanitization, remote/local/auto tracking, and `--force --name` multi-worktree support
- Base directory resolution with support for `.` (repo root) and `./path` (inside repo) plus legacy sibling behavior
- Configuration system via `git config` (local→global→system precedence) and multi-value merging (`copy.include`, `hook.postCreate`, etc.)
- Editor adapter framework (cursor, vscode, zed, idea, pycharm, webstorm, vim, nvim, emacs, sublime, nano, atom)
- AI tool adapter framework (aider, claude, codex, cursor, continue)
- Hooks system: `postCreate`, `postRemove` with environment variables (`REPO_ROOT`, `WORKTREE_PATH`, `BRANCH`)
- Smart file copying (include/exclude glob patterns) with security guidance (`.env.example` vs `.env`)
- Shell completions for Bash, Zsh, and Fish
- Diagnostic commands: `doctor` (environment check) and `adapter` (adapter availability)
- Debian packaging assets (`build-deb.sh`, `Makefile`, `debian/` directory)
- Contributor & AI assistant guidance: `.github/instructions/*.instructions.md`, `.github/copilot-instructions.md`, `CLAUDE.md`
- Support for storing worktrees inside the repository via `gtr.worktrees.dir=./<path>`

### Changed

- Improved base directory resolution logic to distinguish `.` (repo root), `./path` (repo-internal) from other relative values (sibling directories)

[Unreleased]: https://github.com/coderabbitai/git-worktree-runner/compare/v3.3.2...HEAD
[3.3.2]: https://github.com/coderabbitai/git-worktree-runner/compare/v3.3.1...v3.3.2
[3.3.1]: https://github.com/coderabbitai/git-worktree-runner/compare/v3.3.0...v3.3.1
[3.3.0]: https://github.com/coderabbitai/git-worktree-runner/compare/v3.2.2...v3.3.0
[3.2.2]: https://github.com/coderabbitai/git-worktree-runner/compare/v3.2.1...v3.2.2
[3.2.1]: https://github.com/coderabbitai/git-worktree-runner/compare/v3.2.0...v3.2.1
[3.2.0]: https://github.com/coderabbitai/git-worktree-runner/compare/v3.1.0...v3.2.0
[2.10.0]: https://github.com/coderabbitai/git-worktree-runner/compare/v2.9.0...v2.10.0
[2.8.1]: https://github.com/coderabbitai/git-worktree-runner/compare/v2.8.0...v2.8.1
[2.8.0]: https://github.com/coderabbitai/git-worktree-runner/compare/v2.7.3...v2.8.0
[2.7.3]: https://github.com/coderabbitai/git-worktree-runner/compare/v2.7.2...v2.7.3
[2.7.2]: https://github.com/coderabbitai/git-worktree-runner/compare/v2.7.1...v2.7.2
[2.7.1]: https://github.com/coderabbitai/git-worktree-runner/compare/v2.7.0...v2.7.1
[2.7.0]: https://github.com/coderabbitai/git-worktree-runner/compare/v2.6.0...v2.7.0
[2.6.0]: https://github.com/coderabbitai/git-worktree-runner/compare/v2.5.0...v2.6.0
[2.5.0]: https://github.com/coderabbitai/git-worktree-runner/compare/v2.4.0...v2.5.0
[2.4.0]: https://github.com/coderabbitai/git-worktree-runner/compare/v2.3.1...v2.4.0
[2.3.1]: https://github.com/coderabbitai/git-worktree-runner/compare/v2.3.0...v2.3.1
[2.3.0]: https://github.com/coderabbitai/git-worktree-runner/compare/v2.2.0...v2.3.0
[2.2.0]: https://github.com/coderabbitai/git-worktree-runner/compare/v2.1.0...v2.2.0
[2.1.0]: https://github.com/coderabbitai/git-worktree-runner/compare/v2.0.0...v2.1.0
[2.0.0]: https://github.com/coderabbitai/git-worktree-runner/compare/v1.0.0...v2.0.0
[1.0.0]: https://github.com/coderabbitai/git-worktree-runner/releases/tag/v1.0.0
