# Installer

The setup CLI runs individual tasks or complete task groups. Configuration deployment is currently split into Fish and tmux tasks. TPM is bootstrapped only by the tmux task and remains available for optional plugins.

List tasks:

```sh
sh install/install.sh --list
```

Run all available tasks (the default):

```sh
sh install/install.sh
```

Run a group, one task, or a group with an individual task skipped:

```sh
sh install/install.sh --group config
sh install/install.sh --task config.fish
sh install/install.sh --group config --skip config.tmux
```

Preview a selection before changing files:

```sh
sh install/install.sh --group config --dry-run
```

Configuration deployment supports individual file symlinks, platform overlays, conflict preflight, explicit backup-and-replace, and a persistent ownership manifest. Deploying one component preserves ownership records for the others. Backups and the manifest live under `$XDG_STATE_HOME/dotfiles`, or `$HOME/.local/state/dotfiles` when XDG state is unset. Backups are never placed in Downloads.

The tmux task bootstraps TPM from the official `tmux-plugins/tpm` repository into `$XDG_CONFIG_HOME/tmux/plugins/tpm` (or `$HOME/.config/tmux/plugins/tpm`). It leaves a working checkout alone and refuses to overwrite an incomplete destination. Use `--skip-tpm` to skip this step.

Run the test suites with:

```sh
sh install/test-installer.sh
sh install/test-task-runner.sh
```
