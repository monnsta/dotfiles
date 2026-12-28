# Releasing

Projects use **Semantic Versioning** with Git tags prefixed by `v`. A version has the form `vMAJOR.MINOR.PATCH`, for example `v1.4.2`.

## Version increments

- **Patch** (`1.4.2` → `1.4.3`): backward-compatible bug fixes, corrections, and small maintenance changes.
- **Minor** (`1.4.2` → `1.5.0`): backward-compatible features and meaningful additions.
- **Major** (`1.4.2` → `2.0.0`): changes that break documented behavior, compatibility, or existing user configuration.

Before `1.0.0`, use `0.MINOR.PATCH`. Minor releases may include breaking changes during this initial development phase; patch releases should remain fixes and small corrections. Use `0.1.0` for a project's first intentional public release unless its history or maturity justifies another starting point.

## Release notes

Maintain a `CHANGELOG.md` in the repository, following the Keep a Changelog structure:

- Keep an `[Unreleased]` section at the top.
- Group entries under `Added`, `Changed`, `Deprecated`, `Removed`, `Fixed`, and `Security` as applicable.
- Write concise, user-facing entries. Include meaningful changes, not every commit.
- When releasing, move the relevant entries from `[Unreleased]` into a versioned heading with the release date (`YYYY-MM-DD`), then start a fresh `[Unreleased]` section.

## When to release

- Release meaningful, tested milestones; do not create a release for every merge or commit.
- Release from the default branch after the changes have been merged and the project's required CI checks pass.
- Update any project-specific version metadata when the project has a reason to maintain it. Do not add a redundant version file solely for the Git tag.
- Use pre-release versions for testing milestones: `v2.0.0-alpha.1`, `v2.0.0-beta.1`, and `v2.0.0-rc.1`. Mark these as pre-releases on GitHub.

## Creating a release

1. Update `CHANGELOG.md` and any required project version metadata.
2. Run the relevant tests and confirm required CI checks pass on the default branch.
3. Create an annotated tag for the exact version:
   ```sh
   git tag -a v1.2.3 -m "Release v1.2.3"
   git push origin v1.2.3
   ```
4. Create a GitHub Release from that tag. Use the tag as the release title and copy the matching changelog section into the release notes.
5. Never move or reuse a published version tag. If a release needs correction, publish a new patch version.

For this repository, the first planned release is `v0.1.0`. Create it only after the current work is merged, the default-branch CI is green, and the project is ready to be consumed as a release.
