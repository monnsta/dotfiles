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
prefix=${PREFIX:-}

sdk_root=$HOME/.local/share/android-sdk
sdk_parent=$HOME/.local/share
marker_path=$sdk_root/.dotfiles-managed
gradle_dir=$HOME/.gradle
gradle_properties=$gradle_dir/gradle.properties
gradle_created_marker=$sdk_root/.dotfiles-gradle-properties-created
aapt2_sdk_path=$sdk_root/build-tools/37.0.0/aapt2
path_exists() { [ -e "$1" ] || [ -L "$1" ]; }

marker_is_valid() {
	[ -d "$sdk_root" ] &&
		[ ! -L "$sdk_root" ] &&
		[ -f "$marker_path" ] &&
		[ ! -L "$marker_path" ] &&
		grep -qx 'managed_by=dotfiles-android-sdk' "$marker_path" &&
		grep -qx 'layout=1' "$marker_path"
}

gradle_override_values_compatible() {
	awk -v sdk="$aapt2_sdk_path" -v prefix="$prefix/bin/aapt2" '
		/^[[:space:]]*android\.aapt2FromMavenOverride[[:space:]]*=/ {
			value = $0
			sub(/^[[:space:]]*android\.aapt2FromMavenOverride[[:space:]]*=[[:space:]]*/, "", value)
			sub(/[[:space:]]+$/, "", value)
			if (value != sdk && value != prefix) invalid = 1
		}
		END { exit invalid }
	' "$gradle_properties"
}

check_gradle_override() {
	if ! path_exists "$gradle_properties"; then
		return 0
	fi
	if [ -L "$gradle_properties" ] || [ ! -f "$gradle_properties" ]; then
		ui_error "Gradle properties is not a regular file; refusing to change it: $gradle_properties"
		return 1
	fi

	begin_count=$(grep -Fc '# BEGIN dotfiles-managed Android SDK' "$gradle_properties" || :)
	end_count=$(grep -Fc '# END dotfiles-managed Android SDK' "$gradle_properties" || :)
	if [ "$begin_count" -ne "$end_count" ] || [ "$begin_count" -gt 1 ]; then
		ui_error "The managed Gradle settings block is incomplete or duplicated: $gradle_properties"
		return 1
	fi
	if ! gradle_override_values_compatible; then
		ui_error 'A different android.aapt2FromMavenOverride is already configured in Gradle.'
		ui_detail "Review $gradle_properties before installing this SDK."
		return 1
	fi
}

remove_gradle_override() {
	[ -f "$gradle_properties" ] && [ ! -L "$gradle_properties" ] || return 0
	begin_marker='# BEGIN dotfiles-managed Android SDK'
	end_marker='# END dotfiles-managed Android SDK'
	begin_count=$(grep -Fc "$begin_marker" "$gradle_properties" || :)
	end_count=$(grep -Fc "$end_marker" "$gradle_properties" || :)

	[ "$begin_count" -eq 0 ] && [ "$end_count" -eq 0 ] && return 0
	[ "$begin_count" -eq 1 ] && [ "$end_count" -eq 1 ] || {
		ui_error "The managed Gradle settings block is incomplete or duplicated: $gradle_properties"
		return 1
	}

	temporary=$(mktemp "$gradle_dir/.gradle-properties.XXXXXX")
	if ! awk -v begin="$begin_marker" -v end="$end_marker" '
		$0 == begin {
			if (inside || found) invalid = 1
			inside = 1
			found++
			next
		}
		$0 == end {
			if (!inside) invalid = 1
			inside = 0
			closed++
			next
		}
		!inside { print }
		END {
			if (inside || invalid || found != 1 || closed != 1) exit 2
		}
	' "$gradle_properties" > "$temporary"; then
		rm -f "$temporary"
		ui_error "Could not safely remove the managed Gradle settings block: $gradle_properties"
		return 1
	fi
	mv "$temporary" "$gradle_properties"

	if [ -f "$gradle_created_marker" ] && ! grep -q '[^[:space:]]' "$gradle_properties"; then
		rm -f "$gradle_properties" "$gradle_created_marker"
		rmdir "$gradle_dir" 2>/dev/null || :
	fi
}

configure_gradle_override() {
	property_line=android.aapt2FromMavenOverride=$aapt2_sdk_path
	begin_marker='# BEGIN dotfiles-managed Android SDK'
	end_marker='# END dotfiles-managed Android SDK'

	if path_exists "$gradle_properties"; then
		[ -f "$gradle_properties" ] && [ ! -L "$gradle_properties" ] || {
			ui_error "Gradle properties is not a regular file; refusing to change it: $gradle_properties"
			return 1
		}
		if grep -Fqx "$property_line" "$gradle_properties"; then
			return 0
		fi
		if grep -Eq '^[[:space:]]*android\.aapt2FromMavenOverride[[:space:]]*=' "$gradle_properties"; then
			if gradle_override_values_compatible; then
				ui_info 'Gradle already has a compatible Termux AAPT2 override.'
				return 0
			fi
			ui_error 'A different android.aapt2FromMavenOverride is already configured in Gradle.'
			ui_detail "Review $gradle_properties before building."
			return 1
		fi
	fi

	mkdir -p "$gradle_dir"
	temporary=$(mktemp "$gradle_dir/.gradle-properties.XXXXXX")
	created=0
	if [ -f "$gradle_properties" ]; then
		cp -p "$gradle_properties" "$temporary"
	else
		: > "$temporary"
		created=1
	fi
	[ ! -s "$temporary" ] || printf '\n' >> "$temporary"
	{
		printf '%s\n' "$begin_marker"
		printf '%s\n' "$property_line"
		printf '%s\n' "$end_marker"
	} >> "$temporary"
	mv "$temporary" "$gradle_properties"
	if [ "$created" -eq 1 ]; then
		printf 'yes\n' > "$gradle_created_marker"
	fi
}

link_termux_tool() {
	tool=$1
	destination_dir=$2
	source_path=$prefix/bin/$tool
	target_path=$destination_dir/$tool

	[ -x "$source_path" ] || {
		ui_error "Required Termux tool is missing or not executable: $source_path"
		return 1
	}
	[ ! -d "$target_path" ] || {
		ui_error "Cannot replace a directory with an SDK tool link: $target_path"
		return 1
	}

	temporary=$target_path.dotfiles.$$
	rm -f "$temporary"
	ln -s "$source_path" "$temporary"
	mv -f "$temporary" "$target_path"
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
		ui_detail 'The managed Gradle AAPT2 override will also be removed.'
		exit 0
	fi
	remove_gradle_override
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
	termux:aarch64|termux:arm64) android_host=termux ;;
	linux:x86_64|linux:amd64) android_host=linux-x86_64 ;;
	macos:arm64|macos:aarch64) android_host=macos-arm64 ;;
	macos:x86_64|macos:amd64) android_host=macos-x86_64 ;;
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
			ui_info 'SDK tools: ARM64 adb, fastboot, aapt, aapt2, aidl, zipalign, apksigner, and d8'
			ui_info 'SDK packages: command-line tools, platform-tools, Build Tools 37.0.0, and Android platforms 33/35/36/37'
			ui_info 'Termux packages: android-tools aapt aapt2 apksigner d8 openjdk-21 curl unzip'
			ui_info 'Gradle AAPT2 compatibility is configured in ~/.gradle/gradle.properties.'
			ui_info 'The Google NDK is not installed; native C/C++ builds need a separate toolchain.'
			;;
		*)
			ui_info "Android CLI host: $android_host"
			ui_info 'SDK packages: command-line tools, platform-tools, platforms 33/35/36, Build Tools 34/35/36, and NDK 27.0.12077973'
			;;
	esac
	ui_info 'No PATH entries, Android environment variables, or shell configuration will be changed.'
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
	[ -n "$prefix" ] && [ -d "$prefix/bin" ] || {
		ui_error 'Termux PREFIX is not set to a valid installation directory.'
		exit 1
	}
	check_gradle_override
	ui_info 'Installing native Android build tools and Java for Termux.'
	pkg install -y android-tools aapt aapt2 openjdk-21 curl unzip
	for required in adb fastboot aapt aapt2 aidl zipalign java curl unzip; do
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
		archive_url=https://dl.google.com/android/repository/commandlinetools-linux-9123335_latest.zip
		archive_sha=0bebf59339eaa534f4217f8aa0972d14dc49e7207be225511073c661ae01da0a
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
	ui_info 'Installing Android platforms, platform-tools, and Build Tools 37.0.0.'
	ANDROID_USER_HOME="$sdk_root/.android" "$sdkmanager" --sdk_root="$sdk_root" --install \
		'platform-tools' \
		'build-tools;37.0.0' \
		'platforms;android-33' \
		'platforms;android-35' \
		'platforms;android-36' \
		'platforms;android-37'

	pkg install -y apksigner d8
	for required in apksigner d8; do
		command -v "$required" >/dev/null 2>&1 || {
			ui_error "Required Termux command is unavailable after package installation: $required"
			exit 1
		}
	done

	build_tools_dir=$sdk_root/build-tools/37.0.0
	platform_tools_dir=$sdk_root/platform-tools
	[ -d "$build_tools_dir" ] && [ ! -L "$build_tools_dir" ] || {
		ui_error "Android Build Tools 37.0.0 were not installed correctly: $build_tools_dir"
		exit 1
	}
	[ -d "$platform_tools_dir" ] && [ ! -L "$platform_tools_dir" ] || {
		ui_error "Android Platform Tools were not installed correctly: $platform_tools_dir"
		exit 1
	}
	[ -f "$build_tools_dir/source.properties" ] &&
		[ -f "$build_tools_dir/lib/d8.jar" ] &&
		[ -f "$build_tools_dir/lib/apksigner.jar" ] || {
			ui_error 'The Android Build Tools package is missing required Java components.'
			exit 1
		}
	[ -f "$sdk_root/platforms/android-37/android.jar" ] || {
		ui_error 'The Android 37 platform package was not installed correctly.'
		exit 1
	}

	for tool in aapt aapt2 aidl zipalign apksigner d8; do
		link_termux_tool "$tool" "$build_tools_dir"
	done
	for tool in adb fastboot; do
		link_termux_tool "$tool" "$platform_tools_dir"
	done

	for required in aapt aapt2 aidl zipalign apksigner d8; do
		[ -x "$build_tools_dir/$required" ] || {
			ui_error "Android SDK tool is missing after setup: $build_tools_dir/$required"
			exit 1
		}
	done
	for required in adb fastboot; do
		[ -x "$platform_tools_dir/$required" ] || {
			ui_error "Android platform tool is missing after setup: $platform_tools_dir/$required"
			exit 1
		}
	done
	"$build_tools_dir/aapt" version >/dev/null
	"$build_tools_dir/aapt2" version >/dev/null
	"$build_tools_dir/apksigner" version >/dev/null
	"$build_tools_dir/d8" --version >/dev/null
	"$platform_tools_dir/adb" version >/dev/null
	configure_gradle_override

	ui_success "Android SDK build toolchain installed: $sdk_root"
	ui_detail 'Termux native tools are linked into the normal SDK build-tools and platform-tools directories.'
	ui_detail 'Gradle is configured to use the ARM64 AAPT2 binary; existing Android environment variables and shell configuration remain unchanged.'
	ui_detail 'The Google NDK is not installed. Standard Java/Kotlin APK builds are supported; projects using native C/C++ code need a separate NDK setup.'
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
