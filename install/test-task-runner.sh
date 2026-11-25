#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
runner=$script_dir/install.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM

sh "$runner" --list > "$tmp/task-list"
grep -q '^config  Set up application configurations' "$tmp/task-list"
grep -q 'config.fish' "$tmp/task-list"
grep -q 'config.tmux' "$tmp/task-list"
rm -f "$tmp/task-list"

sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected tasks: 1' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -q 'INSTALL TPM' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly attempted TPM installation.\n' >&2
	rm -f "$tmp/task-fish"
	exit 1
fi
rm -f "$tmp/task-fish"

sh "$runner" --group config --skip config.tmux --dry-run > "$tmp/task-group"
grep -q 'Selected tasks: 1' "$tmp/task-group"
grep -q 'Deploy Fish configuration' "$tmp/task-group"
if grep -q 'Deploy tmux configuration' "$tmp/task-group"; then
	printf 'Skipped tmux task was executed.\n' >&2
	rm -f "$tmp/task-group"
	exit 1
fi
rm -f "$tmp/task-group"

sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
grep -q 'INSTALL TPM' "$tmp/task-tmux"
rm -f "$tmp/task-tmux"

if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi

printf 'Task runner tests passed.\n'
