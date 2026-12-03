#!/bin/sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd -P)
. "$repo_root/install/lib/ui.sh"
. "$repo_root/install/lib/backup.sh"
ui_init

dry_run=0
remove_managed=0
backup_managed=0
non_interactive=0
platform=

while [ "$#" -gt 0 ]; do
	case "$1" in
		--dry-run) dry_run=1 ;;
		--remove-managed) remove_managed=1 ;;
		--backup) backup_managed=1 ;;
		--non-interactive) non_interactive=1 ;;
		--platform)
			[ "$#" -ge 2 ] || { ui_error '--platform requires a platform name.'; exit 2; }
			platform=$2
			shift
			;;
		*) ui_error "Usage: $0 [--platform NAME] [--dry-run] [--non-interactive] [--remove-managed] [--backup]"; exit 2 ;;
	esac
	shift
done

[ -n "${HOME:-}" ] || { ui_error 'HOME is not set.'; exit 1; }

sdk_root=$HOME/.local/share/android-sdk
sdk_parent=$HOME/.local/share
marker_path=$sdk_root/.dotfiles-managed
path_exists() { [ -e "$1" ] || [ -L "$1" ]; }

marker_is_valid() {
	[ -d "$sdk_root" ] &&
		[ ! -L "$sdk_root" ] &&
		[ -f "$marker_path" ] &&
		[ ! -L "$marker_path" ] &&
		grep -qx 'managed_by=dotfiles-android-sdk' "$marker_path" &&
		grep -qx 'layout=1' "$marker_path"
}

if [ "$remove_managed" -eq 1 ]; then
	if ! marker_is_valid; then
		ui_info 'No recognized dotfiles-managed Android SDK is installed.'
		exit 0
	fi
	if [ "$dry_run" -eq 1 ]; then
		if [ "$backup_managed" -eq 1 ]; then
			ui_info "Would back up the managed Android SDK: $sdk_root"
		else
			ui_info "Would remove the managed Android SDK: $sdk_root"
		fi
		exit 0
	fi
	if [ "$backup_managed" -eq 1 ]; then
		backup_move "$sdk_root" 'android-sdk'
	else
		rm -rf "$sdk_root"
		ui_success "Removed managed Android SDK: $sdk_root"
	fi
	exit 0
fi

if [ -z "$platform" ]; then
	if [ -n "${TERMUX_VERSION:-}" ] || [ -n "${TERMUX_CHROOT:-}" ] ||
		{ [ -n "${PREFIX:-}" ] && command -v pkg >/dev/null 2>&1; }; then
		platform=termux
	else
		case "$(uname -s)" in
			Linux) platform=linux ;;
			Darwin) platform=macos ;;
			FreeBSD) platform=freebsd ;;
			OpenBSD) platform=openbsd ;;
			*) ui_error "Unsupported operating system: $(uname -s)"; exit 1 ;;
		esac
	fi
fi

machine=$(uname -m)
case "$platform:$machine" in
	termux:aarch64|termux:arm64)
		android_host=termux
		;;
	linux:x86_64|linux:amd64)
		android_host=linux-x86_64
		;;
	macos:arm64|macos:aarch64)
		android_host=macos-arm64
		;;
	macos:x86_64|macos:amd64)
		android_host=macos-x86_64
		;;
	*)
		ui_error "Android SDK setup is not available for $platform on $machine."
		ui_detail 'Supported hosts are Termux ARM64, Linux x86_64, and macOS Intel or Apple Silicon.'
		exit 1
		;;
esac

if path_exists "$sdk_root"; then
	if [ -L "$sdk_root" ] || [ ! -d "$sdk_root" ] || ! marker_is_valid; then
		ui_error "The Android SDK destination already exists and is not managed by dotfiles: $sdk_root"
		ui_detail 'The installer will not overwrite, inspect, copy, or migrate an existing SDK.'
		exit 1
	fi
fi

if [ "$dry_run" -eq 1 ]; then
	ui_banner 'Android SDK installation'
	ui_info "Destination: $sdk_root"
	case "$android_host" in
		termux)
			ui_info 'Host tools: Termux-native adb, aapt, aapt2, zipalign, apksigner, and d8'
			ui_info 'Compiler: Termux Clang with ndk-sysroot (ARM64)'
			ui_info 'SDK packages: command-line tools and Android platforms 33, 35, and 36'
			ui_info 'Termux packages: android-tools aapt aapt2 zipalign apksigner d8 clang ndk-sysroot openjdk-21 curl unzip'
			;;
		*)
			ui_info "Android CLI host: $android_host"
			ui_info 'SDK packages: command-line tools, platform-tools, platforms 33/35/36, Build Tools 34/35/36, and NDK 27.0.12077973'
			;;
	esac
	ui_info 'No PATH entries or Android environment variables will be changed.'
	exit 0
fi

if [ "$non_interactive" -eq 1 ]; then
	ui_error 'Android SDK installation requires interactive review of Android SDK licenses.'
	ui_detail 'Run dotfiles install without --non-interactive to continue.'
	exit 1
fi

if [ "$android_host" = termux ]; then
	command -v pkg >/dev/null 2>&1 || {
		ui_error 'Termux package manager is unavailable.'
		exit 1
	}
	ui_info 'Installing native Termux Android tools and ARM64 build dependencies.'
	pkg install -y android-tools aapt aapt2 zipalign apksigner d8 clang ndk-sysroot openjdk-21 curl unzip
	for required in adb aapt aapt2 zipalign apksigner d8 clang java curl unzip; do
		command -v "$required" >/dev/null 2>&1 || {
			ui_error "Required Termux command is unavailable after package installation: $required"
			exit 1
		}
	done
	download_command=curl
else
	if command -v curl >/dev/null 2>&1; then
		download_command=curl
	elif command -v wget >/dev/null 2>&1; then
		download_command=wget
	else
		ui_error 'Android SDK download requires curl or wget.'
		exit 1
	fi
fi

mkdir -p "$sdk_parent" "$sdk_root"
if ! marker_is_valid; then
	marker_tmp=$marker_path.tmp.$$
	{
		printf 'managed_by=dotfiles-android-sdk\n'
		printf 'layout=1\n'
	} > "$marker_tmp"
	mv "$marker_tmp" "$marker_path"
fi

work_dir=$(mktemp -d "$sdk_root/.dotfiles-download.XXXXXX")
trap 'rm -rf "$work_dir"' EXIT HUP INT TERM

download_file() {
	source_url=$1
	output_path=$2
	if [ "$download_command" = curl ]; then
		curl -fL --retry 3 --output "$output_path" "$source_url"
	else
		wget --tries=3 --timeout=30 -O "$output_path" "$source_url"
	fi
}

if [ "$android_host" = termux ]; then
	sdkmanager=$sdk_root/cmdline-tools/latest/bin/sdkmanager
	if [ ! -x "$sdkmanager" ]; then
		if path_exists "$sdk_root/cmdline-tools/latest"; then
			ui_error "The command-line tools destination exists but is not usable: $sdk_root/cmdline-tools/latest"
			exit 1
		fi
		archive=$work_dir/commandlinetools.zip
		archive_url=https://dl.google.com/android/repository/commandlinetools-linux-15859902_latest.zip
		archive_sha=4e4c464f145a7512b57d088ac6c278c03c9eea610886b35a5e0804e74eedf583
		ui_info 'Downloading the official Android command-line tools.'
		download_file "$archive_url" "$archive"
		if command -v sha256sum >/dev/null 2>&1; then
			actual_sha=$(sha256sum "$archive" | awk '{ print $1 }')
		elif command -v shasum >/dev/null 2>&1; then
			actual_sha=$(shasum -a 256 "$archive" | awk '{ print $1 }')
		else
			ui_error 'A SHA-256 utility (sha256sum or shasum) is required to verify command-line tools.'
			exit 1
		fi
		[ "$actual_sha" = "$archive_sha" ] || {
			ui_error 'The Android command-line tools archive failed its SHA-256 check.'
			exit 1
		}
		mkdir -p "$work_dir/extract"
		unzip -q "$archive" -d "$work_dir/extract"
		[ -x "$work_dir/extract/cmdline-tools/bin/sdkmanager" ] || {
			ui_error 'The downloaded Android command-line tools archive has an unexpected layout.'
			exit 1
		}
		mkdir -p "$sdk_root/cmdline-tools"
		mv "$work_dir/extract/cmdline-tools" "$sdk_root/cmdline-tools/latest"
	fi

	ui_info 'Review and accept the Android SDK package licenses.'
	ANDROID_USER_HOME="$sdk_root/.android" "$sdkmanager" --sdk_root="$sdk_root" --licenses
	ui_info 'Installing Android platform packages 33, 35, and 36.'
	ANDROID_USER_HOME="$sdk_root/.android" "$sdkmanager" --sdk_root="$sdk_root" --install \
		'platforms;android-33' \
		'platforms;android-35' \
		'platforms;android-36'
	ui_success "Android SDK platforms installed: $sdk_root"
	ui_detail 'Termux-native Android tools are installed through pkg and remain under the Termux prefix.'
	ui_detail 'The Termux Clang/sysroot toolchain is ARM64-only; the Google NDK is not installed on this host.'
else
	case "$android_host" in
		linux-x86_64) android_url=https://dl.google.com/android/cli/latest/linux_x86_64/android ;;
		macos-arm64) android_url=https://dl.google.com/android/cli/latest/darwin_arm64/android ;;
		macos-x86_64) android_url=https://dl.google.com/android/cli/latest/darwin_x86_64/android ;;
	esac
	android_cli=$sdk_root/bin/android
	if [ ! -x "$android_cli" ]; then
		if path_exists "$android_cli"; then
			ui_error "The Android CLI destination exists but is not executable: $android_cli"
			exit 1
		fi
		mkdir -p "$sdk_root/bin"
		ui_info 'Downloading the official Android CLI.'
		download_file "$android_url" "$work_dir/android"
		chmod +x "$work_dir/android"
		mv "$work_dir/android" "$android_cli"
	fi
	ui_info 'Installing Android SDK packages. Review and accept each license prompt.'
	ANDROID_USER_HOME="$sdk_root/.android" "$android_cli" "--sdk=$sdk_root" sdk install \
		cmdline-tools/latest \
		platform-tools \
		platforms/android-33 \
		platforms/android-35 \
		platforms/android-36 \
		build-tools/34.0.0 \
		build-tools/35.0.0 \
		build-tools/36.0.0 \
		ndk/27.0.12077973
	ui_success "Android SDK installed: $sdk_root"
fi

ui_detail 'Existing Android SDK environment variables and shell configuration were left unchanged.'
