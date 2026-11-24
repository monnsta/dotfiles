# dotfiles

Portable configuration and setup tooling for Termux (Android) and generic Linux.

The repository currently contains the file-level configuration installer, its fixture tests, setup documentation, and the Concord Termux compatibility patch. Configuration files are being imported from the audited environment in separate, reviewable changes.

Start with:
- [Setup plan](docs/setup-plan.md)
- [Configuration layout](docs/config-layout.md)
- [Installer instructions](install/README.md)

The installer deploys files already present under `config/`, `home/`, and the selected platform overlay. It does not currently install packages, migrate the Android SDK, or clone and build Concord.
