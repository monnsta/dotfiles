#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
install_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
task_list=$(mktemp)
trap 'rm -f "$task_list"' EXIT HUP INT TERM

sh "$install_root/install.sh" --list > "$task_list"

grep -q '^tools *Install command-line tools' "$task_list"
grep -q '^├── tools.firefox *Install Firefox' "$task_list"
grep -q '^╰── tools.browsh *Install Browsh' "$task_list"

if grep -q '^tools\.\(firefox\|browsh\) ' "$task_list"; then
	printf 'Firefox and Browsh must be children of the tools task.\n' >&2
	cat "$task_list" >&2
	exit 1
fi

printf 'Task hierarchy tests passed.\n'
