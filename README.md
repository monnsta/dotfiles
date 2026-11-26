# dotfiles

Portable configuration and setup tooling for Termux (Android), Linux, macOS, FreeBSD, and OpenBSD.

The repository contains a task-oriented setup CLI, individual configuration deployment tasks, installer fixture tests, setup documentation, and the Concord Termux compatibility patch. Configuration files are imported from the audited environment in separate, reviewable changes.

Start with:
- [Setup plan](docs/setup-plan.md)
- [Configuration layout](docs/config-layout.md)
- [Installer instructions](install/README.md)

The installer provides a terminal-aware interface with task progress, width-aware wrapping, aligned continuation lines, and a final summary, without adding a runtime dependency. Set `NO_COLOR=1` to disable ANSI colors.

List setup tasks with `sh install/install.sh --list`. Run all root tasks with `sh install/install.sh`, or run a task and its descendants with `--task config`. Nested tasks can be skipped independently with `--skip`, such as `--task config.tmux --skip config.tmux.tpm`.
