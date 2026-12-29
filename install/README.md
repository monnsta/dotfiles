# Installer

The public `dotfiles` command manages task installation, removal, task listings, documentation, and registered tests. Task IDs and their hierarchy are declared in `tasks/registry.tsv`; test suites and cases are declared in `tests/suites.tsv`.

The installer is POSIX shell and supports Termux, Linux, macOS, FreeBSD, and OpenBSD. Windows is not supported natively; WSL is detected as Linux.

## Commands

The main help lists every command and documentation topic:

```sh
dotfiles help
dotfiles install
dotfiles remove
dotfiles list
```

Command aliases use one short form: `install|i`, `remove|r`, `list|l`, `help|h`, and the developer command `test|t`. List subcommands use `tasks|t` and `tests|ts`.

Show documentation through the single help command. It accepts a command, a command section, or a topic:

```sh
dotfiles help install
dotfiles help remove
dotfiles help list
dotfiles help list tasks
dotfiles help list tests
dotfiles help cleanup
dotfiles help backup
dotfiles help chroot
```

The main `dotfiles help` output lists all commands, list subcommands, and documentation topics. List accepts `tasks|t` and `tests|ts`, so `dotfiles l t config` lists the `config` task subtree. Documentation topics are `tasks`, `tests`, `cleanup`, `backup`, `chroot`, `configuration|config`, and `packages`.

Install or refresh the global `dotfiles` command symlink with `dotfiles install environment.cli-link`.

## Install

```sh
dotfiles install [OPTIONS] [TASK]
```

Installation uses the `default` profile when no profile or individual task is specified. The default profile installs every registered task, including the Android SDK. Use `-p` / `--profile` to choose a lighter preset, including `super-slim` for a fast Termux bootstrap with only the familiar shell and terminal setup. A positional task ID is equivalent to `--task`; explicit task selection runs that task tree instead of the default profile. Profiles can be combined with `--task`, `--include`, and `--skip`; explicit skips take precedence.

| Option | Meaning |
| --- | --- |
| `--task` / `-t ID` | Install a task and its descendants. Repeatable. |
| `--include` / `-i ID` | Add any task to the selected profile. Repeatable. |
| `--profile` / `-p NAME` | Select an installation profile. Defaults to `default`. |
| `--skip` / `-s ID` | Skip a task and its descendants. Repeatable. |
| `--all` / `-a` | Install every root task (the default). |
| `--platform NAME` | Force `termux`, `linux`, `macos`, `freebsd`, or `openbsd`. |
| `--backup` / `-b [y\|n]` | Back up unmanaged conflicts before replacing them. Supplying the option without a value means yes. |
| `--dry-run` / `-d` | Preview without changing files. |
| `--non-interactive` / `-n` | Never prompt; fail on conflicts unless backup replacement is enabled. |
| `--rm` / `-r ID` | Remove that task's managed artifacts without running installation or dependency checks. |

Examples:

```sh
dotfiles install
dotfiles install --dry-run
dotfiles install -p minimal
dotfiles install -p super-slim
dotfiles install -p minimal --skip config.fish.chroot
dotfiles install tools.zellij
dotfiles install tools.zellij
dotfiles install -p slim -i tools.android-sdk
dotfiles install -t tools.neovim --platform termux
dotfiles install --skip config.fish.chroot
dotfiles install --rm config.fish.chroot
dotfiles install environment.cli-link
dotfiles install --backup y
```

Selecting a parent includes its regular descendants. Dependency-only tasks are skipped during parent expansion and are added automatically when required. `--include` adds any task to the chosen profile, including tasks that profile excludes. `--skip` takes precedence over profile selections, explicit tasks, and includes. Profiles and their excluded task IDs are declared in `install/data/profiles.tsv`; use `dotfiles list profiles` to browse them. The `super-slim` profile selects the `environment`, Fish, Zellij package, Termux settings, and a small set of command-line tools used directly by the Fish setup. It installs Fish, Zellij, lsd, less, Lynx, fzf for the configured Fish plugin, Termux:API CLI support, chroot startup integration, the familiar configurations, and the pinned Termux font; it leaves out project checkouts, editors, language runtimes, and larger optional tools. Use `--include` to add anything else.

`--rm` is a removal-only shortcut. For example, `dotfiles install --rm config.fish.chroot` invokes the cleanup handler for that task and returns without running the installer.

## Termux:API

The `tools.termux-api` task installs the `termux-api` package on Termux. Fish setup depends on this task so the command-line utilities are present before the Fish configuration is deployed. The task is a no-op on other platforms.

The Android companion app is separate from the command-line package. Install **Termux:API** from the same distribution source as Termux so their signatures match. The task checks for the companion app and warns when it is missing; it does not install Android APKs.

## Android SDK

The Android SDK is included in the default profile. The minimal and slim profiles exclude it because it downloads several large packages. Add it to either profile with:

```sh
dotfiles install -p slim -i tools.android-sdk
dotfiles install -p minimal -i tools.android-sdk --dry-run
```

The task installs a fresh SDK at `$HOME/.local/share/android-sdk` on every supported host. It does not inspect, copy, migrate, or modify an existing SDK, and it does not change `ANDROID_HOME`, `ANDROID_SDK_ROOT`, `PATH`, or shell configuration. The SDK is deliberately separate from the Termux prefix and from visible top-level home directories.

On Linux x86_64 and macOS Intel/Apple Silicon, the task downloads the official Android CLI and installs command-line tools, platform-tools, Android platforms 33/35/36, Build Tools 34/35/36, and NDK 27.0.12077973.

On Termux ARM64, the task assembles the normal SDK directory layout using Android's Java-based command-line tools and Termux's native tools. It installs platform-tools, Build Tools 37.0.0, and Android platforms 33/35/36. ARM64 `adb` and `fastboot` are placed under `platform-tools/`; ARM64 `aapt`, `aapt2`, `aidl`, `zipalign`, and the Java-based `apksigner` and `d8` tools are placed under `build-tools/37.0.0/`. The native tools are supplied by Termux packages, while the Java tools use the matching Build Tools JAR files.

Gradle on Termux needs an ARM64 AAPT2 executable instead of the Linux binary downloaded from Google's Maven repository. The installer adds a clearly marked `android.aapt2FromMavenOverride` entry to `~/.gradle/gradle.properties`, pointing to the Termux-native AAPT2 link inside the SDK. Existing Gradle settings are preserved. A conflicting override is never overwritten.

The Termux setup does not install the Google NDK. It supports standard Java/Kotlin Android application builds; projects that compile native C/C++ code through the NDK or `externalNativeBuild` need a separate native toolchain setup. It does not change `ANDROID_HOME`, `ANDROID_SDK_ROOT`, `PATH`, or shell configuration. The existing SDK remains untouched. The command-line tools archive is verified against its published SHA-256 checksum before extraction.

License acceptance is interactive. The task rejects `--non-interactive` rather than automatically accepting Android SDK licenses. FreeBSD, OpenBSD, Linux ARM64, and other unsupported host architectures are rejected before the SDK directory is created.

To build a Gradle project using the new Termux SDK without changing shell configuration, run this from the project directory:

```sh
ANDROID_HOME="$HOME/.local/share/android-sdk" ANDROID_SDK_ROOT="$HOME/.local/share/android-sdk" ./gradlew assembleDebug
```

If the project has a `local.properties` file that sets `sdk.dir`, update it to the same new SDK path for that project. The Gradle AAPT2 compatibility setting is installed automatically.

On Linux and macOS, use the installed CLI with an explicit SDK path:

```sh
"$HOME/.local/share/android-sdk/bin/android" "--sdk=$HOME/.local/share/android-sdk" sdk list
```

On Termux, list the installed packages with:

```sh
"$HOME/.local/share/android-sdk/cmdline-tools/latest/bin/sdkmanager" --sdk_root="$HOME/.local/share/android-sdk" --list
```

The SDK tools are not added to `PATH`; existing Android environment variables remain unchanged until you decide to switch.

Remove the SDK with `dotfiles remove tools.android-sdk`. Use `--backup y` to move the whole managed SDK into the dotfiles backup directory instead of deleting it. Cleanup removes only the installer-managed Gradle AAPT2 block and preserves other Gradle settings. It only acts when the SDK directory contains its dotfiles ownership marker. Removing the task without a backup also removes SDK packages manually added to that managed directory after installation.

## Remove

```sh
dotfiles remove|r [OPTIONS] [TASK]
```

Removal runs only the cleanup handlers declared by selected tasks. It does not perform preflight checks, resolve installation dependencies, invoke package managers, or run setup actions. With no task selection, it removes every registered managed artifact. A positional task ID is equivalent to `--task`.

| Option | Meaning |
| --- | --- |
| `--task` / `-t ID` | Remove managed artifacts for a task and its descendants. Repeatable. |
| `--all` / `-a` | Remove every registered managed artifact (the default). |
| `--dry-run` / `-d` | Preview removal without changing files. |
| `--non-interactive` / `-n` | Do not ask for confirmation. |
| `--backup` / `-b [y\|n]` | Move recognized artifacts into the state backup directory instead of deleting them. Default: no backup. |
| `--platform NAME` | Force the platform used for platform-specific cleanup. |

Examples:

```sh
dotfiles remove config.fish.chroot
dotfiles remove -t config.sdcv.dictionary -b y
dotfiles remove --all --dry-run
dotfiles r -t config.fish -n
```

Removing a parent processes its cleanup-enabled descendants. Tasks without cleanup handlers have no removable managed artifacts. The command does not uninstall shared system packages such as Fish, Zellij, Firefox, or proot. In a non-interactive shell, removal is rejected unless `--non-interactive` is explicitly supplied; `--dry-run` never prompts.

Cleanup handlers verify ownership before removing data. Changed symlinks, replaced files, WordNet directories containing unrecognized files are preserved. With `--backup y`, recognized managed symlinks and WordNet data are moved into the backup directory instead.

## List

Task listing defaults to the complete hierarchy. The `tasks|t` and `tests|ts` subcommand aliases are available, for example `dotfiles l t config` or `dotfiles l ts`:

```sh
dotfiles list
dotfiles list tasks
dotfiles list tasks --task tools.zellij
dotfiles list tasks --task tools.zellij --depth 0
dotfiles list tasks -t config.fish -d 0
```

`--depth 0` shows only the selected task. Increasing the depth reveals more descendants. Use `--all` / `-a` to show the full hierarchy.

List registered test suites and cases:

```sh
dotfiles list tests
dotfiles list tests --show-cases y
dotfiles list tests --test installer
dotfiles list tests --test installer.deployment --show-cases
```

Test cases are hidden by default. `--show-cases` / `-s` displays each suite together with its case IDs; pass `n` to hide them again. `--all` / `-a` restores the full list.

## Tests

Running tests remains available as a developer command:

```sh
dotfiles test
dotfiles test installer
dotfiles test runner
dotfiles test hierarchy
dotfiles test layout
dotfiles test cli
dotfiles test framework
dotfiles test installer.deployment
dotfiles test runner.registry-invariants
dotfiles test framework.assertion-library
dotfiles test framework.quiet-output
dotfiles test --quiet
```

The test runner discovers suites and cases from `tests/suites.tsv`. Each row contains a suite name, case ID, script path, and description. Keep related rows together and give every case a behavior-specific ID. Add a focused shell script and one registry row to extend a suite; do not add a generic `main` case. Shared assertions and fixture helpers live in `tests/lib/`. Each case runs independently, so later cases still run after a failure. Output includes individually named PASS, FAIL, or SKIP cases and elapsed time. Failed cases include their execution trace and retain complete logs. Use `dotfiles test --quiet` or `dotfiles test -q` for one green dot per passing case and one red dot per failing case, followed by failure diagnostics and the normal summary. `--verbose|-v` includes successful case output. A case is SKIP only when its suite is explicitly excluded with `DOTFILES_TEST_SKIP`; this is a manual suite exclusion, not an operating-system condition. Selecting one case does not mark unrelated cases as skipped.

### Writing a test case

Keep each case independent. It must create its own temporary fixture, clean it up on every exit path, and avoid relying on files created by another case. Use mocks and temporary `HOME`, `PATH`, and XDG directories instead of changing the real environment.

A typical case starts like this:

```sh
#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
. "$script_dir/lib/assertions.sh"
. "$script_dir/lib/fixtures.sh"
. "$script_dir/lib/commands.sh" # Only when a test needs captured command output.
tmp=$(test_fixture_create)
trap 'test_fixture_cleanup "$tmp"' EXIT HUP INT TERM

test_assert_equal expected "$actual" 'description'
test_assert_contains "$tmp/output" 'expected text'
```

The test libraries have separate responsibilities: `assertions.sh` provides `test_fail`, `test_assert`, `test_assert_equal`, `test_assert_contains`, `test_assert_not_contains`, `test_assert_file`, `test_assert_directory`, `test_assert_symlink`, `test_assert_nonempty`, `test_assert_success`, and `test_assert_failure`; `fixtures.sh` provides `test_fixture_create` and `test_fixture_cleanup`; `commands.sh` provides `test_run` to capture a command's output. Assertion and command helpers use subshell scope so their temporary variables do not overwrite variables in the test.

Register the case in `tests/suites.tsv` with four tab-separated fields: suite, specific case ID, script path, and description. Use a behavior name such as `registry-invariants` or `quiet-output`; `main` is intentionally rejected. Run a new case directly with `dotfiles test SUITE.CASE` before running the complete suite.
Show successful suite traces or skip selected suites:

```sh
dotfiles test --verbose
DOTFILES_TEST_VERBOSE=1 dotfiles test
dotfiles test --verbose runner.registry-invariants
DOTFILES_TEST_SKIP=cli dotfiles test

dotfiles test --quiet runner
TEST_LOG_DIR=/tmp/dotfiles-test-logs dotfiles test installer
```

Run an individual test script directly when debugging:

```sh
sh install/tests/test-installer.sh
sh install/tests/test-task-runner.sh
sh install/tests/test-task-hierarchy.sh
sh install/tests/test-termux-font.sh
sh install/tests/test-android-sdk-installer.sh
sh install/tests/test-layout.sh
sh install/tests/test-cli.sh
sh install/tests/test-test-runner.sh
```

## Task model and package setup

Each task row defines an ID, parent, description, dependencies, handler, handler argument, optional selection mode, and optional cleanup handler. Dependency-only tasks are pulled in by their consumers rather than running as part of their parent group. Task behavior lives in handler and action modules; the registry owns task hierarchy and cleanup declarations.

The `environment` group checks the platform and package manager, creates the global command symlink, and offers to set Fish as the login shell. Fish and Zellij are package tasks under `tools`; the environment group depends on both. The default profile also deploys the managed Zellij configuration and installs the pinned zjstatus v0.25.0 status plugin. The Termux `tools.chroot` task installs proot only when pulled in by `config.fish.chroot`.

### Zellij interface

The managed default layout keeps both status rows:

- The top row shows the focused pane's working directory on the left, with clickable Sessions and F1 Help controls on the right.
- Sessions opens Zellij's native session manager, which lists and switches between running sessions.
- The bottom row uses Zellij's native compact bar for mode hints, tabs, tab switching, double-click tab rename, and built-in session controls.
- F1 and the clickable Help control open the searchable vertical fzf mode picker in a compact floating pane at the bottom right. The list scrolls when needed; Enter or double-click switches to the selected mode, and Escape closes it.
- Both rows and the help menu use the Termux palette. Git branch information and the redundant cwd label are omitted.
- On first launch, approve zjstatus's Zellij permissions for application state and configured shell commands.

The zjstatus v0.25.0 WASM plugin is installed to `~/.local/share/zellij/plugins/zjstatus.wasm` and verified against its pinned SHA-256 checksum. The F1 menu uses the `fzf` package task.

The Termux chroot startup integration is the `config.fish.chroot` task. Skip it during installation or remove it later:

```sh
dotfiles install --skip config.fish.chroot
dotfiles remove config.fish.chroot
```

Neither command uninstalls proot if it is already installed. Removing the startup link does not eject a shell already running inside chroot; open a fresh Termux session to verify startup outside chroot.

Logical tool IDs, executable names, platform support, and package arguments are mapped in `data/package-catalog.tsv`. The fifth column is a comma-separated argument list, so spaces inside an individual argument are preserved. Package-manager detection and command adapters live in `lib/packages.sh`. Supported managers are:

- Termux: `pkg`
- Linux: apt, DNF, Pacman, Zypper, APK, XBPS, Gentoo Portage, and Linuxbrew as a fallback
- macOS: Homebrew or MacPorts
- FreeBSD: `pkg`
- OpenBSD: `pkg_add`

Package managers requiring elevated access use root, sudo, or doas. Homebrew must run as the installing user.

Concord uses a checksum-verified v2.7.0 prebuilt on supported Linux and macOS architectures. Termux has no compatible prebuilt, so an interactive installation asks before installing build dependencies and compiling from source. In non-interactive mode, the source build is skipped unless `DOTFILES_CONCORD_BUILD_FROM_SOURCE=1` is explicitly set.

Browsh setup installs Firefox first. On Termux, it enables the X11 repository for Firefox and the Termux User Repository for Browsh. On macOS, it adds the official Browsh Homebrew tap. Other platforms need Browsh installed using the upstream package or binary instructions before deploying its config. The HTTP server listens on loopback and is not exposed to other network interfaces.

Fish bootstraps Fisher from a pinned Git commit. Every entry in `config/fish/fish_plugins` is pinned to a full commit ID, so a fresh installation reproduces the same plugin revisions. Update these pins deliberately and review the resulting configuration before merging.

The SDCV setup task installs the WordNet StarDict dictionary into `$XDG_CONFIG_HOME/sdcv/dic`, defaulting to `~/.config/sdcv/dic`. The archive is downloaded from a pinned upstream commit and verified against that exact Git blob ID before extraction. Set `DOTFILES_SDCV_DICTIONARY_URL` to a mirror of the identical archive when needed; different archive bytes are rejected. The dictionary is never stored in this repository.

On Termux, `config.termux.font` downloads JetBrainsMono Nerd Font Regular v3.5.1 and its SIL Open Font License 1.1 text from the pinned Nerd Fonts source. Both files are verified against their Git object hashes before installation. The font is installed at `~/.termux/font.ttf`; an existing different font is preserved unless `--backup y` is supplied. Removing the task deletes only files recorded as managed and still matching the pinned content hashes.

## Configuration management and backups

Configuration tasks deploy individual file symlinks, platform overlays, conflict preflight, explicit backups, and a persistent ownership manifest. Links use relative targets so they resolve from native Termux and the optional chroot. Each deployment reconciles the selected component against the repository: new files are linked, edits are reflected through symlinks, and deleted or renamed files have stale managed links removed. Deploying one component preserves ownership records for other components.

The manifest records ownership under `$XDG_STATE_HOME/dotfiles`, defaulting to `~/.local/state/dotfiles`. Backups are stored under `$XDG_STATE_HOME/dotfiles/backups`. The installer never cleans Downloads. Configuration conflicts are preserved unless replacement is approved or backup replacement is enabled.

WordNet cleanup preserves directories containing custom files. Skipping or removing a task does not uninstall system packages or reverse unrelated system changes.

## Repository layout

```text
dotfiles
├── dotfiles
└── install/
    ├── install.sh
    ├── README.md
    ├── actions/
    ├── data/
    ├── lib/
    │   ├── backup.sh
    │   ├── packages.sh
    │   ├── task-runner.sh
    │   └── ui.sh
    ├── tasks/
    │   ├── registry.tsv
    │   ├── registry.sh
    │   └── handlers/
    └── tests/
        ├── suites.tsv
        ├── run.sh
        ├── lib/
        │   ├── assertions.sh
        │   ├── commands.sh
        │   └── fixtures.sh
        └── test-*.sh
```

The installer entry point handles command-line options and delegates task selection and execution to the task runner. Shared modules live in `lib/`, standalone operations in `actions/`, task metadata and handlers in `tasks/`, package data in `data/`, and test suites in `tests/`.

## Extending the installer

Add task metadata to `tasks/registry.tsv` and use an existing handler when possible:

- `task_install_tool` installs a logical tool using `data/package-catalog.tsv`.
- `task_install_chroot` installs Termux proot when required by the Fish chroot config.
- `task_install_firefox` installs the Firefox runtime required by Browsh.
- `task_install_browsh` prepares the relevant repository or Homebrew tap before installing Browsh.
- `task_deploy_config` deploys a component directory from `config/` or the selected platform overlay.
- Zellij uses two managed status bars, a vertical F1 mode chooser, and the Termux color palette.
- `task_install_termux_font` installs the pinned Termux Nerd Font and its license.
- `task_install_android_sdk` installs the Android SDK into a separate, ownership-marked directory.
- `task_link_cli` creates or refreshes the global dotfiles symlink.
- `task_clone_project` clones one configured Git project without modifying existing checkouts.

For tasks that create reversible user-level artifacts, declare a cleanup handler in the eighth registry column. The remove command and install's `--rm` mode invoke only those handlers. Keep shared system packages installed; do not automatically uninstall tools that may be used elsewhere.

Add a package catalog row for each supported platform and package-manager mapping. The catalog keeps the command used to detect an existing installation separate from the package name, which can differ. New package-manager adapters belong in `lib/packages.sh`.


## Personal Git projects

The `projects` task tree reads a private manifest from
`$XDG_CONFIG_HOME/dotfiles/projects.tsv`, or
`~/.config/dotfiles/projects.tsv` when `XDG_CONFIG_HOME` is unset.
Set `DOTFILES_PROJECTS_FILE` to use another path.

Each non-comment row contains four tab-separated fields:

```tsv
# name	repository URL	destination relative to HOME	branch, tag, or -
my-tool	https://github.com/example/my-tool.git	Projects/my-tool	main
another	git@github.com:example/another.git	Projects/other	-
```

Project names become task IDs beneath the `projects` root, such as
`projects.my-tool`. Names may contain letters, numbers, underscores, and
hyphens. Destinations must be relative to `HOME` and cannot traverse outside
it. Use `-` to clone the repository's default branch.

Run `dotfiles list tasks --task projects` to see configured projects and
`dotfiles install --task projects` to clone them all. Selecting an individual
child installs only that project. The default, minimal, and slim profiles
include the projects root, so configured projects are cloned during ordinary
installation unless skipped.

Existing Git checkouts are left untouched. The task does not pull, reset, or
overwrite them, including when they contain local changes. Existing
non-checkout destinations and symlink destinations are rejected. Removing the
`projects` task never deletes project directories.

The project task tests can be run with:

```sh
sh install/tests/test-projects.sh
```
