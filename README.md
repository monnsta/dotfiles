# dotfiles

Portable configuration and setup tooling for Termux (Android), Linux, macOS, FreeBSD, and OpenBSD.

The repository contains a task-oriented setup CLI, individual configuration deployment tasks, installer fixture tests, setup documentation, and the Concord Termux compatibility patch. Configuration files are imported from the audited environment in separate, reviewable changes.

Start with:
- [Setup plan](docs/setup-plan.md)
- [Configuration layout](docs/config-layout.md)
- [Installer instructions](install/README.md)

The main command is available from the repository root as ./dotfiles. The installer also creates a symlink at ~/.local/bin/dotfiles, so it can be run from any directory. Fish adds that directory to PATH when the Fish configuration is deployed.

```sh
./dotfiles install
dotfiles list
dotfiles test
dotfiles test runner
dotfiles link
dotfiles help
```

Use dotfiles install --dry-run to preview setup. The command delegates to the existing installer and test scripts, keeping their behavior in one place. dotfiles link creates or refreshes the global symlink; it refuses to overwrite unrelated files or symlinks.

The installer provides a terminal-aware interface with task progress, width-aware wrapping, aligned continuation lines, and a final summary, without adding a runtime dependency. Set NO_COLOR=1 to disable ANSI colors.
