#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
. "$script_dir/lib/assertions.sh"
install_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
repo_root=$(CDPATH= cd -- "$install_root/.." && pwd -P)
. "$install_root/lib/packages.sh"

platform=termux
test_assert_equal neovim "$(package_catalog_lookup neovim pkg)" 'Termux Neovim mapping'
test_assert_equal firefox "$(package_catalog_lookup firefox pkg)" 'Termux Firefox mapping'
test_assert_equal browsh "$(package_catalog_lookup browsh pkg)" 'Termux Browsh mapping'

platform=linux
test_assert_equal qalc "$(package_catalog_lookup qalculate apt-get)" 'Debian Qalculate mapping'
test_assert_equal libqalculate "$(package_catalog_lookup qalculate pacman)" 'Arch Qalculate mapping'

platform=macos
test_assert_equal '--cask,firefox' "$(package_catalog_lookup firefox brew)" 'macOS Firefox package arguments'

if package_catalog_lookup unsupported-tool pkg; then
	test_fail 'unsupported package mapping unexpectedly resolved'
fi
printf 'Package catalog tests passed.\\n'
