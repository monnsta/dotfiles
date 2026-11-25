# Installer

The setup CLI runs individual tasks or complete task groups. It prepares the environment first, then deploys configuration. Tasks are idempotent where practical, and dependencies are resolved automatically.

List tasks and their dependencies:

```sh
sh install/install.sh --list
```

Run every available task:

```sh
sh install/install.sh
```

Run one task, a group, or skip selected tasks:

```sh
sh install/install.sh --group config
sh install/install.sh --task config.fish
sh install/install.sh --group config --skip config.tmux
sh install/install.sh --task environment.set-shell
```

Preview before making changes:

```sh
sh install/install.sh --dry-run
sh install/install.sh --task config.fish --dry-run
```

The environment tasks check the platform and package manager, install Fish and tmux when missing, install Termux's `proot` support when the configured startup requires `termux-chroot`, and offer to set Fish as the login shell. Supported Linux package managers are apt, DNF, Pacman, Zypper, and APK. Linux package installation uses root or sudo. Changing the Linux login shell may require authentication.

The configuration tasks deploy individual file symlinks, platform overlays, conflict preflight, explicit backups, and a persistent ownership manifest. Deploying one component preserves ownership records for other components. Backups and the manifest live under `$XDG_STATE_HOME/dotfiles`, or `$HOME/.local/state/dotfiles` when XDG state is unset. Backups are never placed in Downloads.

The tmux task bootstraps TPM from the official `tmux-plugins/tpm` repository into `$XDG_CONFIG_HOME/tmux/plugins/tpm` (or `$HOME/.config/tmux/plugins/tpm`). It leaves a working checkout alone and refuses to overwrite an incomplete destination. Use `--skip-tpm` to skip this step.

Run the test suites with:

```sh
sh install/test-installer.sh
sh install/test-task-runner.sh
```
