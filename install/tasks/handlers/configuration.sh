#!/bin/sh

task_noop() {
	return 0
}

task_deploy_config() {
	component=$1
	deploy_config "$component"
}

task_deploy_fish_config() {
	deploy_config fish --exclude fish/conf.d/00-termux-chroot.fish
}

task_deploy_termux_chroot_config() {
	deploy_config fish --include fish/conf.d/00-termux-chroot.fish
}

task_cleanup_config() {
	set -- $1
	component=$1
	shift
	deploy_config "$component" "$@" --remove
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
