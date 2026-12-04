# Configuration layout and deployment

This document defines how configuration files are stored and deployed. It is a design specification, not an installer implementation.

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
│   │   └── tmux.conf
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

The installer should record enough ownership information to distinguish its own links from unrelated symlinks. It must not infer ownership merely because a path is under `~/.config`.

## Application-specific placement

### Fish

- Put portable startup, aliases, functions, plugin declarations, and shared `conf.d` snippets under `config/fish/`.
- Put Termux-only snippets under `platform/termux/config/fish/conf.d/`, including the optional chroot startup, Termux:API notifications, Android SDK environment, and clipboard integration.
- Put generic Linux-specific snippets under `platform/linux/config/fish/conf.d/` only when needed. Add macOS or BSD overlays only when a real platform-specific difference requires one.
- Use distinct filenames for additive snippets so shared and platform files coexist. Reserve same-path replacement for a deliberate full-file override.
- Track `fish_plugins`; do not track Fisher-generated plugin runtime files or `fish_variables`.

### Neovim

- Keep the audited Lua configuration and its required metadata under `config/nvim/`.
- Keep this as a single shared configuration unless a real platform-specific incompatibility is found.
- Do not copy the old repository's Git history or alter the existing `~/.config/nvim` checkout during development.

### tmux

- Store the primary file at `config/tmux/tmux.conf`, which deploys to `~/.config/tmux/tmux.conf`.
- Store TPM under the XDG plugin directory `~/.config/tmux/plugins/`.
- The primary config should conditionally source `platform.conf` from the same config directory when it exists. The Termux overlay supplies this file for the Termux Fish path and Termux clipboard commands; the generic Linux overlay supplies Linux-specific behavior if needed.
- Keep the TPM bootstrap path rooted at `~/.config/tmux/plugins/tpm/tpm`.
- Do not deploy the unused Catppuccin checkouts.

### Browsh

- Store the shared configuration at `config/browsh/config.toml`, which deploys to `${XDG_CONFIG_HOME:-$HOME/.config}/browsh/config.toml`.
- Keep Browsh's Firefox profile, browsing history, cache, and session state outside the repository.
- Check the current Termux Firefox executable path and terminal true-colour support before finalizing shared settings.

### Concord

- Store the reviewed user preferences at `config/concord/config.toml`; runtime logs and authentication state stay outside the repository.
- Keep the Termux source compatibility changes in `patches/concord/termux.patch`; patches are applied to an upstream checkout and are not configuration overlays.
- The setup flow asks for the checkout destination, supports an existing checkout, and does not alter unrelated user changes.

### Utility configs

- GitHub CLI: deploy only `config/gh/config.yml`; never deploy or track `hosts.yml`.
- Qalculate: deploy `config/qalculate/qalc.cfg`; keep history and runtime state out.
- Kew: keep the shared configuration at `config/kew/kewrc` and use a complete Termux override at `platform/termux/config/kew/kewrc` for the Android music path. Kew has no verified include mechanism, so the platform file intentionally replaces the shared file. Do not copy bundled themes or layouts; Kew manages its included themes, and custom assets should be added only when the user creates them.
- Do not deploy Ranger or lazygit configs unless a later audit identifies intentional non-default settings worth keeping.

### Termux settings

- Put `.termux/termux.properties` and `.termux/colors.properties` under `platform/termux/home/.termux/`. Deploy them with the dedicated home-only task so selecting it does not redeploy every XDG configuration.
- Install JetBrainsMono Nerd Font Regular v3.5.1 at `~/.termux/font.ttf` from the pinned Nerd Fonts source; retain its SIL Open Font License 1.1 text beside it. Verify both downloads before replacing any existing files.
- Keep `allow-external-apps=false` by default and document the security implications before enabling it.

## Installer boundaries

The installer should be implemented in portable shell and run under Termux, Linux, macOS, FreeBSD, and OpenBSD. WSL follows the Linux path; native Windows is outside the installer scope. It should:

- use the repository's relative paths and resolved destination roots rather than hardcoded home paths;
- detect Termux, Linux, macOS, FreeBSD, and OpenBSD separately;
- apply exactly one platform overlay;
- support preview/dry-run before changing files;
- back up conflicts and require confirmation before replacement;
- provide explicit noninteractive options for conflicts and optional stages;
- be safe to run repeatedly;
- never remove files merely because they are absent from the repository;
- keep package installation, config linking, SDK migration, and Concord checkout/build as independently skippable stages.

The installer must not use a blanket `git add -A` or broad home-directory cleanup. It must never include `$HOME/Downloads` in cleanup.

## Deferred implementation details

The following belong to implementation and testing, not this layout specification:

- exact installer command-line flags and prompt wording;
- package-manager and package-name mappings;
- backup naming and retention details;
- Android SDK copy/verification/migration procedure;
- Concord patch application and build commands;
- exact Browsh option list after reviewing the current configuration;
- validation on a generic Linux environment.
