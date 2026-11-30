#!/bin/sh

backup_move() {
	backup_source=$1
	backup_relative=$2
	[ -n "${HOME:-}" ] || {
		ui_error 'HOME is not set; cannot create a backup.'
		return 1
	}

	backup_root=${XDG_STATE_HOME:-"$HOME/.local/state"}/dotfiles/backups
	backup_stamp=$(date '+%Y%m%d-%H%M%S')
	backup_dir=$backup_root/$backup_stamp
	backup_index=0
	while [ -e "$backup_dir" ] || [ -L "$backup_dir" ]; do
		backup_index=$((backup_index + 1))
		backup_dir=$backup_root/$backup_stamp-$backup_index
	done
	backup_destination=$backup_dir/$backup_relative

	mkdir -p "$(dirname "$backup_destination")" || return 1
	mv "$backup_source" "$backup_destination" || return 1
	ui_success "Backed up managed artifact: $backup_destination"
}
