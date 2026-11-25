#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
runner=$script_dir/install.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
export HOME=$tmp/home
export XDG_CONFIG_HOME=$tmp/config
export XDG_STATE_HOME=$tmp/state
mkdir -p "$HOME"

sh "$runner" --list > "$tmp/task-list"
grep -q '^environment  Prepare the operating environment' "$tmp/task-list"
grep -q 'environment.install-fish' "$tmp/task-list"
grep -q 'environment.install-tmux' "$tmp/task-list"
grep -q '^config  Set up application configurations' "$tmp/task-list"
grep -q 'config.fish' "$tmp/task-list"
grep -q 'config.tmux' "$tmp/task-list"

sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected tasks: 3' "$tmp/task-fish"
grep -q 'Check prerequisites and detect the platform' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -q 'Deploy tmux configuration' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi

sh "$runner" --group config --skip config.tmux --dry-run > "$tmp/task-group"
grep -q 'Selected tasks: 3' "$tmp/task-group"
grep -q 'Deploy Fish configuration' "$tmp/task-group"
if grep -q 'Deploy tmux configuration' "$tmp/task-group"; then
	printf 'Skipped tmux task was executed.\n' >&2
	exit 1
fi

sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
grep -q 'Check prerequisites and detect the platform' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
grep -q 'INSTALL TPM' "$tmp/task-tmux"

sh "$runner" --task environment.set-shell --dry-run > "$tmp/task-shell"
grep -q 'DRY-RUN set the login shell to Fish' "$tmp/task-shell"

if sh "$runner" --task config.fish --skip environment.install-fish --dry-run > /dev/null 2>&1; then
	printf 'A task with an explicitly skipped dependency should fail.\n' >&2
	exit 1
fi

if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi

printf 'Task runner tests passed.\n'
