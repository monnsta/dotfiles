#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd -P)
. "$script_dir/lib/assertions.sh"

config=$repo_root/config/zellij/config.kdl
layout=$repo_root/config/zellij/layouts/default.kdl
help_script=$repo_root/config/zellij/scripts/help.sh
plugin_installer=$repo_root/install/actions/install-zellij-status.sh

sh -n "$help_script"
sh -n "$plugin_installer"

test_assert_contains "$config" 'default_layout "default"'
test_assert_contains "$config" 'shared {'
test_assert_contains "$config" 'bind "F1"'
test_assert_contains "$config" 'Run "sh" "-c"'
test_assert_contains "$config" 'floating true'
test_assert_contains "$layout" 'format_left "{command_cwd}"'
test_assert_contains "$layout" 'format_right "{datetime}"'
test_assert_contains "$layout" 'datetime_timezone "Asia/Kolkata"'
test_assert_contains "$layout" 'format_left "{mode} {tabs}"'
test_assert_contains "$layout" 'format_right "{command_help}"'
test_assert_contains "$layout" 'command_help_clickaction'
test_assert_contains "$layout" 'file:~/.local/share/zellij/plugins/zjstatus.wasm'
test_assert_not_contains "$layout" 'git_branch'

plugin_count=$(grep -c 'plugin location="file:~/.local/share/zellij/plugins/zjstatus.wasm"' "$layout")
test_assert_equal 2 "$plugin_count" 'two status bars use the same pinned plugin'

test_assert_contains "$help_script" 'Ctrl g'
test_assert_contains "$help_script" 'Ctrl p'
test_assert_contains "$help_script" 'Ctrl t'
test_assert_contains "$help_script" 'Ctrl n'
test_assert_contains "$help_script" 'Ctrl h'
test_assert_contains "$help_script" 'Ctrl s'
test_assert_contains "$help_script" 'Ctrl o'
test_assert_contains "$help_script" 'double-click'
test_assert_contains "$help_script" 'zellij action switch-mode "$mode"'

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
mkdir -p "$tmp/home"
HOME=$tmp/home sh "$plugin_installer" --dry-run > "$tmp/plugin-dry-run"
test_assert_contains "$tmp/plugin-dry-run" 'zjstatus v0.25.0'
test_assert_contains "$tmp/plugin-dry-run" "$tmp/home/.local/share/zellij/plugins/zjstatus.wasm"
test_assert_contains "$tmp/plugin-dry-run" '282ceab219e56e1908c9fac33907241fe6c3e1ef7d85faab3e5f438cef87b8fe'

printf 'Zellij status UI tests passed.\n'
