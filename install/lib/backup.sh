#!/bin/sh

backup_next_directory() (
	backup_directory_root=$1
	backup_directory_stamp=$(date '+%Y%m%d-%H%M%S')
	backup_directory_candidate=$backup_directory_root/$backup_directory_stamp
	backup_directory_suffix=0
	while [ -e "$backup_directory_candidate" ] || [ -L "$backup_directory_candidate" ]; do
		backup_directory_suffix=$((backup_directory_suffix + 1))
		backup_directory_candidate=$backup_directory_root/$backup_directory_stamp-$backup_directory_suffix
	done
	printf '%s\n' "$backup_directory_candidate"
)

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
	artifact_backup_dir=$(backup_next_directory "$artifact_backup_root")
	artifact_backup_destination=$artifact_backup_dir/$artifact_relative

	mkdir -p "$(dirname "$artifact_backup_destination")" || return 1
	mv "$artifact_source" "$artifact_backup_destination" || return 1
	ui_success "Backed up managed artifact: $artifact_backup_destination"
}
