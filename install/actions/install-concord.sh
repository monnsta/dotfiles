#!/bin/sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd -P)
. "$repo_root/install/lib/ui.sh"
ui_init

die() {
	ui_error "$*"
	exit 1
}

dry_run=0
platform=
source_dir=${CONCORD_SOURCE_DIR:-}
non_interactive=${DOTFILES_NON_INTERACTIVE:-0}

while [ "$#" -gt 0 ]; do
	case "$1" in
		--dry-run) dry_run=1 ;;
		--platform)
			[ "$#" -ge 2 ] || die '--platform requires a value'
			platform=$2
			shift
			;;
		--source-dir)
			[ "$#" -ge 2 ] || die '--source-dir requires a path'
			source_dir=$2
			shift
			;;
		--non-interactive) non_interactive=1 ;;
		*) die "unknown option: $1" ;;
	esac
	shift
done

if [ -z "$platform" ]; then
	if [ "${TERMUX_CHROOT:-}" = 1 ] || [ -n "${TERMUX_PREFIX:-}" ] || { [ -n "${PREFIX:-}" ] && [ -d "$PREFIX/etc" ]; }; then
		platform=termux
	else
		system=$(uname -s)
		case "$system" in
			Linux) platform=linux ;;
			Darwin) platform=macos ;;
			FreeBSD) platform=freebsd ;;
			OpenBSD) platform=openbsd ;;
			*) die "unsupported platform: $system" ;;
		esac
	fi
fi

install_prebuilt() {
	if [ "$platform" = linux ] && ldd --version 2>&1 | grep -qi musl; then
		return 1
	fi
	case "$platform:$(uname -m)" in
		linux:x86_64) target=x86_64-unknown-linux-gnu; expected=3eb41391784863f139cd28f5e1bcdd0465d3b201a05233e6600ade4a5c81c4a7 ;;
		linux:aarch64|linux:arm64) target=aarch64-unknown-linux-gnu; expected=c405aadd6e49e0ffbf0a366530ea40efc4fdf80ed6f3dcdcd388c6b141b0ec79 ;;
		macos:x86_64) target=x86_64-apple-darwin; expected=7676e744688d4f86d8db1fa2b6dff906d2c9e87eafa2aa3b2d55403e81136a4e ;;
		macos:arm64) target=aarch64-apple-darwin; expected=27f3ed384769540e11767236de2d7c40c5851880fc9017b46ec001f7e74e7dd5 ;;
		*) return 1 ;;
	esac

	archive=concord-$target.tar.xz
	url=https://github.com/chojs23/concord/releases/download/v2.7.0/$archive
	for command_name in curl tar; do
		command -v "$command_name" >/dev/null 2>&1 || die "Required command is missing: $command_name"
	done
	if command -v sha256sum >/dev/null 2>&1; then
		checksum_command=sha256sum
	elif command -v shasum >/dev/null 2>&1; then
		checksum_command='shasum -a 256'
	else
		die 'A SHA-256 utility (sha256sum or shasum) is required to verify the Concord release.'
	fi

	tmp_dir=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-concord-release.XXXXXX")
	trap 'rm -rf "$tmp_dir"' EXIT HUP INT TERM
	curl --fail --location --silent --show-error "$url" -o "$tmp_dir/$archive"
	actual=$( { $checksum_command "$tmp_dir/$archive"; } | awk '{print $1}')
	[ "$actual" = "$expected" ] || die "SHA-256 verification failed for $archive."
	tar -xJf "$tmp_dir/$archive" -C "$tmp_dir"
	binary_path=$(find "$tmp_dir" -type f -path '*/bin/concord' -print | sed -n '1p')
	[ -n "$binary_path" ] && [ -x "$binary_path" ] || die 'The Concord release archive did not contain an executable bin/concord.'

	install_dir=$HOME/.local/bin
	mkdir -p "$install_dir"
	destination=$install_dir/concord
	if [ -e "$destination" ] || [ -L "$destination" ]; then
		if [ -f "$destination" ] && cmp -s "$binary_path" "$destination"; then
			ui_success 'The installed Concord binary is already up to date.'
			return 0
		fi
		if [ "$non_interactive" -eq 1 ] || [ ! -t 0 ]; then
			[ "${DOTFILES_CONCORD_REPLACE:-0}" = 1 ] || die "An existing $destination would be replaced. Set DOTFILES_CONCORD_REPLACE=1 after backing it up."
		else
			ui_input "Replace the existing $destination? [y/N] " ""
			answer=$UI_INPUT_VALUE
			case "$answer" in y|Y|yes|YES) ;; *) die 'Concord binary replacement cancelled.' ;; esac
		fi
		backup_root=${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles/backups/concord
		mkdir -p "$backup_root"
		backup_path=$backup_root/concord-$(date +%Y%m%d-%H%M%S)
		while [ -e "$backup_path" ]; do backup_path=$backup_path-1; done
		cp -p "$destination" "$backup_path"
		ui_info "Backed up the previous binary to $backup_path"
	fi
	binary_tmp=$install_dir/.concord.$
	cp "$binary_path" "$binary_tmp"
	chmod 755 "$binary_tmp"
	mv -f "$binary_tmp" "$destination"
	binary_tmp=
	rm -rf "$tmp_dir"
	trap - EXIT HUP INT TERM
	ui_success "Concord installed at $destination."
}

if [ "$platform" != termux ]; then
	case "$platform" in
		linux|macos)
			[ -n "${HOME:-}" ] || die 'HOME is not set.'
			if [ "$dry_run" -eq 1 ]; then
				ui_info "Would install the verified Concord v2.7.0 prebuilt for $(uname -s) $(uname -m) into $HOME/.local/bin/concord."
				exit 0
			fi
			if install_prebuilt; then exit 0; fi
			ui_info "No compatible Concord v2.7.0 prebuilt is published for $(uname -s) $(uname -m); source compilation is intentionally disabled."
			exit 0
			;;
		*)
			ui_info "No compatible Concord v2.7.0 prebuilt is published for $platform; source compilation is intentionally disabled."
			exit 0
			;;
	esac
fi

[ -n "${PREFIX:-}" ] || die 'PREFIX is not set; run this task from Termux.'
[ -n "${HOME:-}" ] || die 'HOME is not set.'

if [ "$dry_run" -eq 1 ]; then
	ui_info 'Termux has no compatible Concord prebuilt; installation would ask before compiling from source.'
else
	if [ "$non_interactive" -eq 1 ] || [ ! -t 0 ]; then
		if [ "${DOTFILES_CONCORD_BUILD_FROM_SOURCE:-0}" != 1 ]; then
			ui_info 'Skipping the Termux Concord source build. Set DOTFILES_CONCORD_BUILD_FROM_SOURCE=1 to explicitly allow it in non-interactive mode.'
			exit 0
		fi
	else
		ui_input 'No compatible Concord prebuilt is available for Termux. Build it from source? [y/N] ' ''
		answer=$UI_INPUT_VALUE
		case "$answer" in
			y|Y|yes|YES) ;;
			*) ui_info 'Skipping the Concord source build.'; exit 0 ;;
		esac
	fi
fi

default_source_dir=$HOME/Projects/concord
if [ -z "$source_dir" ]; then
	if [ "$dry_run" -eq 1 ]; then
		source_dir=$default_source_dir
	elif [ "$non_interactive" -eq 1 ] || [ ! -t 0 ]; then
		die 'Set CONCORD_SOURCE_DIR to the Concord checkout destination in non-interactive mode.'
	else
		ui_input "Concord source directory [$default_source_dir]: " "$default_source_dir" path || source_dir=
		source_dir=${UI_INPUT_VALUE:-$default_source_dir}
	fi
fi

case "$source_dir" in
	/*) ;;
	*) source_dir=$PWD/$source_dir ;;
esac

if [ "$dry_run" -eq 1 ]; then
	ui_info "Source directory: $source_dir"
	if [ -d "$source_dir" ]; then
		ui_info 'Would validate the existing v2.7.0 checkout and its working tree.'
	else
		ui_info 'Would ask for confirmation before installing build dependencies and compiling Concord from source.'
		ui_info 'Would clone chojs23/concord at tag v2.7.0.'
	fi
	ui_info 'Would install Termux build dependencies: rust, rust-std-aarch64-linux-android, cmake, clang, make, pkg-config, libopus.'
	ui_info 'Would apply patches/concord/termux.patch without staging or committing it.'
	ui_info 'Would run cargo rustc --release --no-default-features --locked --bin concord -- -C link-arg=-lc++_shared.'
	ui_info "Would install the resulting binary into $PREFIX/bin/concord, preserving any replaced binary."
	exit 0
fi

for command_name in git pkg; do
	command -v "$command_name" >/dev/null 2>&1 || die "Required command is missing: $command_name"
done

pkg install -y rust rust-std-aarch64-linux-android cmake clang make pkg-config libopus

for command_name in cargo rustc cmake clang make pkg-config; do
	command -v "$command_name" >/dev/null 2>&1 || die "Build prerequisite is unavailable after package installation: $command_name"
done

rust_target_libdir=$(rustc --print target-libdir) || die 'Unable to locate the Rust target standard library.'
rust_std_found=0
for rust_std in "$rust_target_libdir"/libstd-*.rlib; do
	if [ -f "$rust_std" ]; then
		rust_std_found=1
		break
	fi
done
[ "$rust_std_found" -eq 1 ] || die "Rust standard-library rlibs are missing from $rust_target_libdir. Install matching rust and rust-std-aarch64-linux-android packages with pkg upgrade."

source_parent=$(dirname -- "$source_dir")
source_name=$(basename -- "$source_dir")
[ "$source_name" != . ] && [ "$source_name" != / ] || die 'Invalid Concord source directory.'
mkdir -p "$source_parent"
source_parent=$(CDPATH= cd -- "$source_parent" && pwd -P)
source_dir=$source_parent/$source_name

if [ -e "$source_dir" ]; then
	[ -e "$source_dir/.git" ] || die "Refusing to use a non-Git or non-Concord directory: $source_dir"
	origin=$(git -C "$source_dir" remote get-url origin) || die 'Unable to read the checkout origin.'
	case "$origin" in
		https://github.com/chojs23/concord.git|https://github.com/chojs23/concord|git@github.com:chojs23/concord.git|git@github.com:chojs23/concord) ;;
		*) die "Existing checkout has an unexpected origin: $origin" ;;
	esac
	version=$(git -C "$source_dir" describe --tags --exact-match HEAD 2>/dev/null || true)
	[ "$version" = v2.7.0 ] || die "Existing checkout must be exactly at v2.7.0 (found: ${version:-untagged})."
else
	git clone --depth 1 --branch v2.7.0 --single-branch https://github.com/chojs23/concord.git "$source_dir"
fi

patch_file=$repo_root/patches/concord/termux.patch
[ -f "$patch_file" ] || die "Concord patch is missing: $patch_file"
status_file=$(mktemp "${TMPDIR:-/tmp}/dotfiles-concord-status.XXXXXX")
diff_file=$(mktemp "${TMPDIR:-/tmp}/dotfiles-concord-diff.XXXXXX")
binary_tmp=
cleanup() {
	rm -f "$status_file" "$diff_file"
	[ -z "$binary_tmp" ] || rm -f "$binary_tmp"
}
trap cleanup EXIT HUP INT TERM

git -C "$source_dir" status --porcelain --untracked-files=all > "$status_file"
if git -C "$source_dir" apply --reverse --check "$patch_file" >/dev/null 2>&1; then
	while IFS= read -r status_line; do
		case "$status_line" in
			' M Cargo.toml'|' M src/discord/voice/capture/encoder.rs'|' M src/discord/voice/system_audio.rs'|' M src/tui/clipboard.rs') ;;
			'') ;;
			*) die 'Existing checkout has staged, untracked, or unrelated changes; refusing to build.' ;;
		esac
	done < "$status_file"
	git -C "$source_dir" diff --binary > "$diff_file"
	cmp -s "$patch_file" "$diff_file" || die 'The existing Concord patch differs from the repository patch; refusing to continue.'
else
	[ ! -s "$status_file" ] || die 'Existing Concord checkout is modified; refusing to apply the patch.'
	git -C "$source_dir" apply --check "$patch_file" || die 'The Termux patch does not apply cleanly to this checkout.'
	git -C "$source_dir" apply "$patch_file"
fi

ui_info 'Building Concord for Termux.'
(
	cd "$source_dir"
	ANDROID_NDK_HOME=${ANDROID_NDK_HOME:-$PREFIX} \
	BINDGEN_EXTRA_CLANG_ARGS_aarch64_linux_android=${BINDGEN_EXTRA_CLANG_ARGS_aarch64_linux_android:---target=aarch64-linux-android24} \
	LIBCLANG_PATH=${LIBCLANG_PATH:-$PREFIX/lib} \
	cargo rustc --release --no-default-features --locked --bin concord -- -C link-arg=-lc++_shared
)

binary=$source_dir/target/release/concord
[ -f "$binary" ] && [ -x "$binary" ] || die 'Cargo completed without producing target/release/concord.'
install_dir=$PREFIX/bin
mkdir -p "$install_dir"
destination=$install_dir/concord

if [ -e "$destination" ] || [ -L "$destination" ]; then
	[ -f "$destination" ] || [ -L "$destination" ] || die "Refusing to replace a non-file at $destination."
	if [ -f "$destination" ] && cmp -s "$binary" "$destination"; then
		ui_success 'The installed Concord binary is already up to date.'
		exit 0
	fi
	if [ "$non_interactive" -eq 1 ] || [ ! -t 0 ]; then
		[ "${DOTFILES_CONCORD_REPLACE:-0}" = 1 ] || die "An existing $destination would be replaced. Set DOTFILES_CONCORD_REPLACE=1 after backing it up."
	else
		ui_input "Replace the existing $destination? [y/N] " ""
		answer=$UI_INPUT_VALUE
		case "$answer" in y|Y|yes|YES) ;; *) die 'Concord binary replacement cancelled.' ;; esac
	fi
	backup_root=${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles/backups/concord
	mkdir -p "$backup_root"
	backup_stamp=$(date +%Y%m%d-%H%M%S)
	backup_path=$backup_root/concord-$backup_stamp
	suffix=0
	while [ -e "$backup_path" ]; do
		suffix=$((suffix + 1))
		backup_path=$backup_root/concord-$backup_stamp-$suffix
	done
	if [ -L "$destination" ]; then
		cp -P "$destination" "$backup_path"
	else
		cp -p "$destination" "$backup_path"
	fi
	ui_info "Backed up the previous binary to $backup_path"
fi

binary_tmp=$install_dir/.concord.$$
cp "$binary" "$binary_tmp"
chmod 755 "$binary_tmp"
mv -f "$binary_tmp" "$destination"
binary_tmp=
ui_success "Concord installed at $destination."
