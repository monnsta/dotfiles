#!/bin/sh

task_noop() {
	return 0
}

task_deploy_config() {
	component=$1
	deploy_config "$component"
}

task_deploy_termux_home_config() {
	[ "$platform" = termux ] || return 0
	deploy_home_config
}

task_cleanup_termux_home_config() {
	[ "$platform" = termux ] || return 0
	deploy_home_config --remove-managed
}

task_deploy_fish_config() {
	deploy_config fish --exclude fish/conf.d/00-termux-chroot.fish
}

task_deploy_termux_chroot_config() {
	deploy_config fish --include fish/conf.d/00-termux-chroot.fish
}

task_cleanup_config() {
	deploy_config "$1" --remove-managed
}

task_install_zellij_status_plugin() {
	set --
	[ "$dry_run" -eq 0 ] || set -- "$@" --dry-run
	[ "$backup_replace" -eq 0 ] || set -- "$@" --backup
	sh "$repo_root/install/actions/install-zellij-status.sh" "$@"
}

task_cleanup_zellij_status_plugin() {
	set -- --remove-managed
	[ "$dry_run" -eq 0 ] || set -- "$@" --dry-run
	[ "$backup_replace" -eq 0 ] || set -- "$@" --backup
	sh "$repo_root/install/actions/install-zellij-status.sh" "$@"
}

task_cleanup_fish_config() {
	deploy_config fish --exclude fish/conf.d/00-termux-chroot.fish --remove-managed
}

task_cleanup_termux_chroot_config() {
	deploy_config fish --include fish/conf.d/00-termux-chroot.fish --remove-managed
}

task_install_sdcv_dictionary() {
	if [ "$dry_run" -eq 1 ]; then
		sh "$repo_root/install/actions/install-sdcv-dictionary.sh" --dry-run
	else
		sh "$repo_root/install/actions/install-sdcv-dictionary.sh"
	fi
}

task_install_tpm() {
	if [ "$dry_run" -eq 1 ]; then
		sh "$repo_root/install/actions/install-tpm.sh" --dry-run
	else
		sh "$repo_root/install/actions/install-tpm.sh"
	fi
}

task_cleanup_sdcv_dictionary() {
	set -- --remove-managed
	[ "$dry_run" -eq 0 ] || set -- "$@" --dry-run
	[ "$backup_replace" -eq 0 ] || set -- "$@" --backup
	sh "$repo_root/install/actions/install-sdcv-dictionary.sh" "$@"
}

task_cleanup_tpm() {
	set -- --remove-managed
	[ "$dry_run" -eq 0 ] || set -- "$@" --dry-run
	[ "$backup_replace" -eq 0 ] || set -- "$@" --backup
	sh "$repo_root/install/actions/install-tpm.sh" "$@"
}


task_install_termux_font() {
	[ "$platform" = termux ] || return 0
	set --
	[ "$dry_run" -eq 0 ] || set -- "$@" --dry-run
	[ "$backup_replace" -eq 0 ] || set -- "$@" --backup
	sh "$repo_root/install/actions/install-termux-font.sh" "$@"
}

task_cleanup_termux_font() {
	[ "$platform" = termux ] || return 0
	set -- --remove-managed
	[ "$dry_run" -eq 0 ] || set -- "$@" --dry-run
	[ "$backup_replace" -eq 0 ] || set -- "$@" --backup
	sh "$repo_root/install/actions/install-termux-font.sh" "$@"
}
