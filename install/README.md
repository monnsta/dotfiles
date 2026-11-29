# Installer

The public dotfiles command delegates setup to the task-oriented installer in install.sh and uses a recursive task tree declared in tasks/registry.tsv. Each row defines a task ID, parent, description, dependencies, handler, handler argument, and optional selection-mode and cleanup-handler fields. Dependency-only tasks are pulled in by their consumers instead of running as part of their parent group. Running a task runs its own action followed by its descendants. Dependencies are resolved automatically before the task that needs them. When a selected task is skipped, its declared cleanup handler removes task-owned artifacts where safe. Task behavior lives in separate action modules, so adding a config deployment or a catalog-backed tool does not require editing task-tree lookup functions.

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

The environment group checks the platform and package manager, creates the global dotfiles command symlink, and offers to set Fish as the login shell. The `tools.chroot` task installs Termux proot only when pulled in as a dependency of `config.fish.chroot`. Skip `config.fish.chroot` to avoid both the startup integration and its installation. Fish and tmux are package-install tasks under tools; the environment group depends on both so selecting it still prepares the shell and terminal tools. Logical tool IDs, executable names, platform support, and package names are mapped in data/package-catalog.tsv. Package-manager detection and command adapters live in lib/packages.sh.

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

The configuration tasks deploy individual file symlinks, platform overlays, conflict preflight, explicit backups, and a persistent ownership manifest. Each deployment reconciles the selected component against the repository: new files are linked, modified files are reflected automatically through their symlinks, and deleted or renamed files have their stale managed links removed. Deploying one component preserves ownership records for other components. Reconciliation removes only links that still match their recorded source; changed symlinks and replaced files are preserved. Use --dry-run to preview link creation, updates, and removals.

When a config task is skipped after a previous full install, the installer removes its previously managed links and task-owned data when safe. This includes the Fish chroot startup link, the TPM checkout, and the WordNet dictionary. Modified TPM checkouts and dictionary directories containing unrecognized files are preserved. Skipping a task does not uninstall system packages or reverse unrelated system changes.

To keep Termux chroot disabled:

```sh
dotfiles install --skip config.fish.chroot
```

Skipping `config.fish.chroot` also prevents a new proot installation during that run. It does not uninstall proot if it was already installed. Removing the startup link does not eject the shell that is currently running inside chroot; open a fresh Termux session to verify that startup now occurs outside chroot. Backups and the manifest live under $XDG_STATE_HOME/dotfiles, or $HOME/.local/state/dotfiles when XDG state is unset. Backups are never placed in Downloads.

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
    │       ├── environment.sh
    │       └── tools.sh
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
- task_install_chroot installs the Termux proot tool when required by the Fish chroot config.
- task_install_firefox installs the Firefox runtime required by Browsh.
- task_install_browsh prepares the relevant repository or Homebrew tap before installing Browsh.
- The config.sdcv.dictionary task downloads and installs dictionary data under the user's config directory; keep large or generated data out of Git.
- Add new tool tasks under the tools group, then make the related config task depend on its tool task.
- For tasks that create reversible user-level artifacts, declare a cleanup handler in the eighth registry column. The task runner invokes it when the task or an ancestor is skipped. Keep shared system packages installed; do not automatically uninstall tools that may be used elsewhere.
- task_deploy_config deploys a component directory from config/ or the selected platform overlay.
- task_install_tpm handles the tmux plugin-manager bootstrap.
- task_link_cli creates or refreshes the global dotfiles symlink.

Add a package catalog row for each supported platform and package-manager mapping. The catalog keeps the command used to detect an existing installation separate from the package name, which can differ. New package-manager adapters belong in lib/packages.sh.

Configuration component names are discovered from the repository directories, so adding config/nvim/ does not require changing a component allowlist.
