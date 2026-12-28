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

[ -n "${HOME:-}" ] || {
	ui_error 'HOME is not set.'
	exit 1
}

config_root=${XDG_CONFIG_HOME:-"$HOME/.config"}
case "$config_root" in
	/*) ;;
	*) ui_error 'XDG_CONFIG_HOME must be an absolute path.'; exit 1 ;;
esac

dictionary_name=stardict-dictd_www.dict.org_wn-2.4.2
dictionary_root=$config_root/sdcv/dic
destination=$dictionary_root/$dictionary_name
archive_name=$dictionary_name.tar.xz
archive_url=${DOTFILES_SDCV_DICTIONARY_URL:-https://raw.githubusercontent.com/shanyouli/stardict/3d14395f2ad47d20874ace4835c63f6cb5b2f7f4/$archive_name}
archive_git_blob=bdbc566ae169686e5d4168d40dd7894ef3aef319
files='dictd_www.dict.org_wn.dict.dz dictd_www.dict.org_wn.idx dictd_www.dict.org_wn.idx.oft dictd_www.dict.org_wn.ifo'

if [ "$remove_managed" -eq 1 ]; then
	if [ ! -e "$destination" ] && [ ! -L "$destination" ]; then
		ui_info 'WordNet dictionary is not installed.'
		exit 0
	fi
	if [ -L "$destination" ] || [ ! -d "$destination" ]; then
		ui_warning "Kept unmanaged WordNet destination: $destination"
		exit 0
	fi
	unexpected=0
	for entry in "$destination"/* "$destination"/.[!.]* "$destination"/..?*; do
		[ -e "$entry" ] || [ -L "$entry" ] || continue
		name=${entry##*/}
		case " $files " in
			*" $name "*)
				[ -f "$entry" ] && [ ! -L "$entry" ] || unexpected=1
				;;
			*) unexpected=1 ;;
		esac
	done
	if [ "$unexpected" -eq 1 ]; then
		ui_warning "Kept WordNet directory containing unrecognized files: $destination"
		exit 0
	fi
	if [ "$dry_run" -eq 1 ]; then
		if [ "$backup_managed" -eq 1 ]; then
			ui_info "Back up managed WordNet dictionary: $destination"
		else
			ui_info "Remove managed WordNet dictionary: $destination"
		fi
	elif [ "$backup_managed" -eq 1 ]; then
		backup_move "$destination" "config/sdcv/dic/$dictionary_name"
		rmdir "$dictionary_root" 2>/dev/null || true
	else
		for file in $files; do
			[ ! -e "$destination/$file" ] && [ ! -L "$destination/$file" ] || rm -f "$destination/$file"
		done
		rmdir "$destination"
		rmdir "$dictionary_root" 2>/dev/null || true
		ui_success "Removed managed WordNet dictionary: $destination"
	fi
	exit 0
fi

dictionary_is_ready() {
	for file in $files; do
		[ -s "$destination/$file" ] || return 1
	done
}

if dictionary_is_ready; then
	ui_success "WordNet dictionary is already installed: $destination"
	exit 0
fi

if [ "$dry_run" -eq 1 ]; then
	ui_info "Dry run: install the WordNet dictionary to $destination"
	ui_detail "Archive: $archive_url"
	exit 0
fi

if command -v curl >/dev/null 2>&1; then
	download_command=curl
elif command -v wget >/dev/null 2>&1; then
	download_command=wget
else
	ui_error 'WordNet download requires curl or wget.'
	exit 1
fi
command -v git >/dev/null 2>&1 || {
	ui_error 'Git is required to verify the WordNet archive.'
	exit 1
}

mkdir -p "$dictionary_root"
work_dir=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-sdcv-wn.XXXXXX")
trap 'rm -rf "$work_dir"' EXIT HUP INT TERM
archive=$work_dir/$archive_name
extract_dir=$work_dir/extracted
mkdir -p "$extract_dir"

ui_info 'Downloading the WordNet dictionary archive.'
if [ "$download_command" = curl ]; then
	curl -fL --retry 3 --output "$archive" "$archive_url"
else
	wget -O "$archive" "$archive_url"
fi

actual_archive_git_blob=$(git hash-object -- "$archive")
[ "$actual_archive_git_blob" = "$archive_git_blob" ] || {
	ui_error 'The WordNet archive does not match the pinned source file.'
	exit 1
}

ui_info 'Extracting WordNet dictionary files.'
tar -xf "$archive" -C "$extract_dir"

mkdir -p "$destination"
for file in $files; do
	source_file=$(find "$extract_dir" -type f -name "$file" -print | sed -n '1p')
	[ -n "$source_file" ] && [ -s "$source_file" ] || {
		ui_error "Dictionary archive is missing required file: $file"
		exit 1
	}
	cp "$source_file" "$destination/$file"
done

dictionary_is_ready || {
	ui_error 'WordNet dictionary installation did not produce all required files.'
	exit 1
}

ui_success "WordNet dictionary installed: $destination"
