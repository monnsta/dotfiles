# Installer

The setup CLI is built around one recursive task tree. Every node is an executable task and can contain nested tasks. Running a task runs its own action followed by its descendants. Dependencies are resolved automatically before the task that needs them.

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

The environment tasks check the platform and package manager, install Fish and tmux when missing, install Termux's `proot` support when the configured startup requires `termux-chroot`, and offer to set Fish as the login shell. Supported Linux package managers are apt, DNF, Pacman, Zypper, and APK. Linux package installation uses root or sudo. Changing the Linux login shell may require authentication.

The tmux task has separate TPM and configuration children. TPM can be skipped independently with `--skip config.tmux.tpm`.

The configuration tasks deploy individual file symlinks, platform overlays, conflict preflight, explicit backups, and a persistent ownership manifest. Deploying one component preserves ownership records for other components. Backups and the manifest live under `$XDG_STATE_HOME/dotfiles`, or `$HOME/.local/state/dotfiles` when XDG state is unset. Backups are never placed in Downloads.

Run the test suites with:

```sh
sh install/test-installer.sh
sh install/test-task-runner.sh
```
