#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
. "$script_dir/lib/assertions.sh"
. "$script_dir/lib/fixtures.sh"
install_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
runner=$install_root/install.sh
tmp=$(test_fixture_create)
. "$script_dir/lib/fixtures.sh"
trap 'test_fixture_cleanup "$tmp"' EXIT HUP INT TERM
mkdir -p "$tmp/home" "$tmp/config" "$tmp/state"
export HOME=$tmp/home
export XDG_CONFIG_HOME=$tmp/config
export XDG_STATE_HOME=$tmp/state

sh "$runner" --task config.tmux --dry-run > "$tmp/tmux"
test_assert_contains "$tmp/tmux" 'Set up tmux'
test_assert_contains "$tmp/tmux" 'Install or verify TPM'
test_assert_contains "$tmp/tmux" 'Deploy tmux configuration'

sh "$runner" --task config.tmux --skip config.tmux.tpm --dry-run > "$tmp/tmux-without-tpm"
test_assert_contains "$tmp/tmux-without-tpm" 'Deploy tmux configuration'
test_assert_not_contains "$tmp/tmux-without-tpm" 'Install or verify TPM'

sh "$runner" --task config.fish --skip config.fish.chroot --dry-run > "$tmp/fish-without-chroot"
test_assert_contains "$tmp/fish-without-chroot" 'Deploy Fish configuration'
test_assert_not_contains "$tmp/fish-without-chroot" 'Termux chroot'

if sh "$runner" --task config.tmux --skip environment.preflight --dry-run > "$tmp/invalid-selection" 2>&1; then
	test_fail 'selection accepted a skipped required dependency'
fi

printf 'Task selection tests passed.\\n'
