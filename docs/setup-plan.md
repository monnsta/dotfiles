# Setup plan

Status: planning and environment audit in progress.

This document records decisions made during the Termux and dotfiles audit. It is intentionally a working plan; open questions stay marked as pending until the existing setup has been inspected or tested.

## Goals

- Keep one private repository for reusable configuration and setup tooling.
- Support Termux on Android and generic Linux without assuming a particular Linux distribution.
- Keep shared behavior in a common configuration layer and put platform-specific behavior in separate overlays.
- Make a fresh setup install the selected tools by default while allowing each package and sensible setup step to be skipped.
- Preserve existing user data and configuration. Back up files before replacing or linking them.
- Keep the current Termux setup working while the new layout is tested.

## Confirmed scope

Configurations selected for the repository:

- Fish
- Neovim
- tmux
- ELinks
- Concord
- Selected small utility configs, only after checking that they contain useful preferences and no machine-specific or sensitive data

Aichat and its config are excluded from the repository.

Other existing config directories that were intentionally left out remain excluded. This includes configurations for Glow, htop, lftp, mpv, Neofetch, rclone, sdcv, and unrelated applications. Installing a utility does not automatically mean tracking its config.

User data, generated state, caches, and credentials are never dotfiles. In particular, do not track Fish universal variables, GitHub authentication data, ELinks bookmarks/cookies/history, Kew's library database, Concord logs, downloaded dictionaries, or Termux authentication files.

## Proposed repository layout

The exact layout may be adjusted after the remaining config audit.

```text
dotfiles/
├── config/                 # Shared application configuration
├── platform/
│   ├── termux/             # Android/Termux-specific configuration
│   └── linux/              # Generic Linux-specific configuration
├── patches/
│   └── concord/
│       └── termux.patch
├── install/                # Installer and platform/package helpers
└── docs/
    └── setup-plan.md
```

The installer should assemble or link shared and platform-specific files into their expected XDG locations. It should not require GNU Stow or another third-party dotfile manager unless a later decision establishes a clear benefit.

## Platform behavior

### Shared

Keep portable Fish functions, aliases, plugin declarations, Neovim Lua configuration, and application preferences in the shared layer wherever possible.

### Termux

- Preserve the existing `termux-chroot` startup behavior.
- Keep Termux:API integrations, Android clipboard commands, notification behavior, and Android SDK environment settings in the Termux layer.
- Keep Termux properties and color settings separate from generic Linux configuration.
- Do not bundle the current Termux font until its family and redistribution license have been checked.
- Preserve the current `allow-external-apps=true` choice only with a note explaining its security implications.

### Generic Linux

- Do not hardcode a distro or package manager.
- Detect supported package managers and map package names per distro.
- Ask the user when a package manager or package mapping cannot be identified.
- Keep Linux clipboard and default-shell behavior separate from Termux-specific commands.

## Application notes

### Fish

- Split portable configuration from Termux-specific startup, environment, clipboard, and notification integrations.
- Track `fish_plugins`, but not Fisher-generated plugin files.
- Never track `fish_variables`.
- Keep the existing key bindings and working prompt behavior unless testing reveals a portability issue.
- Track the custom `copy` function and prompt only after reviewing their platform adapters.

### Neovim

- Start a clean configuration in this repository; do not import the old repository's Git history.
- Keep the existing configuration intact until the replacement has been tested.
- The audited Lua files contain no explicit Android paths or Termux-specific references.
- The current language-server configuration includes Pyright, clangd, TypeScript (`ts_ls`), CSS, and Java (JDTLS). Their executable installation must be handled separately from the Neovim plugin bootstrap.
- Review the remaining metadata and lock files before copying: `lazy-lock.json`, `lazyvim.json`, `.neoconf.json`, `README.md`, and `stylua.toml`.

### tmux

- Use `~/.config/tmux/tmux.conf` as the primary config location.
- Move TPM under `~/.config/tmux/plugins/` and configure TPM to use that path.
- Keep the active TPM plugin declaration for `tmux-yank`; let TPM install it on a fresh setup.
- The two installed Catppuccin plugin checkouts appear unused by the current config and are not part of the planned plugin set.
- Move reload bindings and plugin paths to the XDG config location.
- Keep Termux clipboard commands and the Termux Fish path in the Termux overlay. Define appropriate generic Linux behavior separately.
- Preserve the existing window, pane, status bar, and navigation preferences.

### ELinks

- Preserve the custom black/white/green UI and the explicit tab, browsing, and terminal preferences.
- Keep relevant `screen-256color` and `xterm-256color` terminal settings.
- Reduce generated comments and default-only settings where this can be done without changing behavior.
- Exclude bookmarks, cookies, and browsing history.

### Concord

- Track the normal user config only after a final secret check.
- Never track `concord.log` or authentication state.
- Preserve the existing Termux-specific source changes as a real Git patch generated from the current working tree diff, not as a fork or a manually reconstructed patch.
- Store the patch at `patches/concord/termux.patch`.
- On Termux, clone or use the user's chosen Concord directory, apply the patch, and build.
- On generic Linux, leave upstream Concord source unchanged.
- Ask for the clone destination; support both a new clone and an existing checkout.
- Do not stage or alter the user's Concord working tree as part of dotfiles setup.

### Other utility configs

Only include files that contain portable preferences worth carrying over. Do not include authentication, databases, history, or downloaded data. The status of the Kew, Ranger, lazygit, Qalculate, and GitHub CLI config files remains under audit.

## Packages

The installer should install the selected tools by default, with category and per-package skip controls. Every optional stage should be independently skippable, and unattended mode should have explicit flags rather than waiting for prompts.

Planned utilities include the user's workflow tools such as GitHub CLI, lazygit, fzf, fd, jq, ripgrep, rsync, lsd, Starship, htop, lsof, uv, Ruff, scc, ffmpeg, exiftool, mpv, Qalculate, sdcv, translate-shell, rclone, ELinks, Kew, and Ranger. Final package names and platform availability need checking before implementation.

Fish, Neovim, tmux, Git, and the required build tools are treated as setup dependencies rather than optional extras. Optional tools should still be individually skippable.

## Android SDK

- Target location on Termux: `$PREFIX/opt/android-sdk`.
- Ask before installing or migrating the SDK.
- Detect and reuse the existing SDK when possible.
- The current SDK is under `~/android-sdk`; offer a safe migration that preserves the original until the new location is verified.
- Preserve installed platform-tools, command-line tools, Build Tools, platforms, and NDK components where present.
- Do not redownload working SDK components unnecessarily.

## Installer behavior

- Detect Termux versus generic Linux.
- Detect the available package manager on Linux; ask when detection or package mapping is uncertain.
- Default interactive answers to yes.
- Provide noninteractive flags for skipping individual packages and major stages.
- Make backups before changing existing files.
- Never overwrite or delete user data without an explicit operation.
- Never include `$HOME/Downloads` in cleanup or migration cleanup.
- Print a clear summary of actions, skipped steps, and failures.
- Support reruns safely.

## Git workflow

- Use a separate branch and pull request for each logical change.
- Use Conventional Commits, with scopes where useful.
- Do not introduce an `AGENTS.md` or agent instructions file.
- Keep changes reviewable and test them on the current Termux setup before treating them as complete.

## Audit status

| Area | Status |
| --- | --- |
| Repository bootstrap | Complete |
| Fish inventory and portability split | Audited; migration plan pending |
| tmux config and plugin inventory | Audited; XDG migration planned |
| ELinks config | Main preferences identified; compact config still to prepare and test |
| Concord config | No apparent secret in reviewed output; final check pending |
| Concord Termux source diff | Previously reviewed; patch generation and validation pending |
| Neovim Lua files | Audited; no Android-specific references found |
| Neovim metadata and lock files | Pending |
| Kew and Ranger packages | Available in Termux repositories; installer integration pending |
| Other utility configs | Pending |
| Android SDK migration details | Pending |
| Termux properties and font license | Pending |

## Next steps

1. Finish auditing utility configs and the remaining Neovim metadata.
2. Confirm the ELinks compact config preserves the current appearance and behavior.
3. Finalize the exact shared/platform directory layout.
4. Generate and validate the Concord patch from the real source diff.
5. Implement the installer and config deployment on a feature branch.
6. Test a rerun and a backup/restore path on Termux before opening the implementation PR.
7. Test the generic Linux path once a target distro or test environment is available.
