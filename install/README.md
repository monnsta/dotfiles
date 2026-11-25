# Installer

The installer deploys repository configuration as individual symlinks and bootstraps TPM when the repository includes the tmux config. TPM is kept available for optional plugins; no plugins are installed automatically. It does not install general packages, migrate the Android SDK, or clone/build Concord yet.

From the repository root:

```sh
sh install/install.sh --dry-run
sh install/test-installer.sh
```

The dry run lists intended changes, including a missing TPM checkout, without creating destination directories, links, backups, plugin checkouts, or the ownership manifest.

To deploy interactively:

```sh
sh install/install.sh
```

Unmanaged destination files cause a confirmation prompt. For an unattended run, conflicts stop deployment:

```sh
sh install/install.sh --non-interactive
```

Only use backup-and-replace after reviewing the dry-run output:

```sh
sh install/install.sh --non-interactive --backup-and-replace
```

Backups and the ownership manifest are stored under `$XDG_STATE_HOME/dotfiles`, or `$HOME/.local/state/dotfiles` when XDG state is unset. Backups are never placed in Downloads.

The installer records links it creates so it can update a managed link when a platform overlay changes. It never removes links merely because a source file disappeared from the repository.

TPM is cloned from the official `tmux-plugins/tpm` repository into
`$XDG_CONFIG_HOME/tmux/plugins/tpm` (or `$HOME/.config/tmux/plugins/tpm`).
The installer leaves an existing working checkout alone and refuses to overwrite
an incomplete destination. Use `--skip-tpm` to skip this bootstrap stage.
