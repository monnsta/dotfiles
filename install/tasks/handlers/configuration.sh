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
	deploy_config "$1" --remove-managed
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
	if [ "$dry_run" -eq 1 ]; then
		sh "$repo_root/install/actions/install-sdcv-dictionary.sh" --remove-managed --dry-run
	else
		sh "$repo_root/install/actions/install-sdcv-dictionary.sh" --remove-managed
	fi
}

task_cleanup_tpm() {
	if [ "$dry_run" -eq 1 ]; then
		sh "$repo_root/install/actions/install-tpm.sh" --remove-managed --dry-run
	else
		sh "$repo_root/install/actions/install-tpm.sh" --remove-managed
	fi
}
