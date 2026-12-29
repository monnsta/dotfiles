#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
. "$script_dir/lib/assertions.sh"
. "$script_dir/lib/fixtures.sh"
install_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
runner=$install_root/install.sh
tmp=$(test_fixture_create)
trap 'test_fixture_cleanup "$tmp"' EXIT HUP INT TERM
mkdir -p "$tmp/home" "$tmp/config" "$tmp/state"
export HOME=$tmp/home
export XDG_CONFIG_HOME=$tmp/config
export XDG_STATE_HOME=$tmp/state

sh "$runner" --task config.zellij --dry-run > "$tmp/zellij"
test_assert_contains "$tmp/zellij" 'Set up Zellij configuration'
test_assert_contains "$tmp/zellij" 'Install Zellij status bar plugin'
test_assert_contains "$tmp/zellij" 'Deploy Zellij configuration'

sh "$runner" --task config.zellij --skip config.zellij.status-plugin --dry-run > "$tmp/zellij-without-status-plugin"
test_assert_not_contains "$tmp/zellij-without-status-plugin" 'Deploy Zellij configuration'
test_assert_not_contains "$tmp/zellij-without-status-plugin" 'Install Zellij status bar plugin'

sh "$runner" --task config.fish --skip config.fish.chroot --dry-run > "$tmp/fish-without-chroot"
test_assert_contains "$tmp/fish-without-chroot" 'Deploy Fish configuration'
test_assert_not_contains "$tmp/fish-without-chroot" 'Termux chroot'

if sh "$runner" --task config.zellij --skip environment.preflight --dry-run > "$tmp/invalid-selection" 2>&1; then
	test_fail 'selection accepted a skipped required dependency'
fi

printf 'Task selection tests passed.\\n'
