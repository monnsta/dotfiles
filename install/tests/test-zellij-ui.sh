#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd -P)
. "$script_dir/lib/assertions.sh"

config=$repo_root/config/zellij/config.kdl
layout=$repo_root/config/zellij/layouts/default.kdl
registry=$repo_root/install/tasks/registry.tsv
plugin_installer=$repo_root/install/actions/install-zellij-status.sh

sh -n "$plugin_installer"

test_assert_contains "$config" 'default_layout "default"'
test_assert_contains "$config" 'compact-bar location="zellij:bars"'
test_assert_contains "$config" 'role "compact-bar"'
test_assert_contains "$config" 'tooltip "F1"'
test_assert_not_contains "$config" 'bind "F1"'
test_assert_not_contains "$config" 'help.sh'
test_assert_not_contains "$config" 'floating true'

test_assert_contains "$layout" 'format_left "{command_cwd}"'
test_assert_contains "$layout" 'format_right "{command_sessions}"'
test_assert_contains "$layout" 'command_sessions_clickaction'
test_assert_contains "$layout" 'zellij:session-manager --floating'
test_assert_contains "$layout" 'plugin location="compact-bar"'
test_assert_not_contains "$layout" 'command_help'
test_assert_not_contains "$layout" 'datetime'
test_assert_not_contains "$layout" 'format_left "{mode} {tabs}"'
test_assert_not_contains "$layout" '{index}:{name}'
test_assert_not_contains "$layout" 'git_branch'
test_assert_not_contains "$layout" 'cwd #[fg='
test_assert_not_contains "$layout" 'fzf'
test_assert_not_contains "$registry" 'config.zellij config Set up Zellij configuration tools.zellij tools.fzf'
test_assert_not_contains "$registry" 'config.zellij.config config.zellij Deploy Zellij configuration tools.zellij tools.fzf'

plugin_count=$(grep -c 'plugin location="file:~/.local/share/zellij/plugins/zjstatus.wasm"' "$layout")
test_assert_equal 1 "$plugin_count" 'one custom status row uses the pinned plugin'

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
mkdir -p "$tmp/home"
HOME=$tmp/home sh "$plugin_installer" --dry-run > "$tmp/plugin-dry-run"
test_assert_contains "$tmp/plugin-dry-run" 'zjstatus v0.25.0'
test_assert_contains "$tmp/plugin-dry-run" "$tmp/home/.local/share/zellij/plugins/zjstatus.wasm"
test_assert_contains "$tmp/plugin-dry-run" '282ceab219e56e1908c9fac33907241fe6c3e1ef7d85faab3e5f438cef87b8fe'

printf 'Zellij status UI tests passed.\n'
