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

User data, generated state, caches, and credentials are never dotfiles. In particular, do not track Fish universal variables, GitHub authentication data, ELinks bookmarks/cookies/history, Kew's library database or runtime state, Concord logs, downloaded dictionaries, or Termux authentication files.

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
- Do not bundle the current Termux font binary. Its metadata identifies it as JetBrainsMono Nerd Font, but the exact Nerd Fonts source/release is not established. Fetch a distributable Nerd Font release with its license during setup instead.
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
- The metadata and lock files have also been reviewed: `lazy-lock.json`, `lazyvim.json`, `.neoconf.json`, `README.md`, and `stylua.toml`.
- The current language-server configuration includes Pyright, clangd, TypeScript (`ts_ls`), CSS, and Java (JDTLS). Their executable installation must be handled separately from the Neovim plugin bootstrap.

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
- The existing config has been inspected; a compact replacement still needs to be prepared and tested.

### Concord

- Track the normal user config only after a final secret check.
- Never track `concord.log` or authentication state.
- Preserve the existing Termux-specific source changes as a real Git patch generated from the current working tree diff, not as a fork or a manually reconstructed patch.
- Store the patch at `patches/concord/termux.patch`.
- On Termux, clone or use the user's chosen Concord directory, apply the patch, and build.
- On generic Linux, leave upstream Concord source unchanged.
- Ask for the clone destination; support both a new clone and an existing checkout.
- Do not stage or alter the user's Concord working tree as part of dotfiles setup.
- The current diff was reviewed: it changes `Cargo.toml` and `src/tui/clipboard.rs` for Termux clipboard support. Patch generation and clean-checkout validation remain pending.

### Other utility configs

- Keep the Kew preferences, but move the Android music-library path into the Termux overlay. Exclude `kewstaterc` and library data.
- Keep the Qalculate preferences; do not include calculation history or other runtime state.
- Keep the GitHub CLI's non-secret `config.yml`; exclude `hosts.yml` because it contains authentication data.
- Omit Ranger's default-heavy config unless a smaller file of intentional overrides is needed.
- Omit lazygit's empty config.
- Do not add Aichat, Endcord, or other intentionally excluded application configs.

## Packages

The installer should install the selected tools by default, with category and per-package skip controls. Every optional stage should be independently skippable, and unattended mode should have explicit flags rather than waiting for prompts.

Planned utilities include the user's workflow tools such as GitHub CLI, lazygit, fzf, fd, jq, ripgrep, rsync, lsd, Starship, htop, lsof, uv, Ruff, scc, ffmpeg, exiftool, mpv, Qalculate, sdcv, translate-shell, rclone, ELinks, Kew, and Ranger. Final package names and platform availability need checking before implementation.

Fish, Neovim, tmux, Git, and the required build tools are treated as setup dependencies rather than optional extras. Optional tools should still be individually skippable.

## Android SDK

- Target location on Termux: `$PREFIX/opt/android-sdk`.
- Ask before installing or migrating the SDK.
- Detect and reuse the existing SDK when possible.
- The current SDK is under `~/android-sdk` and is approximately 3 GB. It contains Build Tools 34.0.0, 35.0.0, and 36.0.0; Android platforms 33, 35, and 36; platform-tools; command-line tools; and NDK 27.0.12077973.
- Offer a safe migration that preserves the original until the new location is verified.
- Preserve installed components where present.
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
| Repository bootstrap | Complete; private repository and planning PR exist |
| Fish inventory and portability split | Audited; migration plan pending |
| tmux config and plugin inventory | Audited; XDG migration planned |
| ELinks config | Inspected; compact config still to prepare and test |
| Concord config | Reviewed; no apparent credentials in the supplied config; final secret check before tracking |
| Concord Termux source diff | Reviewed; patch generation and clean-checkout validation pending |
| Neovim Lua files | Audited; no Android-specific references found |
| Neovim metadata and lock files | Audited |
| Utility configs | Audited; Kew, Qalculate and GitHub CLI selected; Ranger and lazygit configs excluded |
| Android SDK inventory | Audited; safe migration and verification pending |
| Termux properties and colors | Audited; preserve in Termux overlay |
| Termux font | Identified as JetBrainsMono Nerd Font; exact source/release still unverified, so fetch a licensed release during setup |

## Next steps

1. Finalize the exact shared/platform directory layout and the config deployment approach.
2. Prepare the compact ELinks config and compare/test its appearance and behavior against the current one.
3. Generate the Concord patch from the actual Termux working-tree diff and validate it against a clean upstream checkout. This requires access to the live Termux source directory.
4. Implement the installer and config deployment on a feature branch.
5. Test a rerun and a backup/restore path on Termux before treating the implementation as complete.
6. Test the generic Linux path once a target distro or test environment is available.
