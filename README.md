# dotfiles

Portable configuration and setup tooling for Termux (Android) and generic Linux.

The repository contains a task-oriented setup CLI, individual configuration deployment tasks, installer fixture tests, setup documentation, and the Concord Termux compatibility patch. Configuration files are imported from the audited environment in separate, reviewable changes.

Start with:
- [Setup plan](docs/setup-plan.md)
- [Configuration layout](docs/config-layout.md)
- [Installer instructions](install/README.md)

List setup tasks with `sh install/install.sh --list`. Run all tasks with `sh install/install.sh`, a group with `--group config`, or one task with `--task config.fish`. The environment group prepares Fish and tmux before their configuration tasks run.
