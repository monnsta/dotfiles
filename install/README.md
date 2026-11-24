# Installer

The first installer stage deploys repository configuration as individual symlinks. It does not install packages, migrate the Android SDK, or clone/build Concord yet.

From the repository root:

```sh
sh install/install.sh --dry-run
sh install/test-installer.sh
```

The dry run lists intended changes without creating destination directories, links, backups, or the ownership manifest.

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
