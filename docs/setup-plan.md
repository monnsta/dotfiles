# Setup plan

<<<<<<< HEAD
Status: Fish, Neovim, tmux, Browsh, Kew, Qalculate, GitHub CLI, Termux properties/colors, and the pinned Termux font installer are merged. Concord configuration and the Termux build task are proposed in PR #41 and await device validation. This change adds the first core CLI utility batch; remaining utility coverage, live deployment validation, and generic Linux validation are still pending.
=======
Status: Fish, Neovim, tmux, Browsh, Kew, Qalculate, GitHub CLI, and Concord configurations are imported. The task registry, package catalog, configuration deployment engine, and registry-driven test runner are merged. Remaining utility imports, Concord setup integration, package coverage, and deployment validation are pending.
>>>>>>> 9d707ab (feat(concord): import user configuration)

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
- Keep Termux:API integrations, Android clipboard commands, notification behavior, Android SDK environment settings, and Termux properties in the Termux overlay.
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
- Termux:API notifications, Android SDK environment, and clipboard integration live under `platform/termux/config/fish/`.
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

<<<<<<< HEAD
- The reviewed user config is included in PR #41 at `config/concord/config.toml`; keep it pending device validation before merging.
=======
- Track the reviewed user config at `config/concord/config.toml`; the user confirmed it contains no secrets.
>>>>>>> 9d707ab (feat(concord): import user configuration)
- Never track logs or authentication state.
- Generate `patches/concord/termux.patch` from the actual modified source checkout. Do not reconstruct it manually or maintain a fork.
- The patch changes `Cargo.toml` and `src/tui/clipboard.rs` for Termux clipboard support.
- The patch was captured from the actual working-tree diff and confirmed byte-for-byte against it.
- It passed reverse-apply and whitespace checks, then applied cleanly to an untouched `v2.7.0` worktree, changing only the intended two files.
- The user has previously built and run the patched version successfully on Termux.
- Ask for the checkout destination; support a new clone or existing checkout.
- Apply/build on Termux only. Leave upstream source unchanged on generic Linux.
- Do not stage or alter the user's Concord working tree during patch capture.

### Utility configs

- Kew: keep the full `kewrc` in the shared config and a complete Termux override for `/storage/emulated/0/Music`. The shared config uses `~/Music`. Preserve the selected progress-bar glyphs and key bindings. Exclude `kewstaterc`, `library.dat`, and Kew's bundled themes and theme packs; the app manages those assets.
- Qalculate: keep `qalc.cfg`; exclude history and runtime state.
- GitHub CLI: keep the non-secret `config.yml`; exclude `hosts.yml`. The imported preferences use HTTPS for Git operations and add the `co` alias for `pr checkout`.
- Omit Ranger and lazygit configs unless a later audit finds intentional settings worth retaining.

## Packages

Planned utilities include GitHub CLI, lazygit, fzf, fd, jq, ripgrep, rsync, lsd, Starship, htop, lsof, uv, Ruff, scc, ffmpeg, exiftool, mpv, Qalculate, sdcv, translate-shell, rclone, Browsh, Kew, and Ranger.

The core CLI batch in this change adds individual tasks and catalog mappings for fzf, fd, jq, ripgrep, rsync, lazygit, and lsd. Debian uses `fd-find` with the `fdfind` executable; OpenBSD intentionally omits lazygit and lsd where package availability has not been established. Remaining platform/package-manager combinations should be added only when their package names and availability are verified. Fish, Neovim, tmux, Git, and required build tools are setup dependencies. Other packages should be individually skippable, with useful category skips.

## Android SDK

- Target Termux location: `$PREFIX/opt/android-sdk`.
- Ask before installing or migrating.
- Existing SDK at `~/android-sdk` is approximately 3 GB and includes Build Tools 34.0.0, 35.0.0, 36.0.0; platforms 33, 35, 36; platform-tools; command-line tools; and NDK 27.0.12077973.
- Reuse the existing installation. Copy/migrate only after checking space and permissions, verify the new location, update environment references, and retain the original until the new SDK has been tested.
- Do not redownload working components unnecessarily.

## Installer status and requirements

The configuration deployment engine is maintained at `install/actions/deploy-config.sh` and is invoked by the task-oriented CLI in `install/install.sh`. The installer uses a recursive task tree declared in `install/tasks/registry.tsv`. Each row stores its parent, description, dependencies, action handler, and handler argument. The package catalog in `install/data/package-catalog.tsv` maps logical tools to platform/package-manager package names and the executable used to detect an existing install. Package-manager adapters are isolated in `install/lib/packages.sh`. Configuration components are discovered from shared and platform config directories, rather than an allowlist. Parent tasks run their own action and then their descendants. Every node can be selected or skipped with `--task` and `--skip`, and dependencies are resolved automatically. Deployment retains XDG path resolution, platform overlays, dry-run, managed-link tracking, explicit conflict backups, and noninteractive conflict preflight.

The shell syntax checks and installer fixture tests passed in the Termux environment. The registry-driven test runner is merged and is used by CI. A real configuration deployment has not been performed. Generic Linux validation is also pending.

The package catalog on `main` includes mappings for Fish, tmux, Neovim, Kew, Ranger, Qalculate, GitHub CLI, SDCV, Firefox, and Browsh. This change adds the first seven core CLI utilities with platform-specific mappings. Remaining planned utility mappings and some platform coverage are still outstanding. Android SDK migration remains pending; Concord checkout/patch/build automation is proposed in PR #41 and awaits device validation.

## Installer requirements

- Detect Termux, Linux, macOS, FreeBSD, and OpenBSD.
- Detect supported package managers without assuming a Linux distribution.
- Interactive prompts default to yes.
- Provide explicit noninteractive flags for skipping packages and stages.
- Support preview/dry-run.
- Back up existing files before replacement; stop on unmanaged conflicts in unattended mode unless backup-and-replace was explicitly requested.
- Keep package installation, config deployment, SDK migration, and Concord setup/build independently skippable.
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
<<<<<<< HEAD
| Concord config and Termux build task | Proposed in PR #41; config and patch are tracked there, pending device validation |
=======
| Concord config | Imported; runtime log and authentication state excluded |
| Concord Termux source diff | Captured, validated against a clean checkout, stored in `patches/concord/termux.patch`; prior Termux build/run confirmed |
>>>>>>> 9d707ab (feat(concord): import user configuration)
| Neovim Lua files and metadata | Imported in PR #16; no explicit Android-specific references found |
| Utility configs | Kew, Qalculate, and GitHub CLI imported |
| Android SDK inventory | Audited; safe migration and verification pending |
| Termux properties and colors | Merged under the Termux home overlay; scoped deployment task added |
| Termux font | Pinned Nerd Fonts v3.5.1 Regular font and OFL license installer merged and validated on device |

## Next steps

<<<<<<< HEAD
1. Validate and merge PR #41 only after the Concord build/install path is tested on the device.
2. Continue adding package mappings and individual tasks for the remaining planned utilities, verifying platform availability as each batch is added.
3. Review Browsh's HTTP server bind address and decide whether it should be restricted to loopback before live deployment.
4. Deploy the reviewed configurations on Termux and verify Fish, Neovim, tmux, and Browsh.
5. Validate the generic Linux path in a Linux environment.
6. Plan Android SDK migration as a separate operation. Reuse the existing SDK, verify the new location, and retain the original until testing succeeds.
=======
1. Review the installer dry-run against the imported configurations, including the tmux destinations, and resolve each destination conflict deliberately.
2. Review Browsh's HTTP server bind address and decide whether it should be restricted to loopback before deployment.
3. Deploy the reviewed configurations on Termux and verify Fish, Neovim, tmux, and Browsh before expanding the set.
4. Audit the remaining utility configurations and decide which are worth importing.
5. Complete package mappings and setup tasks for the remaining planned tools, keeping each package and stage independently skippable.
6. Validate the generic Linux path in a Linux environment.
7. Plan Android SDK migration as a separate operation. Reuse the existing SDK, verify the new location, and retain the original until testing succeeds.
8. Add Concord checkout, patch application, and build steps separately. Do not modify an existing checkout with unrelated working-tree changes.
>>>>>>> 9d707ab (feat(concord): import user configuration)
