#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
install_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
repo_root=$(CDPATH= cd -- "$install_root/.." && pwd -P)
installer=$install_root/actions/install-android-sdk.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM

export HOME=$tmp/home
export UI_WIDTH=120
export XDG_DATA_HOME=$tmp/xdg-data
export XDG_STATE_HOME=$HOME/.local/state
mkdir -p "$HOME"

case "$(uname -s):$(uname -m)" in
	Linux:aarch64|Linux:arm64)
		if [ -n "${TERMUX_VERSION:-}" ] || [ -n "${TERMUX_CHROOT:-}" ] ||
			{ [ -n "${PREFIX:-}" ] && command -v pkg >/dev/null 2>&1; }; then
			host_platform=termux
		else
			host_platform=unsupported
		fi
		;;
	Linux:x86_64|Linux:amd64) host_platform=linux ;;
	Darwin:arm64|Darwin:aarch64|Darwin:x86_64|Darwin:amd64) host_platform=macos ;;
	*) host_platform=unsupported ;;
esac

sdk_root=$HOME/.local/share/android-sdk

grep -Fq 'pkg install -y android-tools aapt aapt2 apksigner d8 clang ndk-sysroot openjdk-21 curl unzip' "$installer"

if [ "$host_platform" = unsupported ]; then
	if sh "$installer" --platform freebsd --dry-run > "$tmp/unsupported" 2>&1; then
		printf 'Unsupported host architecture accepted Android SDK installation.\n' >&2
		exit 1
	fi
	grep -q 'not available for' "$tmp/unsupported"
	printf 'Android SDK installer tests passed.\n'
	exit 0
else
	sh "$installer" --platform "$host_platform" --dry-run > "$tmp/dry-run"
	grep -Fq "Destination: $sdk_root" "$tmp/dry-run"
	if [ "$host_platform" = termux ]; then
		grep -q 'Termux-native Android tools' "$tmp/dry-run"
		grep -q 'Clang with ndk-sysroot (ARM64)' "$tmp/dry-run"
	else
		grep -q 'Android CLI host:' "$tmp/dry-run"
		grep -q 'NDK 27.0.12077973' "$tmp/dry-run"
	fi
	grep -Fq "ui_info 'No PATH entries or Android environment variables will be changed.'" "$installer"
	if sh "$installer" --platform freebsd --dry-run > "$tmp/unsupported-platform" 2>&1; then
		printf 'Unsupported BSD platform accepted Android SDK installation.\n' >&2
		exit 1
	fi
	grep -q 'not available for freebsd' "$tmp/unsupported-platform"
	[ ! -e "$sdk_root" ] || {
		printf 'Android SDK dry-run created its destination.\n' >&2
		exit 1
	}
	[ ! -e "$XDG_DATA_HOME/android-sdk" ] || {
		printf 'Android SDK ignored its common hidden location in favor of XDG_DATA_HOME.\n' >&2
		exit 1
	}

	if sh "$installer" --platform "$host_platform" --non-interactive > "$tmp/non-interactive" 2>&1; then
		printf 'Non-interactive Android SDK installation should require license review.\n' >&2
		exit 1
	fi
	grep -q 'requires interactive review of Android SDK licenses' "$tmp/non-interactive"
	[ ! -e "$sdk_root" ] || {
		printf 'Non-interactive installation created an SDK directory before license review.\n' >&2
		exit 1
	}
fi

mkdir -p "$sdk_root"
printf 'user data\n' > "$sdk_root/keep.txt"
if sh "$installer" --platform "$host_platform" --dry-run > "$tmp/unmanaged" 2>&1; then
	printf 'An existing unmanaged Android SDK destination was accepted.\n' >&2
	exit 1
fi
grep -q 'destination already exists and is not managed' "$tmp/unmanaged"
[ "$(cat "$sdk_root/keep.txt")" = 'user data' ]

if sh "$installer" --remove-managed > "$tmp/remove-unmanaged" 2>&1; then :; else
	printf 'Removing an unmanaged Android SDK directory should be harmless.\n' >&2
	exit 1
fi
[ "$(cat "$sdk_root/keep.txt")" = 'user data' ]
rm -rf "$sdk_root"

mkdir -p "$sdk_root"
printf 'managed_by=dotfiles-android-sdk\nlayout=1\n' > "$sdk_root/.dotfiles-managed"
printf 'preserve until explicit removal\n' > "$sdk_root/keep.txt"
sh "$installer" --remove-managed --dry-run > "$tmp/remove-dry-run"
grep -q 'Would remove the managed Android SDK' "$tmp/remove-dry-run"
[ -f "$sdk_root/keep.txt" ]
sh "$installer" --remove-managed --backup > "$tmp/remove-backup"
[ ! -e "$sdk_root" ]
find "$HOME/.local/state/dotfiles/backups" -type f -name keep.txt | grep -q .

printf 'Android SDK installer tests passed.\n'
