#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
install_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
task_list=$(mktemp)
trap 'rm -f "$task_list"' EXIT HUP INT TERM

sh "$install_root/install.sh" --list > "$task_list"

grep -qE '^tools[[:space:]]+Install command-line tools' "$task_list"
grep -qE '^  tools\.fish[[:space:]]+Install Fish shell' "$task_list"
grep -qE '^  tools\.tmux[[:space:]]+Install tmux' "$task_list"
grep -qE '^  tools\.firefox[[:space:]]+Install Firefox' "$task_list"
grep -qE '^  tools\.browsh[[:space:]]+Install Browsh' "$task_list"
grep -qE '^  environment\.termux-chroot[[:space:]]+Install Termux chroot' "$task_list"
grep -qE '^    config\.fish\.termux-chroot[[:space:]]+Deploy Termux chroot startup integration' "$task_list"

UI_WIDTH=52 sh "$install_root/install.sh" --list > "$task_list"
if ! awk '($0 == sprintf("%28s", "") "environment") { found=1 } END { exit !found }' "$task_list"; then
	printf 'Wrapped task descriptions must align with the first description column.\n' >&2
	cat "$task_list" >&2
	exit 1
fi

sh "$install_root/install.sh" --list > "$task_list"

if grep -q '^tools\.\(fish\|tmux\|firefox\|browsh\) ' "$task_list"; then
	printf 'Fish, tmux, Firefox, and Browsh must be children of the tools task.\n' >&2
	cat "$task_list" >&2
	exit 1
fi

if ! awk -F '\t' '$1 == "config.browsh" && $4 == "tools.browsh" { found=1 } END { exit !found }' "$install_root/tasks/registry.tsv"; then
	printf 'Browsh configuration must depend on the Browsh installation task.\n' >&2
	exit 1
fi

printf 'Task hierarchy tests passed.\n'
