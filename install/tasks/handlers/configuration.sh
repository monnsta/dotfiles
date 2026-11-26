#!/bin/sh

task_noop() {
	return 0
}

task_deploy_config() {
	component=$1
	deploy_config "$component"
}

task_install_tpm() {
	if [ "$dry_run" -eq 1 ]; then
		sh "$repo_root/install/actions/install-tpm.sh" --dry-run
	else
		sh "$repo_root/install/actions/install-tpm.sh"
	fi
}
