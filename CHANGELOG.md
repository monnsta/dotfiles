# Changelog

All notable changes to this project are documented here.

This project follows [Semantic Versioning](https://semver.org/) and the release process in [docs/releasing.md](docs/releasing.md).

## [Unreleased]

### Added

- Cross-platform installer CI for Linux, macOS, FreeBSD, OpenBSD, and Termux.
- Project logo and MIT license.
- Documentation for the release process.

### Changed

- Pin Fisher and all configured Fish plugins to reviewed Git commits.
- Pin the TPM checkout to an exact Git commit.

### Fixed

- Keep Termux Fish configuration independent of the Android SDK installation path and SDK `PATH` entries.
- Bind Browsh's HTTP server to loopback.
- Make the project fixture test independent of inherited Git commit-signing settings.
- Verify the WordNet archive against its pinned Git blob identity before extraction.

### Added

- Run ShellCheck on POSIX shell scripts in CI.
