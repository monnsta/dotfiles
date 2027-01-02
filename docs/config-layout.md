# Configuration layout and deployment

This document describes how configuration files are organized and how the installer deploys them.

## Repository structure

```text
dotfiles/
├── config/                         # Shared files mapped into $XDG_CONFIG_HOME
│   ├── fish/
│   │   ├── config.fish
│   │   ├── fish_plugins
│   │   ├── conf.d/
│   │   └── functions/
│   ├── nvim/
│   │   ├── init.lua
│   │   ├── lazy-lock.json
│   │   ├── lazyvim.json
│   │   ├── .neoconf.json
│   │   ├── stylua.toml
│   │   └── lua/
│   ├── tmux/
│   │   ├── tmux.conf
│   │   ├── theme.conf
│   │   ├── keymaps/
│   │   │   └── modes.conf
│   │   ├── status/
│   │   │   ├── format.conf
│   │   │   ├── mode.conf
│   │   │   └── tabs.conf
│   │   └── scripts/               # Executable helpers only
│   ├── browsh/
│   │   └── config.toml
│   ├── kew/
│   │   └── kewrc
│   ├── concord/
│   │   └── config.toml
│   ├── gh/
│   │   └── config.yml
│   ├── qalculate/
│   │   └── qalc.cfg
├── home/                           # Shared files mapped relative to $HOME
│   └── .hushlogin                 # Suppress login messages where supported
├── platform/
│   ├── termux/
│   │   ├── config/                 # Termux files mapped into $XDG_CONFIG_HOME
│   │   │   └── kew/
│   │   │       └── kewrc
│   │   └── home/                   # Termux files mapped relative to $HOME
│   │       └── .termux/
│   │           ├── termux.properties
│   │           └── colors.properties
│   ├── linux/
│   ├── macos/
│   ├── freebsd/
│   └── openbsd/
├── patches/
│   └── concord/
│       └── termux.patch
├── install/
└── docs/
```

The tree shows intended locations, not a requirement to create empty directories. Only files that are actually needed should be added.

## Path mapping

- `config/` maps to `$XDG_CONFIG_HOME`. If `XDG_CONFIG_HOME` is unset or empty, use `$HOME/.config`.
- `home/` maps to `$HOME`.
- `platform/{termux,linux,macos,freebsd,openbsd}/config/` map to the same XDG root, with the selected platform taking precedence over a shared file at the identical relative path.
- The corresponding `home/` overlays map to `$HOME` using the same precedence rule.
- Platform directories are overlays, not separate config roots. Shared files remain active unless a platform supplies a file at the same relative path.

This keeps the repository structure independent of the actual home directory and supports a non-default XDG config location.

## Deployment model

Use file-level symbolic links, not a symlink of the entire `.config` directory.

1. Detect the platform and resolve `HOME` and `XDG_CONFIG_HOME`.
2. Enumerate tracked files from the shared `config/` and `home/` trees.
3. Add files from the selected platform overlay. When the same relative destination exists in both layers, select the platform file.
4. Create destination directories as needed.
5. For each managed file, create or refresh a symlink pointing to the selected file in the dotfiles checkout.
6. Leave unrelated files and directories alone.

File-level links allow existing application state and user-created files to coexist with managed configuration. They also allow Fish's `conf.d` directory to contain shared and platform-specific snippets together.

### Existing destination handling

- If the destination is absent, create the symlink.
- If it is already the correct symlink, leave it unchanged.
- If it is a symlink managed by this repository but points to an older platform source, update it to the selected source.
- If it is a regular file, directory, or symlink not owned by this setup, do not overwrite it silently. Back it up to a timestamped location outside the source repository, then ask for confirmation before replacing it. In unattended mode, stop with a clear conflict unless the user explicitly enabled backup-and-replace.
- Never recursively replace an application config directory.
- Never touch runtime data, credentials, caches, or unrelated files.
- Backups must not be placed in or cleaned from `$HOME/Downloads`.

The installer records ownership information to distinguish its own links from unrelated symlinks. It does not infer ownership merely because a path is under `~/.config`.

## Application-specific placement

### Fish

- Put portable startup, aliases, functions, plugin declarations, and shared `conf.d` snippets under `config/fish/`.
- Put Termux-only snippets under `platform/termux/config/fish/conf.d/`, including the optional chroot startup, Termux:API notifications, and clipboard integration. The Android SDK task does not write Fish configuration, add SDK paths to `PATH`, or set `ANDROID_HOME` or `ANDROID_SDK_ROOT`.
- Put generic Linux-specific snippets under `platform/linux/config/fish/conf.d/` only when needed. Add macOS or BSD overlays only when a real platform-specific difference requires one.
- Use distinct filenames for additive snippets so shared and platform files coexist. Reserve same-path replacement for a deliberate full-file override.
- Track `fish_plugins`; do not track Fisher-generated plugin runtime files or `fish_variables`.

### Neovim

- Keep the audited Lua configuration and its required metadata under `config/nvim/`.
- Keep this as a single shared configuration unless a real platform-specific incompatibility is found.
- Deploy Neovim configuration files individually so user data and unrelated files in the Neovim config directory remain untouched.

### tmux

- Store the main configuration at `config/tmux/tmux.conf`. Keep shared theme settings in the generated `theme.conf` file at the tmux config root.
- Keep mode key tables in `config/tmux/keymaps/`, status-format fragments in `config/tmux/status/`, and executable helpers in `config/tmux/scripts/`. The scripts directory contains only runnable `.sh` helpers; it does not contain tmux configuration fragments.
- Split status rendering by responsibility: `status/mode.conf` maps key tables to mode badges, `status/tabs.conf` renders the paged window strip, and `status/format.conf` assembles the first status row and its menu control. The keymap file groups the mode bindings and is sourced by the main configuration.
- The bottom status line shows the active mode on the left, a centered window strip, and a clickable **F1 Menu** control on the right. The first status row keeps the mode badge, paging controls, window strip, new-tab control, and menu in their compact left-to-right flow. Components are separated by a single black character of spacing; hidden paging controls take no space. Every window tab resets its mouse range and style before the next entry, preventing click targets and colours from bleeding into adjacent tabs. Inactive tabs use a subtly raised background.
- Clicking a tab, the **+** new-tab control, or **F1 Menu** gives immediate pressed-state feedback while the mouse button is held. The pressed state uses the shared theme accent and clears on release; tabs track their pressed state per window.
- New windows created through the configured new-tab action are named `Tab #n`. Double-click a tab to rename it; the manually entered name replaces the default completely and remains unchanged.
- Clicking the mode indicator returns the client to Normal mode. The F1 menu opens at the bottom-right and has two pages: all Zellij-style modes, followed by the tmux keybindings. Clicking a menu item invokes the same action as its keyboard binding. tmux's native menu shortcuts are single keys, so the displayed multi-key chords identify the real tmux binding while menu navigation uses a one-key mnemonic.
- The mode list is Normal, Locked, Resize, Pane, Move, Tab, Scroll, Search, Enter Search, Rename Tab, Rename Pane, Rename Session, Session, and Tmux. Locked mode passes ordinary key presses through to the active pane and unlocks with Alt+backtick.
- `Ctrl+h` enters Move mode, where `h/j/k/l` swap the active pane with its nearest directional neighbour. `Ctrl+n` enters Resize mode. `Ctrl+b` remains the native tmux prefix; it never opens the menu. Only F1 or the status-line F1 Menu control opens the popup.
- Keep TPM under `~/.config/tmux/plugins/`; the installer checks out a reviewed, pinned commit. The primary config conditionally sources `platform.conf` when present, and the Termux overlay supplies its Fish shell and clipboard integration.
- Do not deploy the unused Catppuccin checkouts.

### Browsh

- Store the shared configuration at `config/browsh/config.toml`, which deploys to `${XDG_CONFIG_HOME:-$HOME/.config}/browsh/config.toml`.
- Keep Browsh's Firefox profile, browsing history, cache, and session state outside the repository.
- The configuration uses the `firefox` executable from `PATH` and requires a true-colour terminal.

### Concord

- Store the reviewed user preferences at `config/concord/config.toml`; runtime logs and authentication state stay outside the repository.
- Keep the Termux source compatibility changes in `patches/concord/termux.patch`; patches are applied to an upstream checkout and are not configuration overlays.
- The setup flow asks for the checkout destination, supports an existing checkout, and does not alter unrelated user changes.

### Utility configs

- GitHub CLI: deploy only `config/gh/config.yml`; never deploy or track `hosts.yml`.
- Qalculate: deploy `config/qalculate/qalc.cfg`; keep history and runtime state out.
- Kew: keep the shared configuration at `config/kew/kewrc` and use a complete Termux override at `platform/termux/config/kew/kewrc` for the Android music path. Kew has no verified include mechanism, so the platform file intentionally replaces the shared file. Do not copy bundled themes or layouts; Kew manages its included themes, and custom assets should be added only when the user creates them.
- Ranger and lazygit use their application defaults; this repository does not manage custom configuration for them.

### Termux settings

- Put `.termux/termux.properties` and `.termux/colors.properties` under `platform/termux/home/.termux/`. Deploy them with the dedicated home-only task so selecting it does not redeploy every XDG configuration.
- Install JetBrainsMono Nerd Font Regular v3.5.1 at `~/.termux/font.ttf` from the pinned Nerd Fonts source; retain its SIL Open Font License 1.1 text beside it. Verify both downloads before replacing any existing files.
- The tracked Termux setting keeps `allow-external-apps=false`, preventing external applications from invoking Termux commands.

## Installer behavior

The POSIX shell installer supports Termux, Linux, macOS, FreeBSD, and OpenBSD. WSL follows the Linux path; native Windows is not supported.

The installer resolves the home and XDG configuration directories, detects the platform, applies the matching overlay, and deploys individual file symlinks. It supports dry runs, managed ownership records, conflict backups, and explicit non-interactive behavior. Installation and cleanup are task-based, and package installation, configuration deployment, Android SDK setup, and Concord setup can be selected independently.

The installer does not delete files simply because they are absent from the repository. It preserves unrelated application state, credentials, caches, and user files. Cleanup never includes `$HOME/Downloads`.
