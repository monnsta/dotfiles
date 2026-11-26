# Installer

The setup CLI is built around a recursive task tree declared in `tasks/registry.tsv`. Each row defines a task ID, parent, description, dependencies, handler, and handler argument. Running a task runs its own action followed by its descendants. Dependencies are resolved automatically before the task that needs them. Task behavior lives in separate action modules, so adding a config deployment or a catalog-backed tool does not require editing task-tree lookup functions.

The installer uses a terminal-aware interface with colored task states, a nested task tree, clear deployment messages, and a final summary. It detects the current terminal width, wraps long messages and task descriptions, and indents continuation lines beneath their text. It uses built-in shell and standard utilities, so no presentation package is required. Color is enabled only for interactive terminals and can be disabled with `NO_COLOR=1`.

List the task tree:

```sh
sh install/install.sh --list
```

Run every root task:

```sh
sh install/install.sh
```

Run one task and its nested tasks, or skip a task subtree:

```sh
sh install/install.sh --task config
sh install/install.sh --task config.tmux
sh install/install.sh --task config.tmux --skip config.tmux.tpm
sh install/install.sh --task config.tmux.config
sh install/install.sh --task environment.set-shell
```

Preview before making changes:

```sh
sh install/install.sh --dry-run
sh install/install.sh --task config.tmux --dry-run
```

The installer supports Termux, generic Linux, macOS, FreeBSD, and OpenBSD. Windows is not supported natively because the setup scripts require a POSIX shell and Unix symlinks; WSL is detected as Linux.

The environment tasks check the platform and package manager, install Fish and tmux when missing, install Termux's `proot` support when the configured startup requires `termux-chroot`, and offer to set Fish as the login shell. Logical tool IDs, executable names, platform support, and package names are mapped in `packages/catalog.tsv`. Package-manager detection and command adapters live in `packages.sh`.

Supported package managers are:

- Termux: `pkg`
- Linux: apt, DNF, Pacman, Zypper, APK, XBPS, Gentoo Portage, and Linuxbrew as a fallback
- macOS: Homebrew or MacPorts
- FreeBSD: `pkg`
- OpenBSD: `pkg_add`

Package managers that require elevated access use root, `sudo`, or `doas`. Homebrew must run as the installing user. Package names can differ by distribution, so add explicit catalog rows when a package manager uses a different name.

The tmux task has separate TPM and configuration children. TPM can be skipped independently with `--skip config.tmux.tpm`.

The configuration tasks deploy individual file symlinks, platform overlays, conflict preflight, explicit backups, and a persistent ownership manifest. Deploying one component preserves ownership records for other components. Backups and the manifest live under `$XDG_STATE_HOME/dotfiles`, or `$HOME/.local/state/dotfiles` when XDG state is unset. Backups are never placed in Downloads.

Run the test suites with:

```sh
sh install/test-installer.sh
sh install/test-task-runner.sh
```


## Extending the installer

Add task metadata to `tasks/registry.tsv` rather than adding parallel task-ID, hierarchy, dependency, and description cases. Use an existing handler when possible:

- `task_install_tool` installs a logical tool using `packages/catalog.tsv`.
- `task_deploy_config` deploys a component directory from `config/` or the selected platform overlay.
- `task_install_tpm` handles the tmux plugin-manager bootstrap.

Add a package catalog row for each supported platform and package-manager mapping. The catalog keeps the command used to detect an existing installation separate from the package name, which can differ. New package-manager adapters belong in `packages.sh`.

Configuration component names are discovered from the repository directories, so adding `config/nvim/` does not require changing a component allowlist.
