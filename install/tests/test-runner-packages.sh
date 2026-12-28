#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
. "$script_dir/lib/assertions.sh"
install_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
repo_root=$(CDPATH= cd -- "$install_root/.." && pwd -P)
. "$install_root/lib/packages.sh"
. "$install_root/tasks/handlers/tools.sh"

ui_info() { :; }
ui_warning() { :; }
task_install_tool() { task_install_tool_called=$1; }
platform=linux
task_install_termux_api
test_assert_equal '' "${task_install_tool_called:-}" 'Termux API task skips other platforms'
platform=termux
task_install_termux_api
test_assert_equal termux-api "$task_install_tool_called" 'Termux API task installs its package'

platform=termux
test_assert_equal fzf "$(package_catalog_lookup fzf pkg)" 'Termux fzf mapping'
test_assert_equal fd "$(package_catalog_lookup fd pkg)" 'Termux fd mapping'
test_assert_equal jq "$(package_catalog_lookup jq pkg)" 'Termux jq mapping'
test_assert_equal ripgrep "$(package_catalog_lookup ripgrep pkg)" 'Termux ripgrep mapping'
test_assert_equal rsync "$(package_catalog_lookup rsync pkg)" 'Termux rsync mapping'
test_assert_equal lazygit "$(package_catalog_lookup lazygit pkg)" 'Termux lazygit mapping'
test_assert_equal lsd "$(package_catalog_lookup lsd pkg)" 'Termux lsd mapping'
test_assert_equal qalc "$(package_catalog_lookup qalculate pkg)" 'Termux Qalculate package mapping'
test_assert_equal less "$(package_catalog_lookup less pkg)" 'Termux less mapping'
test_assert_equal lynx "$(package_catalog_lookup lynx pkg)" 'Termux Lynx mapping'
test_assert_equal htop "$(package_catalog_command htop pkg)" 'Termux htop executable mapping'
test_assert_equal lsof "$(package_catalog_command lsof pkg)" 'Termux lsof executable mapping'
test_assert_equal ruff "$(package_catalog_command ruff pkg)" 'Termux Ruff executable mapping'
test_assert_equal ffmpeg "$(package_catalog_command ffmpeg pkg)" 'Termux FFmpeg executable mapping'
test_assert_equal exiftool "$(package_catalog_command exiftool pkg)" 'Termux ExifTool executable mapping'
test_assert_equal mpv "$(package_catalog_command mpv pkg)" 'Termux mpv executable mapping'
test_assert_equal trans "$(package_catalog_command translate-shell pkg)" 'Termux translate-shell executable mapping'
test_assert_equal rclone "$(package_catalog_command rclone pkg)" 'Termux rclone executable mapping'
test_assert_equal neovim "$(package_catalog_lookup neovim pkg)" 'Termux Neovim mapping'
test_assert_equal firefox "$(package_catalog_lookup firefox pkg)" 'Termux Firefox mapping'
test_assert_equal browsh "$(package_catalog_lookup browsh pkg)" 'Termux Browsh mapping'
test_assert_equal termux-battery-status "$(package_catalog_command termux-api pkg)" 'Termux API command mapping'
test_assert_equal termux-api "$(package_catalog_lookup termux-api pkg)" 'Termux API package mapping'

platform=linux
test_assert_equal fd-find "$(package_catalog_lookup fd apt-get)" 'Debian fd package mapping'
test_assert_equal fdfind "$(package_catalog_command fd apt-get)" 'Debian fd executable mapping'
test_assert_equal rg "$(package_catalog_command ripgrep apt-get)" 'Debian ripgrep executable mapping'
test_assert_equal lazygit "$(package_catalog_lookup lazygit dnf)" 'Fedora lazygit mapping'
test_assert_equal fd "$(package_catalog_lookup fd pacman)" 'Arch fd mapping'
test_assert_equal qalc "$(package_catalog_lookup qalculate apt-get)" 'Debian Qalculate mapping'
test_assert_equal libqalculate "$(package_catalog_lookup qalculate pacman)" 'Arch Qalculate mapping'
test_assert_equal ruff "$(package_catalog_lookup ruff apt-get)" 'Debian Ruff mapping'
test_assert_equal libimage-exiftool-perl "$(package_catalog_lookup exiftool apt-get)" 'Debian ExifTool mapping'
test_assert_equal trans "$(package_catalog_command translate-shell apt-get)" 'Debian translate-shell executable mapping'
test_assert_equal rclone "$(package_catalog_lookup rclone pacman)" 'Arch rclone mapping'
test_assert_equal less "$(package_catalog_lookup less apt-get)" 'Debian less mapping'
test_assert_equal lynx "$(package_catalog_lookup lynx pacman)" 'Arch Lynx mapping'

platform=macos
test_assert_equal lsd "$(package_catalog_lookup lsd brew)" 'Homebrew lsd mapping'
test_assert_equal '--cask,firefox' "$(package_catalog_lookup firefox brew)" 'macOS Firefox package arguments'

platform=freebsd
test_assert_equal rsync "$(package_catalog_lookup rsync pkg)" 'FreeBSD rsync mapping'

platform=openbsd
test_assert_equal rsync "$(package_catalog_lookup rsync pkg_add)" 'OpenBSD rsync mapping'
if package_catalog_lookup lazygit pkg_add; then
	test_fail 'unsupported OpenBSD lazygit mapping unexpectedly resolved'
fi

if package_catalog_lookup unsupported-tool pkg; then
	test_fail 'unsupported package mapping unexpectedly resolved'
fi
platform=termux
test_assert_equal python3 "$(package_catalog_command python pkg)" 'Termux Python executable mapping'
test_assert_equal python,python-pip "$(package_catalog_lookup python pkg)" 'Termux Python and pip packages'
test_assert_equal nodejs-lts,npm "$(package_catalog_lookup node pkg)" 'Termux Node.js LTS packages'
test_assert_equal golang "$(package_catalog_lookup go pkg)" 'Termux Go package mapping'
test_assert_equal rust "$(package_catalog_lookup rust pkg)" 'Termux Rust package mapping'
test_assert_equal openjdk-21 "$(package_catalog_lookup java pkg)" 'Termux JDK package mapping'
test_assert_equal build-essential,cmake "$(package_catalog_lookup c-cpp pkg)" 'Termux C/C++ toolchain packages'
platform=linux
test_assert_equal python3,python3-venv,python3-pip "$(package_catalog_lookup python apt-get)" 'Debian Python development packages'
test_assert_equal python,python-pip "$(package_catalog_lookup python pacman)" 'Arch Python development packages'
test_assert_equal nodejs,npm "$(package_catalog_lookup node apt-get)" 'Debian Node.js packages'
test_assert_equal golang-go "$(package_catalog_lookup go apt-get)" 'Debian Go package mapping'
test_assert_equal rustc,cargo "$(package_catalog_lookup rust apt-get)" 'Debian Rust packages'
test_assert_equal default-jdk "$(package_catalog_lookup java apt-get)" 'Debian JDK package mapping'
test_assert_equal build-essential,cmake,pkg-config "$(package_catalog_lookup c-cpp apt-get)" 'Debian C/C++ toolchain packages'
printf 'Package catalog tests passed.\n'
