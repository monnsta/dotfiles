<div align="center">

<img src="assets/dotfiles-logo.png" alt="dotfiles logo" width="180">

# dotfiles

A portable, task-based setup for **Termux, Linux, macOS, FreeBSD, and OpenBSD**.

[![Installer CI](https://github.com/monnsta/dotfiles/actions/workflows/installer.yml/badge.svg?branch=main&style=flat-square)](https://github.com/monnsta/dotfiles/actions/workflows/installer.yml)
![Termux](https://img.shields.io/badge/Termux-supported-success?style=flat-square)
![Linux](https://img.shields.io/badge/Linux-supported-success?style=flat-square)
![macOS](https://img.shields.io/badge/macOS-supported-success?style=flat-square)
![FreeBSD](https://img.shields.io/badge/FreeBSD-supported-success?style=flat-square)
![OpenBSD](https://img.shields.io/badge/OpenBSD-supported-success?style=flat-square)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg?style=flat-square)](LICENSE)

</div>

It combines configuration deployment, package setup, and system-specific tasks behind a single POSIX shell command.

## Features

- **Task-based installer** — install a complete profile or choose individual tasks and their dependencies.
- **Installation profiles** — choose the default, minimal, slim, or super-slim setup, then add or skip tasks as needed.
- **Shared configuration with platform overrides** — deploy file-level symlinks while keeping platform-specific differences in separate overlays.
- **Careful file handling** — preview changes, back up conflicts before replacement, and remove only recognized managed artifacts.
- **Developer test runner** — run registered test suites and individual cases from the command line.
- **Optional setup tasks** — manage tools, the Android SDK, and the Concord checkout/build workflow through the same task system.

## Quick start

```sh
git clone https://github.com/monnsta/dotfiles.git
cd dotfiles

# Review the planned changes
./dotfiles install --dry-run

# Start with a lighter profile
./dotfiles install --profile minimal
```

The default profile installs every registered task, including the Android SDK and Concord. Use `--profile` to select a smaller setup, or `--task`, `--include`, and `--skip` to control exactly what gets installed.

After installation, the command is available globally as `dotfiles` through `~/.local/bin/dotfiles`. Fish adds that directory to PATH when its configuration is deployed.

## Commands

| Command | Purpose |
| --- | --- |
| `dotfiles install [OPTIONS] [TASK]` | Install the default profile or selected tasks. |
| `dotfiles remove [OPTIONS] [TASK]` | Remove managed artifacts for selected tasks. |
| `dotfiles list tasks` | Browse the task hierarchy. |
| `dotfiles list tests` | Browse registered test suites and cases. |
| `dotfiles help [TOPIC]` | Read command and topic documentation. |
| `dotfiles test [SUITE[.CASE]]` | Run the complete test suite or a selected suite/case. |

A few useful examples:

```sh
dotfiles install --profile slim
dotfiles install --profile minimal --include tools.android-sdk
dotfiles install tools.zellij
dotfiles install --task config.fish --skip config.fish.chroot
dotfiles install --rm config.fish.chroot
dotfiles remove tools.zellij
dotfiles list tasks --task config.fish
dotfiles test --quiet
```

Use `dotfiles help install`, `dotfiles help remove`, or `dotfiles help cleanup` for detailed options and behavior.

## Configuration layout

Configuration is organized into shared files and platform overlays:

- `config/` contains shared application configuration.
- `home/` contains shared files deployed relative to `$HOME`.
- `platform/PLATFORM/config/` and `platform/PLATFORM/home/` contain platform-specific overrides.

The installer resolves the XDG configuration directory, applies the selected platform overlay, and manages individual file symlinks. Existing unrelated files are not silently replaced. See the [configuration layout](docs/config-layout.md) for the full mapping and deployment rules.

## Personal Git projects

Personal checkouts can be managed separately from the repository in `~/.config/dotfiles/projects.tsv`. Each tab-separated entry defines a project name, Git URL, destination relative to `HOME`, and optional branch or tag.

List and install them with:

```sh
dotfiles list tasks --task projects
dotfiles install --task projects
```

Existing Git checkouts are left in place, and removing the projects task does not delete them. The [installer guide](install/README.md#personal-git-projects) documents the manifest format.

## Supported platforms and CI

The installer supports Termux (Android), Linux, macOS, FreeBSD, and OpenBSD. Native Windows is not supported; WSL follows the Linux path.

The [Installer CI workflow](https://github.com/monnsta/dotfiles/actions/workflows/installer.yml) runs ShellCheck, checks POSIX shell syntax, and runs the registered installer tests across all five platforms, including Termux in an Android emulator. It also verifies native platform detection; the BSD jobs check their package-manager identifiers. Documentation-only changes skip the platform workflow.

## Documentation

- [Installer guide](install/README.md) — commands, options, profiles, package setup, cleanup, and tests.
- [Configuration layout](docs/config-layout.md) — repository structure, path mapping, and deployment behavior.
- [Setup overview](docs/setup-plan.md) — supported platforms, installation behavior, dependency pins, and validation scope.
- [Changelog](CHANGELOG.md) — notable changes by release.
- [Release guide](docs/releasing.md) — versioning, release notes, and publishing steps.

## License

This project is licensed under the [MIT License](LICENSE).
