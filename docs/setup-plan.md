# Setup plan

Status: configuration deployment implementation in progress; machine validation pending.

This document records decisions made during the Termux and dotfiles audit. It is a working plan; implementation and test status must remain distinct from inspection status.

## Goals

- Keep one private repository for reusable configuration and setup tooling.
- Support Termux on Android and generic Linux without assuming a particular Linux distribution.
- Keep shared behavior in a common configuration layer and platform-specific behavior in overlays.
- Make a fresh setup install selected tools by default while allowing every package and sensible setup stage to be skipped.
- Preserve existing user data and configuration. Back up files before replacing or linking them.
- Keep the current Termux setup working while the new layout is tested.

## Confirmed scope

Configurations selected for the repository:

- Fish
- Neovim
- tmux
- Browsh
- Concord
- Selected utility configs: Kew, Qalculate, and GitHub CLI

Aichat and its config are excluded. Other intentionally excluded application configs include Glow, htop, lftp, mpv, Neofetch, rclone, sdcv, Endcord, Ranger's default-heavy config, and lazygit's empty config. Installing a utility does not automatically mean tracking its config.

Never track user data, generated state, caches, or credentials. This includes Fish universal variables, GitHub authentication data, Browsh's Firefox profile, browsing history, cache, and session state, Kew's library database and runtime state, Concord logs, downloaded dictionaries, and Termux authentication files.

## Configuration architecture

The detailed directory tree, path mapping, overlay precedence, symlink deployment rules, conflict handling, and application placement are defined in [Configuration layout and deployment](config-layout.md).

The core rules are:

- `config/` maps into `$XDG_CONFIG_HOME`, falling back to `$HOME/.config`.
- `home/` maps relative to `$HOME`.
- `platform/termux/{config,home}/` and `platform/linux/{config,home}/` are overlays on the shared trees.
- A platform file replaces a shared file only when both have the same relative destination. Otherwise, shared and platform-specific files coexist.
- Deploy individual files as symlinks. Do not symlink or replace the entire `.config` directory.
- Back up and confirm before replacing an existing unmanaged destination. Never silently overwrite user files.
- Never delete files merely because they are absent from the repository.

## Platform behavior

### Termux

- Preserve the existing `termux-chroot` startup behavior.
- Keep Termux:API integrations, Android clipboard commands, notification behavior, Android SDK environment settings, and Termux properties in the Termux overlay.
- Keep `.termux/termux.properties` and `.termux/colors.properties` under the Termux home overlay.
- Do not bundle the local font binary. Its metadata identifies it as JetBrainsMono Nerd Font, but the exact Nerd Fonts source/release is unverified. Fetch a distributable release with its license during setup.
- Preserve `allow-external-apps=true` only with documentation of its security implications.

### Generic Linux

- Do not hardcode a distro or package manager.
- Detect supported package managers and map package names per distro.
- Ask when package-manager detection or package mapping is uncertain.
- Keep Linux clipboard and default-shell behavior separate from Termux-specific commands.

## Application decisions

### Fish

- Shared portable startup, aliases, functions, plugin declarations, prompt, and common snippets live under `config/fish/`.
- Termux-only chroot startup, Termux:API notifications, Android SDK environment, and clipboard integration live under `platform/termux/config/fish/`.
- Use distinct filenames for additive `conf.d` snippets. Use same-path overrides only when a complete replacement is necessary.
- Track `fish_plugins`, not Fisher-generated runtime files or `fish_variables`.
- Keep existing working key bindings and prompt behavior unless portability testing reveals an issue.

### Neovim

- Start a clean configuration in this repository; do not import the old repository's Git history.
- Keep the existing configuration intact until the replacement has been tested.
- The Lua files and metadata/lock files have been audited. No explicit Android paths or Termux-specific references were found.
- Keep Neovim shared unless a real platform incompatibility is discovered.
- Install language-server executables separately from the plugin bootstrap. Current configured servers include Pyright, clangd, TypeScript (`ts_ls`), CSS, and Java (JDTLS).

### tmux

- Primary config: `~/.config/tmux/tmux.conf`.
- TPM plugins: `~/.config/tmux/plugins/`.
- Keep `tmux-yank`; do not deploy the unused Catppuccin checkouts.
- The shared config conditionally sources `platform.conf` from the same config directory. Termux supplies its Fish path and clipboard commands; Linux can supply its own platform behavior.
- Preserve existing window, pane, status bar, and navigation preferences.

### Browsh

- Store the shared config at `config/browsh/config.toml`, deployed to `${XDG_CONFIG_HOME:-$HOME/.config}/browsh/config.toml`.
- Keep Browsh's Firefox profile, browsing history, cache, and session state outside the repository.
- Browsh requires Firefox and a terminal with true-colour support; verify the Termux executable paths and package mapping during implementation.
- The current Termux setup has Browsh 1.8.3 and Firefox available on `PATH`; its config uses `path = "firefox"` and the `browsh-default` profile.
- The current config's HTTP server bind address is `0.0.0.0`, which listens on all interfaces. Review whether this should be changed to loopback before tracking the config.
- Review the existing config for user-specific values before copying it into the repository.

### Concord

- Track the user config at `config/concord/config.toml` only after a final secret check.
- Never track logs or authentication state.
- Generate `patches/concord/termux.patch` from the actual modified source checkout. Do not reconstruct it manually or maintain a fork.
- The patch changes `Cargo.toml` and `src/tui/clipboard.rs` for Termux clipboard support.
- The patch was captured from the actual working-tree diff and confirmed byte-for-byte against it.
- It passed reverse-apply and whitespace checks, then applied cleanly to an untouched `v2.7.0` worktree, changing only the intended two files.
- The user has previously built and run the patched version successfully on Termux.
- Ask for the checkout destination; support a new clone or existing checkout.
- Apply/build on Termux only. Leave upstream source unchanged on generic Linux.
- Do not stage or alter the user's Concord working tree during patch capture.

### Utility configs

- Kew: keep the current preferences. The Android music path requires a complete Termux-specific `kewrc` override because no include mechanism has been verified. Exclude `kewstaterc` and library data.
- Qalculate: keep `qalc.cfg`; exclude history and runtime state.
- GitHub CLI: keep the non-secret `config.yml`; exclude `hosts.yml`.
- Omit Ranger and lazygit configs unless a later audit finds intentional settings worth retaining.

## Packages

Planned utilities include GitHub CLI, lazygit, fzf, fd, jq, ripgrep, rsync, lsd, Starship, htop, lsof, uv, Ruff, scc, ffmpeg, exiftool, mpv, Qalculate, sdcv, translate-shell, rclone, Browsh, Kew, and Ranger.

Final package names and platform availability must be checked during implementation. Fish, Neovim, tmux, Git, and required build tools are setup dependencies. Other packages should be individually skippable, with useful category skips.

## Android SDK

- Target Termux location: `$PREFIX/opt/android-sdk`.
- Ask before installing or migrating.
- Existing SDK at `~/android-sdk` is approximately 3 GB and includes Build Tools 34.0.0, 35.0.0, 36.0.0; platforms 33, 35, 36; platform-tools; command-line tools; and NDK 27.0.12077973.
- Reuse the existing installation. Copy/migrate only after checking space and permissions, verify the new location, update environment references, and retain the original until the new SDK has been tested.
- Do not redownload working components unnecessarily.

## Installer requirements

- Detect Termux versus generic Linux.
- Detect Linux package managers without assuming a distro; ask if uncertain.
- Interactive prompts default to yes.
- Provide explicit noninteractive flags for skipping packages and stages.
- Support preview/dry-run.
- Back up existing files before replacement; stop on unmanaged conflicts in unattended mode unless backup-and-replace was explicitly requested.
- Keep package installation, config deployment, SDK migration, and Concord setup/build independently skippable.
- Be safe to rerun and report actions, skips, and failures.
- Never overwrite or delete user data without explicit authorization.
- Never include `$HOME/Downloads` in cleanup or migration cleanup.

## Git workflow

- Use a separate branch and pull request for each logical change.
- Use Conventional Commits, with scopes where useful.
- Do not add `AGENTS.md` or agent instruction files.
- Test changes on the current Termux setup before treating them as complete.

## Audit status

| Area | Status |
| --- | --- |
| Repository bootstrap | Complete; configuration layout merged |
| Fish inventory and portability split | Audited; deployment plan documented |
| tmux config and plugin inventory | Audited; XDG migration and platform split documented |
| Installer | Initial file-level symlink deployer and isolated safety tests implemented; Termux validation pending |\n| Browsh config | Existing config reviewed; path and executables verified; secret/network-bind review before tracking |
| Concord config | Reviewed; final secret check before tracking |
| Concord Termux source diff | Patch captured; exact diff and clean-checkout apply verified; prior Termux build/run confirmed |
| Neovim Lua files and metadata | Audited; no explicit Android-specific references found |
| Utility configs | Audited; Kew, Qalculate, GitHub CLI selected; Ranger and lazygit excluded |
| Android SDK inventory | Audited; safe migration and verification pending |
| Termux properties and colors | Audited; overlay placement documented |
| Termux font | Family identified; exact upstream Nerd Fonts release unverified |

## Next steps

1. Finish remaining source/config checks and review the documentation PRs.
2. Implement the installer and file deployment on a feature branch.
3. Test preview mode, conflicts/backups, reruns, and restore behavior on Termux.
4. Test the generic Linux path in a Linux environment.
5. Perform the SDK migration only after the installer and path changes are tested and the user confirms the operation.
