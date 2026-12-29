#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
. "$script_dir/lib/assertions.sh"
install_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
repo_root=$(CDPATH= cd -- "$install_root/.." && pwd -P)
. "$install_root/tasks/registry.sh"

test_assert_equal 'environment config tools projects' "$(task_roots | tr '\n' ' ' | sed 's/ $//')" 'root task order'
test_assert_equal 'config.zellij.status-plugin config.zellij.config' "$(task_children config.zellij | tr '\n' ' ' | sed 's/ $//')" 'Zellij child order'
test_assert_equal 'task_cleanup_zellij_status_plugin' "$(task_field config.zellij.status-plugin 8)" 'Zellij status plugin cleanup registration'
test_assert_equal 'task_cleanup_config' "$(task_field config.zellij.config 8)" 'Zellij config cleanup registration'
test_assert_equal - "$(task_field tools.android-sdk 7)" 'Android SDK is selected through profiles'
test_assert_equal task_cleanup_android_sdk "$(task_field tools.android-sdk 8)" 'Android SDK cleanup registration'
test_assert_equal task_install_tool "$(task_field tools.htop 5)" 'htop handler registration'
test_assert_equal htop "$(task_field tools.htop 6)" 'htop package argument'
test_assert_equal task_install_tool "$(task_field tools.lsof 5)" 'lsof handler registration'
test_assert_equal lsof "$(task_field tools.lsof 6)" 'lsof package argument'
test_assert_equal task_install_tool "$(task_field tools.ruff 5)" 'ruff handler registration'
test_assert_equal ruff "$(task_field tools.ruff 6)" 'ruff package argument'
test_assert_equal task_install_tool "$(task_field tools.ffmpeg 5)" 'ffmpeg handler registration'
test_assert_equal ffmpeg "$(task_field tools.ffmpeg 6)" 'ffmpeg package argument'
test_assert_equal task_install_tool "$(task_field tools.exiftool 5)" 'exiftool handler registration'
test_assert_equal exiftool "$(task_field tools.exiftool 6)" 'exiftool package argument'
test_assert_equal task_install_tool "$(task_field tools.mpv 5)" 'mpv handler registration'
test_assert_equal mpv "$(task_field tools.mpv 6)" 'mpv package argument'
test_assert_equal task_install_tool "$(task_field tools.translate-shell 5)" 'translate-shell handler registration'
test_assert_equal translate-shell "$(task_field tools.translate-shell 6)" 'translate-shell package argument'
test_assert_equal task_install_tool "$(task_field tools.rclone 5)" 'rclone handler registration'
test_assert_equal rclone "$(task_field tools.rclone 6)" 'rclone package argument'
test_assert task-exists task_exists config.zellij.config
if task_exists config.not-real; then
	test_fail 'unknown task unexpectedly exists'
fi
test_assert_equal task_noop "$(task_field projects 5)" 'projects root handler'
test_assert_equal - "$(task_field projects 2)" 'projects root parent'
test_assert_equal task_install_tool "$(task_field tools.python 5)" 'Python handler registration'
test_assert_equal python "$(task_field tools.python 6)" 'Python package argument'
test_assert_equal task_install_tool "$(task_field tools.node 5)" 'Node.js handler registration'
test_assert_equal node "$(task_field tools.node 6)" 'Node.js package argument'
test_assert_equal task_install_tool "$(task_field tools.go 5)" 'Go handler registration'
test_assert_equal go "$(task_field tools.go 6)" 'Go package argument'
test_assert_equal task_install_tool "$(task_field tools.rust 5)" 'Rust handler registration'
test_assert_equal rust "$(task_field tools.rust 6)" 'Rust package argument'
test_assert_equal task_install_tool "$(task_field tools.java 5)" 'Java handler registration'
test_assert_equal java "$(task_field tools.java 6)" 'Java package argument'
test_assert_equal task_install_tool "$(task_field tools.c-cpp 5)" 'C/C++ handler registration'
test_assert_equal c-cpp "$(task_field tools.c-cpp 6)" 'C/C++ package argument'
printf 'Task registry tests passed.\n'
