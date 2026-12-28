# Setup overview

This document summarizes the current repository structure, installation behavior, dependency controls, and validation scope. Use the [installer guide](../install/README.md) for commands and the [configuration layout](config-layout.md) for file mapping and deployment rules.

## Supported platforms

The installer supports:

- Termux on Android
- Linux distributions with supported package managers
- macOS with Homebrew or MacPorts
- FreeBSD
- OpenBSD

Windows is not supported natively. WSL uses the Linux path.

## Configuration and tools

Shared application configuration lives under `config/`; shared home files live under `home/`. Platform-specific files live under `platform/PLATFORM/config/` and `platform/PLATFORM/home/`. The installer uses a platform overlay when a file has the same destination as a shared file, and deploys individual symlinks rather than replacing complete configuration directories.

The tracked application configuration covers Fish, Neovim, tmux, Browsh, Concord, Kew, Qalculate, and GitHub CLI. Termux also has its own Fish integrations, terminal properties, colors, and font setup. Runtime state, credentials, caches, downloaded dictionaries, and application profiles are kept outside the repository.

The task hierarchy and supported package mappings are defined in `install/tasks/registry.tsv` and `install/data/package-catalog.tsv`. Installation profiles are declared in `install/data/profiles.tsv`:

- `default` selects all registered task roots.
- `minimal` excludes the Android SDK and Concord setup.
- `slim` additionally excludes larger media packages and full language toolchains.
- `super-slim` installs a small Termux-oriented shell and terminal setup.

Use `dotfiles list profiles` and `dotfiles list tasks` to see the current selections.

## Termux and Android SDK

The Android SDK task installs a fresh SDK at `$HOME/.local/share/android-sdk`. It does not migrate an existing SDK, set `ANDROID_HOME` or `ANDROID_SDK_ROOT`, add SDK tools to `PATH`, or edit shell configuration.

Termux ARM64 uses Build Tools `37.0.0` and Android platforms 33, 35, and 36. Linux x86_64 and macOS use Build Tools 34, 35, and 36, plus the configured NDK. The Termux Fish overlay only configures Termux-provided build tools and Java; it does not point to a separate Android SDK directory.

To use the installed SDK for one Gradle invocation, supply its path explicitly:

```sh
ANDROID_HOME="$HOME/.local/share/android-sdk" ANDROID_SDK_ROOT="$HOME/.local/share/android-sdk" ./gradlew assembleDebug
```

The Gradle AAPT2 compatibility override is managed separately in `~/.gradle/gradle.properties`. The Termux setup does not install the Google NDK; native C/C++ Android builds require a separate toolchain.

## Network-installed components

Network-installed components use reviewed, immutable revisions:

- **Fisher and Fish plugins:** the bootstrap script and every entry in `config/fish/fish_plugins` are pinned to full Git commit IDs. Fisher supports commit pins in plugin specifications.
- **TPM:** the installer fetches and checks out one exact Git commit.
- **WordNet:** the archive URL points to a specific source commit. Before extraction, the installer checks the downloaded bytes against the archive's Git blob object ID from that commit. This Git object ID uses SHA-1; it is an object-identity check rather than a SHA-256 release checksum.
- **Termux font:** the font and its license are checked against pinned Git object IDs.
- **Concord:** supported prebuilt binaries are checked against their published SHA-256 digests.

A mirror supplied through `DOTFILES_SDCV_DICTIONARY_URL` must serve byte-for-byte identical WordNet archive content. When updating a dependency, review the upstream change and update its pin and verification test together.

## Security defaults

Browsh's optional HTTP server binds to `127.0.0.1` on port `4333`, so it accepts local connections rather than listening on every network interface. Termux keeps `allow-external-apps=false` in its tracked properties.

Configuration cleanup uses ownership records and preserves modified or unrelated data. The installer never includes `$HOME/Downloads` in cleanup.

## Validation

The Installer CI workflow runs POSIX shell syntax checks and the registered test suites on Linux, macOS, FreeBSD, OpenBSD, and Termux in an Android emulator. A separate ShellCheck job runs warning-level analysis across POSIX shell scripts, excluding known cross-file/global-variable and test-fixture false positives. Changes to installer code, configuration, platform overlays, and workflows trigger CI; documentation-only changes are excluded.

These checks validate installer behavior and platform-specific execution paths. They do not deploy every application configuration to a user's machine, exercise graphical application features, or replace a real Android ARM64 Gradle build. Those behaviors need validation in their actual runtime environments.
