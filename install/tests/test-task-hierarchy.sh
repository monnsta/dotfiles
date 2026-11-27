#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
install_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
task_list=$(mktemp)
trap 'rm -f "$task_list"' EXIT HUP INT TERM

sh "$install_root/install.sh" --list > "$task_list"

grep -q '^tools *Install command-line tools' "$task_list"
grep -q '^├── tools.fish *Install Fish shell' "$task_list"
grep -q '^├── tools.tmux *Install tmux' "$task_list"
grep -q '^├── tools.firefox *Install Firefox' "$task_list"
grep -q '^╰── tools.browsh *Install Browsh' "$task_list"

if grep -q '^tools\.\(fish\|tmux\|firefox\|browsh\) ' "$task_list"; then
	printf 'Fish, tmux, Firefox, and Browsh must be children of the tools task.\n' >&2
	cat "$task_list" >&2
	exit 1
fi

browsh_run=$(mktemp)
trap 'rm -f "$task_list" "$browsh_run"' EXIT HUP INT TERM
sh "$install_root/install.sh" --task config.browsh --dry-run > "$browsh_run"
install_line=$(grep -nF 'Install Browsh' "$browsh_run" | head -n 1 | cut -d: -f1)
config_line=$(grep -nF 'Deploy Browsh configuration' "$browsh_run" | head -n 1 | cut -d: -f1)
if [ -z "$install_line" ] || [ -z "$config_line" ] || [ "$install_line" -ge "$config_line" ]; then
	printf 'Browsh must be installed before its configuration is deployed.\n' >&2
	cat "$browsh_run" >&2
	exit 1
fi

printf 'Task hierarchy tests passed.\n'
