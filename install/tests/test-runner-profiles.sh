#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
. "$script_dir/lib/assertions.sh"
. "$script_dir/lib/fixtures.sh"
install_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
runner=$install_root/install.sh
concord_installer=$install_root/actions/install-concord.sh
tmp=$(test_fixture_create)
trap 'test_fixture_cleanup "$tmp"' EXIT HUP INT TERM
mkdir -p "$tmp/home" "$tmp/config" "$tmp/state" "$tmp/prefix" "$tmp/bin"
printf '#!/bin/sh\\nexit 0\\n' > "$tmp/bin/pkg"
chmod 755 "$tmp/bin/pkg"
export PATH="$tmp/bin:$PATH"
export PREFIX=$tmp/prefix
export HOME=$tmp/home
export XDG_CONFIG_HOME=$tmp/config
export XDG_STATE_HOME=$tmp/state

UI_WIDTH=160 sh "$install_root/../dotfiles" list profiles > "$tmp/profiles"
test_assert_contains "$tmp/profiles" 'Includes: environment config.fish config.zellij tools.zellij config.termux'
test_assert_contains "$tmp/profiles" 'tools.fzf'
test_assert_contains "$tmp/profiles" 'Excludes: all other registered tasks'
test_assert_contains "$tmp/profiles" 'default'
test_assert_contains "$tmp/profiles" 'Excludes: none'

sh "$runner" --platform termux --dry-run > "$tmp/automatic"
test_assert_contains "$tmp/automatic" 'Profile: default'
test_assert_contains "$tmp/automatic" 'Clone personal Git projects'
test_assert_contains "$tmp/automatic" 'Install Android SDK'

sh "$runner" --profile default --platform termux --dry-run > "$tmp/default"
test_assert_contains "$tmp/default" 'Install Android SDK'
test_assert_contains "$tmp/default" 'Install Concord'
test_assert_contains "$tmp/default" 'Deploy Zellij configuration'

sh "$runner" -p minimal --platform termux --dry-run > "$tmp/minimal"
test_assert_contains "$tmp/minimal" 'Clone personal Git projects'
test_assert_contains "$tmp/minimal" 'Install Python with pip and virtual-environment support'
test_assert_contains "$tmp/minimal" 'Install C/C++ compilers and build tools'
test_assert_not_contains "$tmp/minimal" 'Deploy Concord configuration'
test_assert_not_contains "$tmp/minimal" 'Install Android SDK'
test_assert_not_contains "$tmp/minimal" 'Install Concord'

sh "$runner" --task tools.python --platform termux --dry-run > "$tmp/task-only"
test_assert_contains "$tmp/task-only" 'Install Python with pip and virtual-environment support'
test_assert_not_contains "$tmp/task-only" 'Install Android SDK'
test_assert_not_contains "$tmp/task-only" 'Clone personal Git projects'

sh "$runner" -p slim --platform termux --dry-run > "$tmp/slim"
test_assert_contains "$tmp/slim" 'Clone personal Git projects'
for excluded in 'Install Android SDK' 'Install Concord' 'Install FFmpeg' 'Install mpv' 'Install rclone' 'Install a Java development kit' 'Install Go' 'Install Rust and Cargo' 'Install C/C++ compilers and build tools'; do
	test_assert_not_contains "$tmp/slim" "$excluded"
done

sh "$runner" -p slim -i tools.android-sdk --platform termux --dry-run > "$tmp/slim-android"
test_assert_contains "$tmp/slim-android" 'Install Android SDK'
test_assert_not_contains "$tmp/slim-android" 'Install FFmpeg'

sh "$runner" -p super-slim --platform termux --dry-run > "$tmp/super-slim"
for included in 'Install Fish shell' 'Install Zellij' 'Install Zellij status bar plugin' 'Install lsd' 'Install less pager' 'Install Lynx text browser' 'Install fzf' 'Install Termux:API command-line tools' 'Install Termux chroot support' 'Deploy Fish configuration' 'Deploy Zellij configuration' 'Deploy Termux settings' 'Install JetBrainsMono Nerd Font Regular'; do
	test_assert_contains "$tmp/super-slim" "$included"
done
for excluded in 'Clone personal Git projects' 'Install Neovim' 'Install Python with pip and virtual-environment support' 'Install GitHub CLI' 'Install Android SDK' 'Install Concord' 'Install Firefox' 'Install Browsh' 'Install FFmpeg' 'Install mpv' 'Install rclone' 'Install a Java development kit' 'Install Go' 'Install Rust and Cargo' 'Install C/C++ compilers and build tools'; do
	test_assert_not_contains "$tmp/super-slim" "$excluded"
done

if sh "$runner" --profile missing --dry-run > "$tmp/invalid" 2>&1; then
	test_fail 'unknown profile unexpectedly succeeded'
fi

PREFIX=$tmp/prefix HOME=$tmp/home sh "$concord_installer" --platform termux --non-interactive > "$tmp/concord-skip"
test_assert_contains "$tmp/concord-skip" 'Skipping the Termux Concord source build'
test_assert_not_contains "$tmp/concord-skip" 'Installing Concord build dependencies'

printf 'Installation profile tests passed.\n'
