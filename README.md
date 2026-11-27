# dotfiles

Portable configuration and setup tooling for Termux (Android), Linux, macOS, FreeBSD, and OpenBSD.

The repository contains a task-oriented setup CLI, individual configuration deployment tasks, installer fixture tests, setup documentation, and the Concord Termux compatibility patch. Configuration files are imported from the audited environment in separate, reviewable changes.

Start with:
- [Setup plan](docs/setup-plan.md)
- [Configuration layout](docs/config-layout.md)
- [Installer instructions](install/README.md)

Clone the repository and run the root command to start setup:

```sh
git clone https://github.com/monnsta/dotfiles.git
cd dotfiles
./dotfiles install
```

Setup creates ~/.local/bin/dotfiles, making the command available from any directory. Fish adds that directory to PATH when its configuration is deployed.

```sh
dotfiles install --dry-run
dotfiles list
dotfiles test
dotfiles test --help
dotfiles link
dotfiles help
```

The root dotfiles command is the public entry point for setup, task listing, tests, and global linking. It delegates to the implementation scripts under install/. Run dotfiles link to refresh the global symlink after moving or recloning the repository; it refuses to overwrite unrelated files or symlinks.

The installer provides a terminal-aware interface with task progress, width-aware wrapping, aligned continuation lines, and a final summary, without adding a runtime dependency. Set NO_COLOR=1 to disable ANSI colors.
