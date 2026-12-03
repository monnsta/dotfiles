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

grep -Fq 'pkg install -y android-tools aapt aapt2 openjdk-21 curl unzip' "$installer"
grep -Fq 'pkg install -y apksigner d8' "$installer"

if [ "$host_platform" = unsupported ]; then
	if sh "$installer" --platform freebsd --dry-run > "$tmp/unsupported" 2>&1; then
		printf 'Unsupported host architecture accepted Android SDK installation.\n' >&2
		exit 1
	fi
	grep -q 'not available for' "$tmp/unsupported"
	
termux_home=$tmp/termux-home
termux_prefix=$tmp/termux-prefix
mock_bin=$tmp/mock-bin
real_uname=$(command -v uname)
mkdir -p "$termux_home/.local/share/android-sdk/cmdline-tools/latest/bin" "$termux_home/android-sdk" "$termux_prefix/bin" "$mock_bin"
printf 'old SDK stays untouched\n' > "$termux_home/android-sdk/keep.txt"
printf 'managed_by=dotfiles-android-sdk\nlayout=1\n' > "$termux_home/.local/share/android-sdk/.dotfiles-managed"

cat > "$mock_bin/uname" <<'EOF'
#!/bin/sh
case "$1" in
	-s) printf 'Linux\n' ;;
	-m) printf 'aarch64\n' ;;
	*) exec "$REAL_UNAME" "$@" ;;
esac
EOF
cat > "$mock_bin/pkg" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$TERMUX_PKG_LOG"
EOF
cat > "$termux_home/.local/share/android-sdk/cmdline-tools/latest/bin/sdkmanager" <<'EOF'
#!/bin/sh
sdk_root=$HOME/.local/share/android-sdk
case " $* " in
	*' --install '*)
		mkdir -p "$sdk_root/build-tools/37.0.0/lib" "$sdk_root/platform-tools"
		for platform in 33 35 36 37; do
			mkdir -p "$sdk_root/platforms/android-$platform"
		done
		printf 'Pkg.Revision=37.0.0\n' > "$sdk_root/build-tools/37.0.0/source.properties"
		: > "$sdk_root/build-tools/37.0.0/lib/d8.jar"
		: > "$sdk_root/build-tools/37.0.0/lib/apksigner.jar"
		: > "$sdk_root/platforms/android-37/android.jar"
		for tool in aapt aapt2 aidl zipalign; do
			printf 'Google binary\n' > "$sdk_root/build-tools/37.0.0/$tool"
		done
		: > "$sdk_root/platform-tools/adb"
		;;
esac
EOF
chmod +x "$mock_bin/uname" "$mock_bin/pkg" "$termux_home/.local/share/android-sdk/cmdline-tools/latest/bin/sdkmanager"

for tool in adb fastboot aapt aapt2 aidl zipalign apksigner d8 java curl unzip; do
	printf '#!/bin/sh\nexit 0\n' > "$termux_prefix/bin/$tool"
	chmod +x "$termux_prefix/bin/$tool"
done

export REAL_UNAME=$real_uname
export TERMUX_PKG_LOG=$tmp/termux-pkg.log
run_mock_termux() {
	(
		export HOME=$termux_home
		export PREFIX=$termux_prefix
		export TERMUX_VERSION=1
		export PATH=$mock_bin:$termux_prefix/bin:$PATH
		sh "$installer" --platform termux "$@"
	)
}
run_mock_termux > "$tmp/termux-install"
build_tools_dir=$termux_home/.local/share/android-sdk/build-tools/37.0.0
platform_tools_dir=$termux_home/.local/share/android-sdk/platform-tools
for tool in aapt aapt2 aidl zipalign apksigner d8; do
	target=$build_tools_dir/$tool
	[ -L "$target" ] && [ "$(readlink "$target")" = "$termux_prefix/bin/$tool" ] || {
		printf 'Termux SDK tool was not linked correctly: %s\n' "$tool" >&2
		exit 1
	}
done
for tool in adb fastboot; do
	target=$platform_tools_dir/$tool
	[ -L "$target" ] && [ "$(readlink "$target")" = "$termux_prefix/bin/$tool" ] || {
		printf 'Termux platform tool was not linked correctly: %s\n' "$tool" >&2
		exit 1
	}
done
gradle_properties=$termux_home/.gradle/gradle.properties
grep -Fq "android.aapt2FromMavenOverride=$build_tools_dir/aapt2" "$gradle_properties"
[ "$(grep -Fc '# BEGIN dotfiles-managed Android SDK' "$gradle_properties")" -eq 1 ]
grep -q 'install -y apksigner d8' "$TERMUX_PKG_LOG"
grep -q 'old SDK stays untouched' "$termux_home/android-sdk/keep.txt"

run_mock_termux > "$tmp/termux-rerun"
[ "$(grep -Fc '# BEGIN dotfiles-managed Android SDK' "$gradle_properties")" -eq 1 ]
run_mock_termux --remove-managed > "$tmp/termux-remove"
[ ! -e "$termux_home/.local/share/android-sdk" ]
[ ! -e "$gradle_properties" ]
[ "$(cat "$termux_home/android-sdk/keep.txt")" = 'old SDK stays untouched' ]

mkdir -p "$termux_home/.local/share/android-sdk/cmdline-tools/latest/bin" "$termux_home/.gradle"
printf 'managed_by=dotfiles-android-sdk\nlayout=1\n' > "$termux_home/.local/share/android-sdk/.dotfiles-managed"
printf 'org.gradle.jvmargs=-Xmx1g\n' > "$gradle_properties"
cat > "$termux_home/.local/share/android-sdk/cmdline-tools/latest/bin/sdkmanager" <<'EOF'
#!/bin/sh
sdk_root=$HOME/.local/share/android-sdk
case " $* " in
	*' --install '*)
		mkdir -p "$sdk_root/build-tools/37.0.0/lib" "$sdk_root/platform-tools" "$sdk_root/platforms/android-37"
		printf 'Pkg.Revision=37.0.0\n' > "$sdk_root/build-tools/37.0.0/source.properties"
		: > "$sdk_root/build-tools/37.0.0/lib/d8.jar"
		: > "$sdk_root/build-tools/37.0.0/lib/apksigner.jar"
		: > "$sdk_root/platforms/android-37/android.jar"
		;;
esac
EOF
chmod +x "$termux_home/.local/share/android-sdk/cmdline-tools/latest/bin/sdkmanager"
run_mock_termux > "$tmp/termux-preserve-gradle"
grep -q '^org.gradle.jvmargs=-Xmx1g
	exit 0
else
	sh "$installer" --platform "$host_platform" --dry-run > "$tmp/dry-run"
	grep -Fq "Destination: $sdk_root" "$tmp/dry-run"
	if [ "$host_platform" = termux ]; then
		grep -q 'SDK tools: ARM64 adb' "$tmp/dry-run"
		grep -q 'Build Tools 37.0.0' "$tmp/dry-run"
		grep -q 'Gradle AAPT2 compatibility' "$tmp/dry-run"
		grep -q 'Google NDK is not installed' "$tmp/dry-run"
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
 "$gradle_properties"
run_mock_termux --remove-managed > "$tmp/termux-remove-preserve"
grep -q '^org.gradle.jvmargs=-Xmx1g
	exit 0
else
	sh "$installer" --platform "$host_platform" --dry-run > "$tmp/dry-run"
	grep -Fq "Destination: $sdk_root" "$tmp/dry-run"
	if [ "$host_platform" = termux ]; then
		grep -q 'SDK tools: ARM64 adb' "$tmp/dry-run"
		grep -q 'Build Tools 37.0.0' "$tmp/dry-run"
		grep -q 'Gradle AAPT2 compatibility' "$tmp/dry-run"
		grep -q 'Google NDK is not installed' "$tmp/dry-run"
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
 "$gradle_properties"
if grep -q 'dotfiles-managed Android SDK' "$gradle_properties"; then
	printf 'Removing the SDK left its managed Gradle settings behind.\n' >&2
	exit 1
fi

printf 'Android SDK installer tests passed.\n'
	exit 0
else
	sh "$installer" --platform "$host_platform" --dry-run > "$tmp/dry-run"
	grep -Fq "Destination: $sdk_root" "$tmp/dry-run"
	if [ "$host_platform" = termux ]; then
		grep -q 'SDK tools: ARM64 adb' "$tmp/dry-run"
		grep -q 'Build Tools 37.0.0' "$tmp/dry-run"
		grep -q 'Gradle AAPT2 compatibility' "$tmp/dry-run"
		grep -q 'Google NDK is not installed' "$tmp/dry-run"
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
