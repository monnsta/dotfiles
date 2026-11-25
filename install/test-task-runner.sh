#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
runner=$script_dir/install.sh

sh "$runner" --list > /tmp/dotfiles-task-list.$$
grep -q '^config  Set up application configurations' /tmp/dotfiles-task-list.$$
grep -q 'config.fish' /tmp/dotfiles-task-list.$$
grep -q 'config.tmux' /tmp/dotfiles-task-list.$$
rm -f /tmp/dotfiles-task-list.$$

sh "$runner" --task config.fish --dry-run > /tmp/dotfiles-task-fish.$$
grep -q 'Selected tasks: 1' /tmp/dotfiles-task-fish.$$
grep -q 'Deploy Fish configuration' /tmp/dotfiles-task-fish.$$
if grep -q 'INSTALL TPM' /tmp/dotfiles-task-fish.$$; then
	printf 'Fish task unexpectedly attempted TPM installation.\n' >&2
	rm -f /tmp/dotfiles-task-fish.$$
	exit 1
fi
rm -f /tmp/dotfiles-task-fish.$$

sh "$runner" --group config --skip config.tmux --dry-run > /tmp/dotfiles-task-group.$$
grep -q 'Selected tasks: 1' /tmp/dotfiles-task-group.$$
grep -q 'Deploy Fish configuration' /tmp/dotfiles-task-group.$$
if grep -q 'Deploy tmux configuration' /tmp/dotfiles-task-group.$$; then
	printf 'Skipped tmux task was executed.\n' >&2
	rm -f /tmp/dotfiles-task-group.$$
	exit 1
fi
rm -f /tmp/dotfiles-task-group.$$

sh "$runner" --task config.tmux --dry-run > /tmp/dotfiles-task-tmux.$$
grep -q 'INSTALL TPM' /tmp/dotfiles-task-tmux.$$
rm -f /tmp/dotfiles-task-tmux.$$

if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi

printf 'Task runner tests passed.\n'
