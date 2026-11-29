# Installer

The public dotfiles command delegates setup to the task-oriented installer in install.sh and uses a recursive task tree declared in tasks/registry.tsv. Each row defines a task ID, parent, description, dependencies, handler, and handler argument. Running a task runs its own action followed by its descendants. Dependencies are resolved automatically before the task that needs them. Task behavior lives in separate action modules, so adding a config deployment or a catalog-backed tool does not require editing task-tree lookup functions.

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
dotfiles test framework
dotfiles test installer.main
dotfiles link
dotfiles help
```

For a fresh setup, clone the repository and run ./dotfiles install. The installer creates the global command symlink during setup.

## Installer options

List the task tree:

```sh
dotfiles list
```

Run every root task:

```sh
dotfiles install
```

Run one task and its nested tasks, or skip a task subtree:

```sh
dotfiles install --task config
dotfiles install --task config.tmux
dotfiles install --task config.tmux --skip config.tmux.tpm
dotfiles install --task config.tmux.config
dotfiles install --task tools.neovim
dotfiles install --task tools.fish
dotfiles install --task tools.tmux
dotfiles install --task config.nvim
dotfiles install --task tools.kew
dotfiles install --task tools.ranger
dotfiles install --task tools.qalc
dotfiles install --task config.sdcv
dotfiles install --task environment.set-shell
```

Preview before making changes:

```sh
dotfiles install --dry-run
dotfiles install --task tools.firefox
dotfiles install --task tools.browsh
dotfiles install --task config.browsh
dotfiles install --task config.tmux --dry-run
```

The installer supports Termux, generic Linux, macOS, FreeBSD, and OpenBSD. Windows is not supported natively because the setup scripts require a POSIX shell and Unix symlinks; WSL is detected as Linux.

The environment group checks the platform and package manager, installs the optional Termux proot support by default, creates the global dotfiles command symlink, and offers to set Fish as the login shell. The chroot install task and Fish startup integration are independently selectable, so skip both `environment.termux-chroot` and `config.fish.termux-chroot` to use Termux directly. Fish and tmux are package-install tasks under tools; the environment group depends on both so selecting it still prepares the shell and terminal tools. Logical tool IDs, executable names, platform support, and package names are mapped in data/package-catalog.tsv. Package-manager detection and command adapters live in lib/packages.sh.

The environment group checks the platform and package manager, creates the global dotfiles command symlink, and offers to set Fish as the login shell. Fish and tmux are package-install tasks under tools; the environment group depends on both so selecting it still prepares the shell and terminal tools. Logical tool IDs, executable names, platform support, and package names are mapped in data/package-catalog.tsv. Package-manager detection and command adapters live in lib/packages.sh.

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

The configuration tasks deploy individual file symlinks, platform overlays, conflict preflight, explicit backups, and a persistent ownership manifest. Deploying one component preserves ownership records for other components. When a config task is skipped, the installer removes links previously managed by that task if they still point to the recorded source. Changed symlinks and replaced files are preserved. This cleanup does not uninstall packages or reverse other task side effects. Use --dry-run to preview link removals.

To keep Termux chroot entirely disabled, skip both its environment installation and Fish startup integration:

```sh
dotfiles install --skip environment.termux-chroot --skip config.fish.termux-chroot
```

Skipping only config.fish.termux-chroot removes the startup link but does not prevent the separate environment.termux-chroot task from installing proot. Skipping environment.termux-chroot prevents a new installation during that run; it does not uninstall proot if it was already installed. Backups and the manifest live under $XDG_STATE_HOME/dotfiles, or $HOME/.local/state/dotfiles when XDG state is unset. Backups are never placed in Downloads.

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
dotfiles test framework
dotfiles test installer.main
```

The test runner discovers suites and cases from `tests/suites.tsv`. Each row contains a suite name, case name, script path, and description. Add another row and a shell script to expand an existing suite, or introduce a new suite without editing the runner. Run `dotfiles test installer` for every installer case or `dotfiles test installer.main` for one case. Each case runs independently, so later cases still execute after a failure. Output includes a per-suite PASS, FAIL, or SKIP result and elapsed time. Failed suites show the last 35 log lines and preserve the complete `sh -x` trace. The `tests/run.sh` runner also supports selecting one suite or one `SUITE.CASE`.

Show successful suite traces too:

```sh
DOTFILES_TEST_VERBOSE=1 dotfiles test
DOTFILES_TEST_SKIP=cli dotfiles test
```

Keep logs in a chosen directory:

```sh
TEST_LOG_DIR=/tmp/dotfiles-test-logs dotfiles test installer
```

GitHub Actions runs every registered suite.

The individual test scripts can also be run directly when debugging a suite:

```sh
sh install/tests/test-installer.sh
sh install/tests/test-task-runner.sh
sh install/tests/test-task-hierarchy.sh
sh install/tests/test-layout.sh
sh install/tests/test-cli.sh
sh install/tests/test-test-runner.sh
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
        ├── test-test-runner.sh
        ├── test-ui.sh
        ├── run.sh
        └── suites.tsv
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
