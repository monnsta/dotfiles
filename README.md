# dotfiles

[![Cross-platform CI](https://github.com/monnsta/dotfiles/actions/workflows/installer.yml/badge.svg?branch=main)](https://github.com/monnsta/dotfiles/actions/workflows/installer.yml)
![Linux](https://img.shields.io/badge/Linux-supported-success)
![macOS](https://img.shields.io/badge/macOS-supported-success)
![FreeBSD](https://img.shields.io/badge/FreeBSD-supported-success)
![OpenBSD](https://img.shields.io/badge/OpenBSD-supported-success)
![Termux](https://img.shields.io/badge/Termux%20(Android)-supported-success)

Portable configuration and setup tooling for Termux (Android), Linux, macOS, FreeBSD, and OpenBSD.

CI runs the registered installer test suite on Linux, macOS, FreeBSD, OpenBSD, and Termux in an Android emulator. Each host also verifies that the installer detects its native platform and package manager.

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

Setup creates `~/.local/bin/dotfiles`, making the command available from any directory. Fish adds that directory to PATH when its configuration is deployed.

The main commands are `install|i`, `remove|r`, `list|l`, `help|h`, and the developer `test|t` command:

```sh
dotfiles install --dry-run
dotfiles install --include tools.android-sdk
dotfiles install config.tmux
dotfiles install --rm config.fish.chroot
dotfiles remove config.fish.chroot
dotfiles list tasks
dotfiles list tests --show-cases
dotfiles help
dotfiles help install
dotfiles help cleanup
```

The `remove` command runs registered cleanup handlers without repeating installation or dependency checks. The `--rm` install option provides the same removal-only behavior. Both preserve changed symlinks, modified checkouts, custom dictionary data, and shared system packages.

Use `dotfiles install environment.cli-link` to refresh the global command symlink after moving or recloning the repository. There is no separate link command.

The installer provides a terminal-aware interface with task progress, width-aware wrapping, aligned continuation lines, and a final summary, without adding a runtime dependency. Set `NO_COLOR=1` to disable ANSI colors. Run `dotfiles test` to execute individually registered test cases, or `dotfiles test --quiet` for compact colored progress dots.


## Personal Git projects

Keep your project list outside this repository in
`~/.config/dotfiles/projects.tsv`. Each tab-separated row defines a project
name, Git URL, destination relative to `HOME`, and branch or tag (use `-`
for the repository default). The installer exposes each entry as
`projects.NAME` beneath the `projects` task root.

Run `dotfiles list tasks --task projects` to browse the tree and
`dotfiles install --task projects` to clone missing checkouts. Existing
Git checkouts are left alone, and removing the task never deletes projects.
See [the installer guide](install/README.md#personal-git-projects) for the
manifest format and safety behavior.
