#!/bin/sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd -P)
link_dir=
dry_run=0

if [ "$#" -gt 0 ]; then
	[ "$#" -eq 1 ] && [ "$1" = --dry-run ] || {
		printf 'Usage: %s [--dry-run]\n' "$0" >&2
		exit 2
	}
	dry_run=1
fi

[ -n "${HOME:-}" ] || {
	printf 'HOME is not set.\n' >&2
	exit 1
}

link_dir=$HOME/.local/bin
link_path=$link_dir/dotfiles
target=$repo_root/dotfiles

if [ -L "$link_path" ]; then
	current_target=$(readlink "$link_path") || {
		printf 'Unable to read the existing dotfiles symlink: %s\n' "$link_path" >&2
		exit 1
	}
	if [ "$current_target" = "$target" ]; then
		printf 'dotfiles is already linked: %s\n' "$link_path"
		exit 0
	fi
	case "${current_target##*/}" in
		dotfiles) ;;
		*)
			printf 'Refusing to replace an unrelated symlink: %s -> %s\n' "$link_path" "$current_target" >&2
			exit 1
			;;
	esac
elif [ -e "$link_path" ]; then
	printf 'Refusing to replace an existing file: %s\n' "$link_path" >&2
	exit 1
fi

if [ "$dry_run" -eq 1 ]; then
	printf 'Would link %s -> %s\n' "$link_path" "$target"
	exit 0
fi

mkdir -p "$link_dir"
temporary_link=$link_dir/.dotfiles-link-$$
trap 'rm -f "$temporary_link"' EXIT HUP INT TERM
ln -s "$target" "$temporary_link"
mv -f "$temporary_link" "$link_path"
trap - EXIT HUP INT TERM
printf 'Linked dotfiles: %s -> %s\n' "$link_path" "$target"
