#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
. "$script_dir/lib/assertions.sh"
install_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
repo_root=$(CDPATH= cd -- "$install_root/.." && pwd -P)
. "$install_root/tasks/registry.sh"

test_assert_equal 'environment config tools' "$(task_roots | tr '\n' ' ' | sed 's/ $//')" 'root task order'
test_assert_equal 'config.tmux.tpm config.tmux.config' "$(task_children config.tmux | tr '\n' ' ' | sed 's/ $//')" 'tmux child order'
test_assert_equal 'task_cleanup_config' "$(task_field config.tmux.config 8)" 'tmux config cleanup registration'
test_assert_equal opt-in "$(task_field tools.android-sdk 7)" 'Android SDK opt-in selection mode'
test_assert_equal task_cleanup_android_sdk "$(task_field tools.android-sdk 8)" 'Android SDK cleanup registration'
test_assert task-exists task_exists config.tmux.config
if task_exists config.not-real; then
	test_fail 'unknown task unexpectedly exists'
fi
printf 'Task registry tests passed.\n'
