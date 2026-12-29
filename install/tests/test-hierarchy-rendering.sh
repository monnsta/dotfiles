#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
install_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
. "$script_dir/lib/assertions.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM

UI_WIDTH=40 COLUMNS=40 sh "$install_root/install.sh" --list > "$tmp/tasks"
test_assert_contains "$tmp/tasks" 'environment'
test_assert_contains "$tmp/tasks" 'config.zellij'
test_assert_contains "$tmp/tasks" 'config.zellij.config'
if awk 'length($0) > 40 { exit 1 }' "$tmp/tasks"; then :; else
	printf 'Task tree exceeded 40 columns. Output follows:\n' >&2
	cat "$tmp/tasks" >&2
	exit 1
fi
printf 'Task tree rendering tests passed.\n'
