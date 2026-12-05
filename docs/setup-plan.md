# Setup plan

Status: Fish, Neovim, tmux, Browsh, Kew, Qalculate, GitHub CLI, Termux properties/colors, the pinned Termux font installer, and Concord configuration/build automation are merged. Concord's Termux build and installation were validated on device in PR #48. Remaining utility coverage, live deployment validation, and generic Linux validation are also pending.

This document records decisions made during the Termux and dotfiles audit. It is a working plan; implementation and test status must remain distinct from inspection status.

## Goals

- Keep one private repository for reusable configuration and setup tooling.
- Support Termux on Android, generic Linux, macOS, FreeBSD, and OpenBSD. Treat WSL as Linux; native Windows is outside the POSIX-shell installer scope.
- Keep shared behavior in a common configuration layer and platform-specific behavior in overlays.
- Make a fresh setup install selected tools by default while allowing every package and sensible setup stage to be skipped.
- Preserve existing user data and configuration. Back up files before replacing or linking them.
- Keep the current Termux setup working while the new layout is tested.

## Confirmed scope

Configurations selected for the repository:

- Fish
- Neovim
- tmux
- Browsh
- Concord
- Selected utility configs: Kew, Qalculate, and GitHub CLI

Aichat and its config are excluded. Other intentionally excluded application configs include Glow, htop, lftp, mpv, Neofetch, rclone, sdcv, Endcord, Ranger's default-heavy config, and lazygit's empty config. Installing a utility does not automatically mean tracking its config.

Never track user data, generated state, caches, or credentials. This includes Fish universal variables, GitHub authentication data, Browsh's Firefox profile, browsing history, cache, and session state, Kew's library database and runtime state, Concord logs, downloaded dictionaries, and Termux authentication files.

## Configuration architecture

The detailed directory tree, path mapping, overlay precedence, symlink deployment rules, conflict handling, and application placement are defined in [Configuration layout and deployment](config-layout.md).

The core rules are:

- `config/` maps into `$XDG_CONFIG_HOME`, falling back to `$HOME/.config`.
- `home/` maps relative to `$HOME`.
- `platform/{termux,linux,macos,freebsd,openbsd}/{config,home}/` are overlays on the shared trees.
- A platform file replaces a shared file only when both have the same relative destination. Otherwise, shared and platform-specific files coexist.
- Deploy individual files as symlinks. Do not symlink or replace the entire `.config` directory.
- Back up and confirm before replacing an existing unmanaged destination. Never silently overwrite user files.
- Never delete files merely because they are absent from the repository.

## Platform behavior

### Termux

- Keep normal Termux operation available without proot or chroot. The chroot startup integration remains enabled by default, with separate install and Fish deployment tasks that can both be skipped.
- Keep Termux:API integrations, Android clipboard commands, notification behavior, and Termux properties in the Termux overlay. Android SDK installation is part of the default profile and excluded from minimal and slim profiles; it does not modify shell environment settings.
- Keep `.termux/termux.properties` and `.termux/colors.properties` under `platform/termux/home/.termux/`; deploy them through the scoped home-config task.
- Keep the shared `.hushlogin` marker at `home/.hushlogin`; it is deployed alongside home files and is not Termux-specific.
- Install JetBrainsMono Nerd Font Regular from the pinned Nerd Fonts v3.5.1 source at `~/.termux/font.ttf`; verify the font and SIL Open Font License 1.1 files against their pinned Git object hashes. Keep the font binary out of the repository.
- The tracked `allow-external-apps=true` setting reflects the user's explicit choice. This permits external apps to run Termux commands, so preserve it intentionally and treat changes to it as security-sensitive.

### Generic Linux

- Do not hardcode a distro or package manager.
- Detect apt, DNF, Pacman, Zypper, APK, XBPS, Portage, and Linuxbrew as a fallback.
- Map package names per package manager when they differ.
- Keep Linux clipboard and default-shell behavior separate from Termux-specific commands.

### macOS

- Detect Darwin as `macos`.
- Support Homebrew and MacPorts for catalog-backed tools.
- Run Homebrew as the installing user; use elevated privileges only for MacPorts when required.

### FreeBSD and OpenBSD

- Detect the operating systems separately so their configuration overlays and package mappings can be selected.
- Use FreeBSD `pkg` and OpenBSD `pkg_add`.
- Use root, `sudo`, or `doas` only for package operations that require elevation.
- Keep platform-specific configuration in overlays only when a real incompatibility needs one.

## Application decisions

### Fish

- Shared portable startup, aliases, functions, plugin declarations, prompt, and common snippets live under `config/fish/`.
- Termux:API notifications and clipboard integration live under `platform/termux/config/fish/`. Android SDK setup is included in the default profile and excluded from minimal and slim profiles; it does not change shell environment settings.
- Use distinct filenames for additive `conf.d` snippets. Use same-path overrides only when a complete replacement is necessary.
- Track `fish_plugins`, not Fisher-generated runtime files or `fish_variables`.
- Keep existing working key bindings and prompt behavior unless portability testing reveals an issue.

### Neovim

- Start a clean configuration in this repository; do not import the old repository's Git history.
- Keep the existing configuration intact until the replacement has been tested.
- The Lua files and metadata/lock files have been audited. No explicit Android paths or Termux-specific references were found.
- Keep Neovim shared unless a real platform incompatibility is discovered.
- Install language-server executables separately from the plugin bootstrap. Current configured servers include Pyright, clangd, TypeScript (`ts_ls`), CSS, and Java (JDTLS).

### tmux

- Primary config: `~/.config/tmux/tmux.conf`.
- TPM and its plugins: `~/.config/tmux/plugins/`. The installer bootstraps TPM from its official Git repository when deploying the tmux config.
- Keep TPM available for future plugins; do not deploy tmux-yank or the unused Catppuccin checkouts.
- The shared config conditionally sources `platform.conf` from the same config directory. Termux supplies its Fish path and built-in clipboard integration; Linux can supply its own platform behavior.
- Preserve existing window, pane, status bar, and navigation preferences.

### Browsh

- Store the shared config at `config/browsh/config.toml`, deployed to `${XDG_CONFIG_HOME:-$HOME/.config}/browsh/config.toml`.
- Keep Browsh's Firefox profile, browsing history, cache, and session state outside the repository.
- Browsh requires Firefox and a terminal with true-colour support; verify the Termux executable paths and package mapping during implementation.
- The current Termux setup has Browsh 1.8.3 and Firefox available on `PATH`; its config uses `path = "firefox"` and the `browsh-default` profile.
- The imported config retains `bind = "0.0.0.0"` for the HTTP server on port `4333`, which listens on all interfaces. Review whether this should be changed to loopback before live deployment.
- The reviewed preferences are tracked in the repository. Firefox profile contents, history, cache, and session state remain excluded.

### Concord

- The reviewed user config is tracked at `config/concord/config.toml`; it contains no secrets. The configuration and build/install automation were merged in PR #48 and validated on the Termux device.
- Never track logs or authentication state.
- Generate `patches/concord/termux.patch` from the actual modified source checkout. Do not reconstruct it manually or maintain a fork.
- The patch changes `Cargo.toml`, `src/tui/clipboard.rs`, `src/discord/voice/capture/encoder.rs`, and `src/discord/voice/system_audio.rs` for Android dependency selection, Termux clipboard support, and platform-specific compilation.
- The patch was captured from the actual working-tree diff and confirmed byte-for-byte against it.
- It passed reverse-apply and whitespace checks, then applied cleanly to an untouched `v2.7.0` worktree, changing only the intended two files.
- The Termux source build, installer flow, and binary installation were validated on device before PR #48 was merged.
- Ask for the checkout destination; `tools.concord` defaults to `~/Projects/concord` and supports a fresh clone or an existing clean `v2.7.0` checkout.
- Apply/build on Termux only. Generic Linux skips the source build and leaves upstream sources untouched.
- Refuse unexpected remotes, other revisions, staged/untracked/unrelated changes, or a patch that differs from the tracked Termux patch. Never stage or commit the patch.
- Prefer the pinned v2.7.0 prebuilt release on supported Linux and macOS architectures, verifying the published SHA-256 before installation. Do not compile from source on generic platforms. Termux has no matching Android release, so install its build dependencies, including `rust-std-aarch64-linux-android`, set the Android NDK and versioned bindgen target environment, verify Rust target rlibs, apply the patch idempotently, run `cargo build --release --no-default-features --locked`, and back up an existing binary before replacement.
- The task was merged in PR #48 after the Termux build and installation were validated on device.

### Utility configs

- Kew: keep the full `kewrc` in the shared config and a complete Termux override for `/storage/emulated/0/Music`. The shared config uses `~/Music`. Preserve the selected progress-bar glyphs and key bindings. Exclude `kewstaterc`, `library.dat`, and Kew's bundled themes and theme packs; the app manages those assets.
- Qalculate: keep `qalc.cfg`; exclude history and runtime state.
- GitHub CLI: keep the non-secret `config.yml`; exclude `hosts.yml`. The imported preferences use HTTPS for Git operations and add the `co` alias for `pr checkout`.
- Omit Ranger and lazygit configs unless a later audit finds intentional settings worth retaining.

## Packages

Planned utilities include GitHub CLI, lazygit, fzf, fd, jq, ripgrep, rsync, lsd, htop, lsof, Ruff, FFmpeg, ExifTool, mpv, Qalculate, sdcv, translate-shell, rclone, Browsh, Kew, and Ranger. Starship, uv, and scc are intentionally excluded.

The core CLI batch adds individual tasks and catalog mappings for fzf, fd, jq, ripgrep, rsync, lazygit, and lsd. This development-tools batch adds htop, lsof, Ruff, FFmpeg, ExifTool, mpv, translate-shell, and rclone. Termux mappings are checked against the official Termux package definitions; Linux and macOS mappings are limited to package-manager combinations with known package names. Debian uses `fd-find` with the `fdfind` executable. Unsupported platform/package-manager combinations remain unavailable rather than guessing package names. Starship, uv, and scc are intentionally excluded. Fish, Neovim, tmux, Git, and required build tools are setup dependencies. Other packages should be individually skippable, with useful category skips.

### Language toolchains

- Add individually selectable tasks for Python, Node.js, Go, Rust, Java, and C/C++.
- Python installs the interpreter, pip, and virtual-environment support where the platform packages these separately. Prefer isolated virtual environments for project dependencies; do not install project libraries globally.
- Node.js installs the runtime and npm. Use the LTS package on Termux.
- Rust installs both `rustc` and Cargo; Go installs the compiler and standard toolchain; Java installs a JDK rather than a runtime-only JRE.
- C/C++ installs a compiler and common build tools. Termux uses its `build-essential` metapackage plus CMake. macOS command-line developer tools remain a separate manual prerequisite rather than being installed or modified automatically.
- Keep package names and executable checks platform-specific. Leave unsupported package-manager combinations unmapped instead of guessing. Do not add language version managers or extra language-specific linters in this batch.

### Installation profiles

- `default` is selected automatically and installs every registered task, including Android SDK and Concord.
- `minimal` skips Android SDK and Concord, avoiding large downloads and the Termux source build.
- `slim` also skips FFmpeg, mpv, rclone, Java, Go, Rust, and C/C++ build tools.
- Profiles are data-driven in `install/data/profiles.tsv`; `dotfiles list profiles` displays them.
- Use `--include` to add any task excluded by the selected profile, and `--skip` to override profile, task, or include selections.
- Concord installs a verified prebuilt release where supported. Termux has no compatible prebuilt, so the default profile asks before compiling from source; non-interactive runs skip it unless `DOTFILES_CONCORD_BUILD_FROM_SOURCE=1` is explicitly set.

## Android SDK

- Install a fresh, parallel SDK at `$HOME/.local/share/android-sdk` on every supported host. The path is hidden, consistent across platforms, and separate from both the Termux prefix and application configuration directories.
- The SDK task is included in the default profile and excluded from minimal and slim. Use `dotfiles install -p slim -i tools.android-sdk` to add it to a slim installation.
- Do not inspect, reuse, copy, migrate, or modify the existing SDK at `$HOME/android-sdk`. Keep it untouched as the comparison installation.
- Do not update `ANDROID_HOME`, `ANDROID_SDK_ROOT`, `PATH`, Fish configuration, or other environment settings in this task. Switching to the new SDK is a later, separate decision after device testing.
- Linux x86_64 and macOS x86_64/ARM64 use the official Android CLI with command-line tools, platform-tools, Android platforms 33/35/36, Build Tools 34/35/36, and NDK 27.0.12077973.
- Termux ARM64 uses Google's Java-based command-line tools and `sdkmanager` to install platform-tools, Build Tools 37.0.0, and Android platforms 33/35/36.
- Place Termux's native ARM64 `adb`/`fastboot` under `platform-tools/`, and native `aapt`/`aapt2`/`aidl`/`zipalign` plus Java-based `apksigner`/`d8` under `build-tools/37.0.0/`.
- Add a reversible, managed `android.aapt2FromMavenOverride` setting to `~/.gradle/gradle.properties` so Gradle uses Termux's native AAPT2. Preserve existing Gradle settings and reject conflicting overrides.
- Do not install Google's Linux NDK binaries or present Termux Clang/sysroot as a drop-in NDK. The Termux setup targets standard Java/Kotlin APK builds; native C/C++ projects require a separate toolchain setup.
- Verify the Termux command-line-tools archive against its published SHA-256 checksum. Do not auto-accept Android SDK licenses; installation requires an interactive license review.
- FreeBSD, OpenBSD, Linux ARM64, and other unsupported hosts remain unsupported rather than attempting to run incompatible Google binaries.
- Cleanup may remove only the SDK directory carrying the dotfiles ownership marker. Offer backup cleanup so the complete directory can be retained before removal.

## Installer status and requirements

The configuration deployment engine is maintained at `install/actions/deploy-config.sh` and is invoked by the task-oriented CLI in `install/install.sh`. The installer uses a recursive task tree declared in `install/tasks/registry.tsv`. Each row stores its parent, description, dependencies, action handler, and handler argument. The package catalog in `install/data/package-catalog.tsv` maps logical tools to platform/package-manager package names and the executable used to detect an existing install. Package-manager adapters are isolated in `install/lib/packages.sh`. Configuration components are discovered from shared and platform config directories, rather than an allowlist. Parent tasks run their own action and then their descendants. Every node can be selected or skipped with `--task` and `--skip`; any task can be added with repeatable `--include`, and dependencies are resolved automatically. Deployment retains XDG path resolution, platform overlays, dry-run, managed-link tracking, explicit conflict backups, and noninteractive conflict preflight.

The shell syntax checks and installer fixture tests passed in the Termux environment. The registry-driven test runner is merged and is used by CI. A real configuration deployment has not been performed. Generic Linux validation is also pending.

The package catalog includes mappings for Fish, tmux, Neovim, Kew, Ranger, Qalculate, GitHub CLI, SDCV, Firefox, Browsh, the core CLI utilities, the development utilities, and the Python, Node.js, Go, Rust, Java, and C/C++ toolchains. Some BSD and MacPorts mappings remain intentionally unavailable until verified. The Android SDK installer from PR #44 assembles a Termux ARM64 Gradle-compatible SDK layout. A real APK build on the device is still required before switching to it. Concord checkout/patch/build automation was merged in PR #48 after successful Termux build and installation validation.

## Installer requirements

- Detect Termux, Linux, macOS, FreeBSD, and OpenBSD.
- Detect supported package managers without assuming a Linux distribution.
- Interactive prompts default to yes.
- Provide explicit noninteractive flags for skipping packages and stages.
- Support preview/dry-run.
- Back up existing files before replacement; stop on unmanaged conflicts in unattended mode unless backup-and-replace was explicitly requested.
- Keep package installation, config deployment, Android SDK setup, and Concord setup/build independently skippable through profiles and task selection.
- Be safe to rerun and report actions, skips, and failures.
- Never overwrite or delete user data without explicit authorization.
- Never include `$HOME/Downloads` in cleanup or migration cleanup.

## Git workflow

- Use a separate branch and pull request for each logical change.
- Use Conventional Commits, with scopes where useful.
- Do not add `AGENTS.md` or agent instruction files.
- Test changes on the current Termux setup before treating them as complete.

## Audit status

| Area | Status |
| --- | --- |
| Repository bootstrap | Complete; repository structure and base documentation merged |
| Fish inventory and portability split | Imported; shared config and Termux overlay are tracked |
| tmux config and plugin inventory | Imported; shared config and Termux platform config are tracked; live deployment and TPM installation test pending |
| Installer and task CLI | Recursive task runner, declarative task registry, package catalog, directory-discovered config deployment, terminal UI, and registry-driven test runner merged; CI runs the test suites |
| Browsh config | Imported in PR #17; Firefox dependency and supported install methods included; review the all-interface HTTP bind address before live deployment |
| Concord config and Termux source build | Config and patch tracked in the repository; source build/install task merged in PR #48 and validated on device |
| Concord source patch | Captured from the actual source diff, validated against a clean checkout, and stored in `patches/concord/termux.patch` |
| Neovim Lua files and metadata | Imported in PR #16; no explicit Android-specific references found |
| Utility configs | Kew, Qalculate, and GitHub CLI imported |
| Android SDK | Default-profile task with host-specific toolchains; fresh Termux installation validation pending |
| Termux properties and colors | Merged under the Termux home overlay; scoped deployment task added |
| Termux font | Pinned Nerd Fonts v3.5.1 Regular font and OFL license installer merged and validated on device |

## Next steps

1. Concord build/install validation is complete; retain the working Termux setup while addressing future regressions.
2. Keep the default, minimal, and slim profiles aligned with package sizes and installation costs.
3. Review Browsh's HTTP server bind address and decide whether it should be restricted to loopback before live deployment.
4. Deploy the reviewed configurations on Termux and verify Fish, Neovim, tmux, and Browsh.
5. Validate the generic Linux path in a Linux environment.
6. Run a real Gradle APK build using the new SDK path on Termux, while keeping the old SDK and shell environment untouched. Decide separately whether to switch environment variables after the build succeeds.
