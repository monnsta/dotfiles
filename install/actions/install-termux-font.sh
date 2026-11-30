#!/bin/sh
set -eu
repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd -P)
. "$repo_root/install/lib/ui.sh"
. "$repo_root/install/lib/backup.sh"
ui_init
dry_run=0
remove_managed=0
backup_managed=0
while [ "$#" -gt 0 ]; do
	case "$1" in
		--dry-run) dry_run=1 ;;
		--remove-managed) remove_managed=1 ;;
		--backup) backup_managed=1 ;;
		*) ui_error "Usage: $0 [--dry-run] [--remove-managed] [--backup]"; exit 2 ;;
	esac
	shift
done
[ -n "\${HOME:-}" ] || { ui_error 'HOME is not set.'; exit 1; }
font_version=v3.5.1
font_name=JetBrainsMonoNerdFont-Regular.ttf
font_url=https://raw.githubusercontent.com/ryanoasis/nerd-fonts/v3.5.1/patched-fonts/JetBrainsMono/Ligatures/JetBrainsMonoNerdFont-Regular.ttf
font_sha=fb7c2ab39f128f52269e26cf3eaaa11082ceec8d
license_name=JetBrainsMono-Nerd-Font-OFL.txt
license_url=https://raw.githubusercontent.com/ryanoasis/nerd-fonts/v3.5.1/patched-fonts/JetBrainsMono/Ligatures/OFL.txt
license_sha=8bee4148c1d54dbf5dae6d6c117fc80414266abb
termux_dir=$HOME/.termux
font_path=$termux_dir/font.ttf
license_path=$termux_dir/$license_name
marker_path=$termux_dir/.dotfiles-font-managed
path_exists() { [ -e "$1" ] || [ -L "$1" ]; }
artifact_is_current() {
	[ -f "$1" ] && [ ! -L "$1" ] || return 1
	actual_sha=$(git hash-object "$1" 2>/dev/null || true)
	[ "$actual_sha" = "$2" ]
}
marker_is_current() {
	[ -f "$marker_path" ] && [ ! -L "$marker_path" ] || return 1
	grep -qx "version=$font_version" "$marker_path" &&
		grep -Eq '^font=[01]$' "$marker_path" &&
		grep -Eq '^license=[01]$' "$marker_path"
}
if [ "$remove_managed" -eq 1 ]; then
	if ! marker_is_current; then
		ui_info 'No recognized dotfiles-managed Termux font is installed.'
		exit 0
	fi
	font_owned=$(sed -n 's/^font=//p' "$marker_path")
	license_owned=$(sed -n 's/^license=//p' "$marker_path")
	for artifact_path in "$font_path" "$license_path"; do
		case "$artifact_path" in
			"$font_path") artifact_owned=$font_owned; expected_sha=$font_sha ;;
			*) artifact_owned=$license_owned; expected_sha=$license_sha ;;
		esac
		[ "$artifact_owned" = 1 ] || continue
		if ! path_exists "$artifact_path"; then continue; fi
		if ! artifact_is_current "$artifact_path" "$expected_sha"; then
			ui_warning "Kept modified Termux font artifact: $artifact_path"
			continue
		fi
		if [ "$dry_run" -eq 1 ]; then
			if [ "$backup_managed" -eq 1 ]; then
				ui_info "Would back up managed Termux font artifact: $artifact_path"
			else
				ui_info "Would remove managed Termux font artifact: $artifact_path"
			fi
		elif [ "$backup_managed" -eq 1 ]; then
			backup_move "$artifact_path" "platform/termux/home/.termux/\${artifact_path##*/}"
		else
			rm -f "$artifact_path"
			ui_success "Removed managed Termux font artifact: $artifact_path"
		fi
	done
	if [ "$dry_run" -eq 0 ]; then
		if { [ "$font_owned" = 0 ] || ! path_exists "$font_path"; } &&
			{ [ "$license_owned" = 0 ] || ! path_exists "$license_path"; }; then
			rm -f "$marker_path"
			rmdir "$termux_dir" 2>/dev/null || true
		fi
	fi
	exit 0
fi
marker_valid=0
font_owned=0
license_owned=0
if marker_is_current; then
	marker_valid=1
	font_owned=$(sed -n 's/^font=//p' "$marker_path")
	license_owned=$(sed -n 's/^license=//p' "$marker_path")
elif path_exists "$marker_path" && [ "$backup_managed" -eq 0 ] && [ "$dry_run" -eq 0 ]; then
	ui_error "Unrecognized font ownership marker exists: $marker_path"
	ui_detail 'Use --backup y to preserve it before installing.'
	exit 1
fi
font_current=0
license_current=0
artifact_is_current "$font_path" "$font_sha" && font_current=1
artifact_is_current "$license_path" "$license_sha" && license_current=1
font_conflict=0
license_conflict=0
if path_exists "$font_path" && [ "$font_current" -eq 0 ]; then font_conflict=1; fi
if path_exists "$license_path" && [ "$license_current" -eq 0 ]; then license_conflict=1; fi
if [ "$dry_run" -eq 0 ] && [ "$backup_managed" -eq 0 ]; then
	if [ "$font_conflict" -eq 1 ]; then
		ui_error "A different or unmanaged font already exists: $font_path"
		ui_detail 'Use --backup y to preserve it before installing the pinned font.'
		exit 1
	fi
	if [ "$license_conflict" -eq 1 ]; then
		ui_error "A different or unmanaged font license already exists: $license_path"
		ui_detail 'Use --backup y to preserve it before installing the pinned license.'
		exit 1
	fi
fi
if [ "$font_current" -eq 1 ] && [ "$license_current" -eq 1 ]; then
	ui_success "JetBrainsMono Nerd Font Regular $font_version is already installed."
	exit 0
fi
if [ "$dry_run" -eq 1 ]; then
	ui_info "Dry run: install JetBrainsMono Nerd Font Regular $font_version to $font_path"
	ui_detail "License: SIL Open Font License 1.1 ($license_path)"
	if [ "$font_conflict" -eq 1 ] || [ "$license_conflict" -eq 1 ] || { path_exists "$marker_path" && [ "$marker_valid" -eq 0 ]; }; then
		if [ "$backup_managed" -eq 1 ]; then
			ui_detail 'Existing files will be backed up before replacement.'
		else
			ui_warning 'Existing files require --backup y before they can be replaced.'
		fi
	fi
	exit 0
fi
if command -v curl >/dev/null 2>&1; then
	download_command=curl
elif command -v wget >/dev/null 2>&1; then
	download_command=wget
else
	ui_error 'Termux font download requires curl or wget.'
	exit 1
fi
work_dir=$(mktemp -d "\${TMPDIR:-/tmp}/dotfiles-termux-font.XXXXXX")
trap 'rm -rf "$work_dir"' EXIT HUP INT TERM
download_file() {
	source_url=$1
	output_path=$2
	if [ "$download_command" = curl ]; then
		curl -fL --retry 3 --output "$output_path" "$source_url"
	else
		wget -O "$output_path" "$source_url"
	fi
}
if [ "$font_current" -eq 0 ]; then
	ui_info 'Downloading JetBrainsMono Nerd Font Regular.'
	download_file "$font_url" "$work_dir/$font_name"
	downloaded_sha=$(git hash-object "$work_dir/$font_name")
	[ "$downloaded_sha" = "$font_sha" ] || { ui_error 'Downloaded font failed its pinned content hash check.'; exit 1; }
fi
if [ "$license_current" -eq 0 ]; then
	ui_info 'Downloading the font license.'
	download_file "$license_url" "$work_dir/$license_name"
	downloaded_sha=$(git hash-object "$work_dir/$license_name")
	[ "$downloaded_sha" = "$license_sha" ] || { ui_error 'Downloaded font license failed its pinned content hash check.'; exit 1; }
fi
mkdir -p "$termux_dir"
if [ "$font_conflict" -eq 1 ]; then
	[ "$backup_managed" -eq 1 ] || { ui_error "A different or unmanaged font already exists: $font_path"; exit 1; }
	backup_move "$font_path" 'platform/termux/home/.termux/font.ttf'
fi
if [ "$license_conflict" -eq 1 ]; then
	[ "$backup_managed" -eq 1 ] || { ui_error "A different or unmanaged font license already exists: $license_path"; exit 1; }
	backup_move "$license_path" "platform/termux/home/.termux/$license_name"
fi
if path_exists "$marker_path" && [ "$marker_valid" -eq 0 ]; then
	[ "$backup_managed" -eq 1 ] || { ui_error "Unrecognized font ownership marker exists: $marker_path"; exit 1; }
	backup_move "$marker_path" 'platform/termux/home/.termux/.dotfiles-font-managed'
fi
if [ "$font_current" -eq 0 ]; then
	cp "$work_dir/$font_name" "$font_path.tmp.$$"
	mv "$font_path.tmp.$$" "$font_path"
	font_owned=1
fi
if [ "$license_current" -eq 0 ]; then
	cp "$work_dir/$license_name" "$license_path.tmp.$$"
	mv "$license_path.tmp.$$" "$license_path"
	license_owned=1
fi
if [ "$font_owned" -eq 1 ] || [ "$license_owned" -eq 1 ]; then
	marker_tmp=$marker_path.tmp.$$
	{
		printf 'version=%s\n' "$font_version"
		printf 'font=%s\n' "$font_owned"
		printf 'license=%s\n' "$license_owned"
	} > "$marker_tmp"
	mv "$marker_tmp" "$marker_path"
fi
ui_success "JetBrainsMono Nerd Font Regular $font_version installed: $font_path"
ui_detail "License saved to $license_path"
