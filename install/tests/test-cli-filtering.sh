#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd -P)
cli=$repo_root/dotfiles
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM

UI_WIDTH=40 COLUMNS=40 sh "$cli" list tests --test framework.quiet-output --show-cases y > "$tmp/list"
grep -q 'framework.quiet-output' "$tmp/list"
if grep -q 'cli.command-contract' "$tmp/list"; then
	printf 'Filtered test listing included another suite.\n' >&2
	exit 1
fi
if awk 'length($0) > 40 { exit 1 }' "$tmp/list"; then :; else
	printf 'Filtered test listing exceeded 40 columns.\n' >&2
	cat "$tmp/list" >&2
	exit 1
fi

sh "$cli" test --quiet cli.command-contract > "$tmp/run"
grep -q '·' "$tmp/run"
grep -q 'Tests: 1 passed, 0 failed, 0 skipped (1 total)' "$tmp/run"
if grep -q 'cli.help-routing' "$tmp/run"; then
	printf 'Quiet test output should not print individual case IDs.\n' >&2
	exit 1
fi
printf 'CLI test filtering tests passed.\n'
