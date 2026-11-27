# Installer

The setup CLI keeps its task-oriented installer in install.sh and uses a recursive task tree declared in tasks/registry.tsv. Each row defines a task ID, parent, description, dependencies, handler, and handler argument. Running a task runs its own action followed by its descendants. Dependencies are resolved automatically before the task that needs them. Task behavior lives in separate action modules, so adding a config deployment or a catalog-backed tool does not require editing task-tree lookup functions.

The repository-level dotfiles command is the public entry point for common workflows. It delegates to the installer, task listing, test suites, and global symlink action. The installer creates ~/.local/bin/dotfiles automatically through the environment.cli-link task. Fish adds ~/.local/bin to PATH when its configuration is deployed. Run dotfiles link to refresh the symlink after moving or recloning the repository.

The installer uses a small POSIX shell interface with colored task states, flat task headings, category labels, aligned descriptions, and a final summary. It reads the terminal width once and wraps only messages that exceed the available space, keeping continuation lines aligned without repeatedly probing the terminal or starting a formatter for every short message. No presentation package or extra runtime dependency is required. Color is enabled only for interactive terminals and can be disabled with NO_COLOR=1.

## Main command

```sh
dotfiles install
dotfiles install --dry-run
dotfiles list
dotfiles test
dotfiles test installer
dotfiles test runner
dotfiles test hierarchy
dotfiles test layout
dotfiles test cli
dotfiles link
dotfiles help
```

The command can also be run directly from a checkout with ./dotfiles before the global symlink has been created.

## Installer options

List the task tree:

```sh
sh install/install.sh --list
```

Run every root task:

```sh
sh install/install.sh
```

Run one task and its nested tasks, or skip a task subtree:

```sh
sh install/install.sh --task config
sh install/install.sh --task config.tmux
sh install/install.sh --task config.tmux --skip config.tmux.tpm
sh install/install.sh --task config.tmux.config
sh install/install.sh --task tools.neovim
sh install/install.sh --task tools.fish
sh install/install.sh --task tools.tmux
sh install/install.sh --task config.nvim
sh install/install.sh --task tools.kew
sh install/install.sh --task tools.ranger
sh install/install.sh --task tools.qalc
sh install/install.sh --task config.sdcv
sh install/install.sh --task environment.set-shell
```

Preview before making changes:

```sh
sh install/install.sh --dry-run
sh install/install.sh --task tools.firefox
sh install/install.sh --task tools.browsh
sh install/install.sh --task config.browsh
sh install/install.sh --task config.tmux --dry-run
```

The installer supports Termux, generic Linux, macOS, FreeBSD, and OpenBSD. Windows is not supported natively because the setup scripts require a POSIX shell and Unix symlinks; WSL is detected as Linux.

The environment group checks the platform and package manager, installs the Termux proot support when the configured startup requires termux-chroot, creates the global dotfiles command symlink, and offers to set Fish as the login shell. Fish and tmux are package-install tasks under tools; the environment group depends on both so selecting it still prepares the shell and terminal tools. Logical tool IDs, executable names, platform support, and package names are mapped in data/package-catalog.tsv. Package-manager detection and command adapters live in lib/packages.sh.

The SDCV setup task installs the WordNet StarDict dictionary into $XDG_CONFIG_HOME/sdcv/dic, defaulting to ~/.config/sdcv/dic. The dictionary is downloaded at install time and is never stored in this repository.

Supported package managers are:

- Termux: pkg
- Linux: apt, DNF, Pacman, Zypper, APK, XBPS, Gentoo Portage, and Linuxbrew as a fallback
- macOS: Homebrew or MacPorts
- FreeBSD: pkg
- OpenBSD: pkg_add

Package managers that require elevated access use root, sudo, or doas. Homebrew must run as the installing user. Package names can differ by distribution, so add explicit catalog rows when a package manager uses a different name.

Browsh setup installs Firefox first. On Termux, it enables the X11 repository for Firefox and the Termux User Repository for Browsh. On macOS, it adds the official Browsh Homebrew tap. Other platforms need Browsh installed using the upstream package or binary instructions before deploying its config. Firefox is available through the platform package catalog.

The tmux task has separate TPM and configuration children. TPM can be skipped independently with --skip config.tmux.tpm.

The configuration tasks deploy individual file symlinks, platform overlays, conflict preflight, explicit backups, and a persistent ownership manifest. Deploying one component preserves ownership records for other components. Backups and the manifest live under $XDG_STATE_HOME/dotfiles, or $HOME/.local/state/dotfiles when XDG state is unset. Backups are never placed in Downloads.

## Tests

Run every suite:

```sh
dotfiles test
```

Run an individual suite:

```sh
dotfiles test installer
dotfiles test runner
dotfiles test hierarchy
dotfiles test layout
dotfiles test cli
```

The underlying scripts can also be run directly:

```sh
sh install/tests/test-installer.sh
sh install/tests/test-task-runner.sh
sh install/tests/test-task-hierarchy.sh
sh install/tests/test-layout.sh
sh install/tests/test-cli.sh
```

## Directory layout

```text
dotfiles
├── dotfiles                    Public command-line entry point
└── install/
    ├── install.sh              Task-oriented installer
    ├── README.md               Installer usage and extension guide
    ├── actions/
    │   ├── deploy-config.sh
    │   ├── install-tpm.sh
    │   ├── install-sdcv-dictionary.sh
    │   └── link-cli.sh
    ├── data/
    │   └── package-catalog.tsv
    ├── lib/
    │   ├── packages.sh
    │   ├── task-runner.sh
    │   └── ui.sh
    ├── tasks/
    │   ├── registry.tsv
    │   ├── registry.sh
    │   └── handlers/
    │       ├── configuration.sh
    │       └── environment.sh
    └── tests/
        ├── test-cli.sh
        ├── test-installer.sh
        ├── test-layout.sh
        ├── test-task-hierarchy.sh
        ├── test-task-runner.sh
        └── test-ui.sh
```

The installer entry point handles command-line options and delegates task selection and execution to the task runner. Shared modules are kept in lib/, standalone operations in actions/, task metadata and handlers in tasks/, package data in data/, and test suites in tests/. Keep new files in the directory matching their responsibility rather than adding helper scripts directly under install/.

## Extending the installer

Add task metadata to tasks/registry.tsv rather than adding parallel task-ID, hierarchy, dependency, and description cases. Use an existing handler when possible:

- task_install_tool installs a logical tool using data/package-catalog.tsv.
- task_install_firefox installs the Firefox runtime required by Browsh.
- task_install_browsh prepares the relevant repository or Homebrew tap before installing Browsh.
- The config.sdcv.dictionary task downloads and installs dictionary data under the user's config directory; keep large or generated data out of Git.
- Add new tool tasks under the tools group, then make the related config task depend on its tool task.
- task_deploy_config deploys a component directory from config/ or the selected platform overlay.
- task_install_tpm handles the tmux plugin-manager bootstrap.
- task_link_cli creates or refreshes the global dotfiles symlink.

Add a package catalog row for each supported platform and package-manager mapping. The catalog keeps the command used to detect an existing installation separate from the package name, which can differ. New package-manager adapters belong in lib/packages.sh.

Configuration component names are discovered from the repository directories, so adding config/nvim/ does not require changing a component allowlist.
