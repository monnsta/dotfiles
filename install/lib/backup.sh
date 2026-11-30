#!/bin/sh

backup_move() {
	artifact_source=$1
	artifact_relative=$2
	[ -n "${HOME:-}" ] || {
		ui_error 'HOME is not set; cannot create a backup.'
		return 1
	}

	artifact_state_root=${XDG_STATE_HOME:-"$HOME/.local/state"}
	case "$artifact_state_root" in
		/*) ;;
		*) ui_error 'XDG_STATE_HOME must be an absolute path to create a backup.'; return 1 ;;
	esac

	artifact_backup_root=$artifact_state_root/dotfiles/backups
	artifact_backup_stamp=$(date '+%Y%m%d-%H%M%S')
	artifact_backup_dir=$artifact_backup_root/$artifact_backup_stamp
	artifact_backup_index=0
	while [ -e "$artifact_backup_dir" ] || [ -L "$artifact_backup_dir" ]; do
		artifact_backup_index=$((artifact_backup_index + 1))
		artifact_backup_dir=$artifact_backup_root/$artifact_backup_stamp-$artifact_backup_index
	done
	artifact_backup_destination=$artifact_backup_dir/$artifact_relative

	mkdir -p "$(dirname "$artifact_backup_destination")" || return 1
	mv "$artifact_source" "$artifact_backup_destination" || return 1
	ui_success "Backed up managed artifact: $artifact_backup_destination"
}
