#!/bin/sh

. "$repo_root/install/tasks/environment.sh"

task_ids() {
	printf '%s ' environment.preflight environment.install-fish environment.install-tmux config.fish config.tmux environment.set-shell
}

task_group_ids() {
	printf '%s ' environment config
}

task_description() {
	case "$1" in
		environment) printf '%s\n' 'Prepare the operating environment' ;;
		environment.preflight) printf '%s\n' 'Check prerequisites and detect the platform' ;;
		environment.install-fish) printf '%s\n' 'Install Fish if it is missing' ;;
		environment.install-tmux) printf '%s\n' 'Install tmux and Termux shell support if needed' ;;
		environment.set-shell) printf '%s\n' 'Set Fish as the login shell' ;;
		config) printf '%s\n' 'Set up application configurations' ;;
		config.fish) printf '%s\n' 'Deploy Fish configuration' ;;
		config.tmux) printf '%s\n' 'Deploy tmux configuration and bootstrap TPM' ;;
		*) return 1 ;;
	esac
}

task_parent() {
	case "$1" in
		environment.preflight|environment.install-fish|environment.install-tmux|environment.set-shell) printf '%s\n' environment ;;
		config.fish|config.tmux) printf '%s\n' config ;;
		*) return 1 ;;
	esac
}

task_dependencies() {
	case "$1" in
		environment.install-fish|environment.install-tmux) printf '%s\n' environment.preflight ;;
		environment.set-shell) printf '%s\n' environment.install-fish ;;
		config.fish) printf '%s\n' environment.install-fish ;;
		config.tmux) printf '%s\n' environment.install-tmux ;;
	esac
}

task_run() {
	case "$1" in
		environment.preflight) task_environment_preflight ;;
		environment.install-fish) task_environment_install_fish ;;
		environment.install-tmux) task_environment_install_tmux ;;
		environment.set-shell) task_environment_set_shell ;;
		config.fish) deploy_config fish ;;
		config.tmux) deploy_config tmux ;;
		*) return 2 ;;
	esac
}
