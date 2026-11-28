#!/bin/sh
set -eu
UI_WIDTH=
export UI_WIDTH

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
install_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
repo_root=$(CDPATH= cd -- "$install_root/.." && pwd -P)
cli=$repo_root/dotfiles
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM

UI_WIDTH=80 sh "$cli" help > "$tmp/help"
grep -q '^DOTFILES SETUP
grep -q '^  dotfiles COMMAND \[OPTIONS\]' "$tmp/help"
grep -q '^  install ' "$tmp/help"
grep -q '^  test ' "$tmp/help"
grep -q '^  link ' "$tmp/help"
grep -q '^Common workflows' "$tmp/help"
awk '
	/Installer interface and setup behavior/ { if (index($0, "Installer interface") != 27) exit 1; found++ }
	/Task execution and dependency handling/ { if (index($0, "Task execution") != 27) exit 1; found++ }
	END { if (found != 2) exit 1 }
' "$tmp/help"

UI_WIDTH=80 sh "$cli" test --help > "$tmp/test-help"
grep -q '^Test command reference' "$tmp/test-help"
grep -q 'Available suites' "$tmp/test-help"
grep -q 'dotfiles test hierarchy' "$tmp/test-help"
grep -q 'framework' "$tmp/test-help"

UI_WIDTH=80 sh "$cli" install --help > "$tmp/install-help"
grep -q 'dotfiles install \[OPTIONS\]' "$tmp/install-help"
grep -q 'dotfiles install --task config.tmux' "$tmp/install-help"
if grep -q 'sh install/install.sh' "$tmp/install-help"; then
	printf 'Installer help should use the public dotfiles command.\n' >&2
	exit 1
fi

sh "$cli" list > "$tmp/list"
grep -q '^environment ' "$tmp/list"
grep -q 'environment.cli-link' "$tmp/list"

HOME=$tmp/dry-run-home sh "$cli" link --dry-run > "$tmp/link-dry-run"
grep -q 'Would link ' "$tmp/link-dry-run"
[ ! -e "$tmp/dry-run-home/.local/bin" ]

HOME=$tmp/home sh "$cli" link > "$tmp/link-first"
link_path=$tmp/home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$tmp/home sh "$cli" link > "$tmp/link-second"
grep -q 'already linked' "$tmp/link-second"

"$link_path" list > "$tmp/symlink-list"
grep -q '^environment ' "$tmp/symlink-list"
PATH="$tmp/home/.local/bin:$PATH" sh -c 'dotfiles list' > "$tmp/path-list"
grep -q '^environment ' "$tmp/path-list"

rm "$link_path"
ln -s /old/checkout/dotfiles "$link_path"
HOME=$tmp/home sh "$cli" link > "$tmp/link-refresh"
[ "$(readlink "$link_path")" = "$cli" ]

rm "$link_path"
printf 'keep this file\n' > "$link_path"
if HOME=$tmp/home sh "$cli" link > "$tmp/link-file-conflict" 2>&1; then
	printf 'The link action should reject an existing regular file.\n' >&2
	exit 1
fi
[ "$(cat "$link_path")" = 'keep this file' ]

rm "$link_path"
ln -s /usr/bin/env "$link_path"
if HOME=$tmp/home sh "$cli" link > "$tmp/link-symlink-conflict" 2>&1; then
	printf 'The link action should reject an unrelated symlink.\n' >&2
	exit 1
fi
[ "$(readlink "$link_path")" = /usr/bin/env ]

sh "$cli" test layout > "$tmp/test-layout"
grep -q 'Tests: 1 passed, 0 failed' "$tmp/test-layout"

if sh "$cli" test unknown > "$tmp/unknown-suite" 2>&1; then
	printf 'Unknown test suites should be rejected.\n' >&2
	exit 1
fi
if sh "$cli" unknown > "$tmp/unknown-command" 2>&1; then
	printf 'Unknown commands should be rejected.\n' >&2
	exit 1
fi

printf 'Dotfiles CLI tests passed.\n'
 "$tmp/help"
grep -q '^Command-line reference
grep -q '^  dotfiles COMMAND \[OPTIONS\]' "$tmp/help"
grep -q '^  install ' "$tmp/help"
grep -q '^  test ' "$tmp/help"
grep -q '^  link ' "$tmp/help"
grep -q '^Common workflows' "$tmp/help"
awk '
	/Installer interface and setup behavior/ { if (index($0, "Installer interface") != 27) exit 1; found++ }
	/Task execution and dependency handling/ { if (index($0, "Task execution") != 27) exit 1; found++ }
	END { if (found != 2) exit 1 }
' "$tmp/help"

UI_WIDTH=80 sh "$cli" test --help > "$tmp/test-help"
grep -q '^Test command reference' "$tmp/test-help"
grep -q 'Available suites' "$tmp/test-help"
grep -q 'dotfiles test hierarchy' "$tmp/test-help"
grep -q 'framework' "$tmp/test-help"

UI_WIDTH=80 sh "$cli" install --help > "$tmp/install-help"
grep -q 'dotfiles install \[OPTIONS\]' "$tmp/install-help"
grep -q 'dotfiles install --task config.tmux' "$tmp/install-help"
if grep -q 'sh install/install.sh' "$tmp/install-help"; then
	printf 'Installer help should use the public dotfiles command.\n' >&2
	exit 1
fi

sh "$cli" list > "$tmp/list"
grep -q '^environment ' "$tmp/list"
grep -q 'environment.cli-link' "$tmp/list"

HOME=$tmp/dry-run-home sh "$cli" link --dry-run > "$tmp/link-dry-run"
grep -q 'Would link ' "$tmp/link-dry-run"
[ ! -e "$tmp/dry-run-home/.local/bin" ]

HOME=$tmp/home sh "$cli" link > "$tmp/link-first"
link_path=$tmp/home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$tmp/home sh "$cli" link > "$tmp/link-second"
grep -q 'already linked' "$tmp/link-second"

"$link_path" list > "$tmp/symlink-list"
grep -q '^environment ' "$tmp/symlink-list"
PATH="$tmp/home/.local/bin:$PATH" sh -c 'dotfiles list' > "$tmp/path-list"
grep -q '^environment ' "$tmp/path-list"

rm "$link_path"
ln -s /old/checkout/dotfiles "$link_path"
HOME=$tmp/home sh "$cli" link > "$tmp/link-refresh"
[ "$(readlink "$link_path")" = "$cli" ]

rm "$link_path"
printf 'keep this file\n' > "$link_path"
if HOME=$tmp/home sh "$cli" link > "$tmp/link-file-conflict" 2>&1; then
	printf 'The link action should reject an existing regular file.\n' >&2
	exit 1
fi
[ "$(cat "$link_path")" = 'keep this file' ]

rm "$link_path"
ln -s /usr/bin/env "$link_path"
if HOME=$tmp/home sh "$cli" link > "$tmp/link-symlink-conflict" 2>&1; then
	printf 'The link action should reject an unrelated symlink.\n' >&2
	exit 1
fi
[ "$(readlink "$link_path")" = /usr/bin/env ]

sh "$cli" test layout > "$tmp/test-layout"
grep -q 'Tests: 1 passed, 0 failed' "$tmp/test-layout"

if sh "$cli" test unknown > "$tmp/unknown-suite" 2>&1; then
	printf 'Unknown test suites should be rejected.\n' >&2
	exit 1
fi
if sh "$cli" unknown > "$tmp/unknown-command" 2>&1; then
	printf 'Unknown commands should be rejected.\n' >&2
	exit 1
fi

printf 'Dotfiles CLI tests passed.\n'
 "$tmp/help"
grep -q '^  dotfiles COMMAND \[OPTIONS\]' "$tmp/help"
grep -q '^  install ' "$tmp/help"
grep -q '^  test ' "$tmp/help"
grep -q '^  link ' "$tmp/help"
grep -q '^Common workflows' "$tmp/help"
awk '
	/Installer interface and setup behavior/ { if (index($0, "Installer interface") != 27) exit 1; found++ }
	/Task execution and dependency handling/ { if (index($0, "Task execution") != 27) exit 1; found++ }
	END { if (found != 2) exit 1 }
' "$tmp/help"

UI_WIDTH=80 sh "$cli" test --help > "$tmp/test-help"
grep -q '^Test command reference' "$tmp/test-help"
grep -q 'Available suites' "$tmp/test-help"
grep -q 'dotfiles test hierarchy' "$tmp/test-help"
grep -q 'framework' "$tmp/test-help"

UI_WIDTH=80 sh "$cli" install --help > "$tmp/install-help"
grep -q 'dotfiles install \[OPTIONS\]' "$tmp/install-help"
grep -q 'dotfiles install --task config.tmux' "$tmp/install-help"
if grep -q 'sh install/install.sh' "$tmp/install-help"; then
	printf 'Installer help should use the public dotfiles command.\n' >&2
	exit 1
fi

sh "$cli" list > "$tmp/list"
grep -q '^environment ' "$tmp/list"
grep -q 'environment.cli-link' "$tmp/list"

HOME=$tmp/dry-run-home sh "$cli" link --dry-run > "$tmp/link-dry-run"
grep -q 'Would link ' "$tmp/link-dry-run"
[ ! -e "$tmp/dry-run-home/.local/bin" ]

HOME=$tmp/home sh "$cli" link > "$tmp/link-first"
link_path=$tmp/home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$tmp/home sh "$cli" link > "$tmp/link-second"
grep -q 'already linked' "$tmp/link-second"

"$link_path" list > "$tmp/symlink-list"
grep -q '^environment ' "$tmp/symlink-list"
PATH="$tmp/home/.local/bin:$PATH" sh -c 'dotfiles list' > "$tmp/path-list"
grep -q '^environment ' "$tmp/path-list"

rm "$link_path"
ln -s /old/checkout/dotfiles "$link_path"
HOME=$tmp/home sh "$cli" link > "$tmp/link-refresh"
[ "$(readlink "$link_path")" = "$cli" ]

rm "$link_path"
printf 'keep this file\n' > "$link_path"
if HOME=$tmp/home sh "$cli" link > "$tmp/link-file-conflict" 2>&1; then
	printf 'The link action should reject an existing regular file.\n' >&2
	exit 1
fi
[ "$(cat "$link_path")" = 'keep this file' ]

rm "$link_path"
ln -s /usr/bin/env "$link_path"
if HOME=$tmp/home sh "$cli" link > "$tmp/link-symlink-conflict" 2>&1; then
	printf 'The link action should reject an unrelated symlink.\n' >&2
	exit 1
fi
[ "$(readlink "$link_path")" = /usr/bin/env ]

sh "$cli" test layout > "$tmp/test-layout"
grep -q 'Tests: 1 passed, 0 failed' "$tmp/test-layout"

if sh "$cli" test unknown > "$tmp/unknown-suite" 2>&1; then
	printf 'Unknown test suites should be rejected.\n' >&2
	exit 1
fi
if sh "$cli" unknown > "$tmp/unknown-command" 2>&1; then
	printf 'Unknown commands should be rejected.\n' >&2
	exit 1
fi

printf 'Dotfiles CLI tests passed.\n'
