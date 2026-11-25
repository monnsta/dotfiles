#!/bin/sh

task_ids() {
	printf '%s\n' config.fish config.tmux
}

task_group_ids() {
	printf '%s\n' config
}

task_description() {
	case "$1" in
		config) printf '%s\n' 'Set up application configurations' ;;
		config.fish) printf '%s\n' 'Deploy Fish configuration' ;;
		config.tmux) printf '%s\n' 'Deploy tmux configuration and bootstrap TPM' ;;
		*) return 1 ;;
	esac
}

task_parent() {
	case "$1" in
		config.fish|config.tmux) printf '%s\n' config ;;
		*) return 1 ;;
	esac
}

task_run() {
	case "$1" in
		config.fish) deploy_config fish ;;
		config.tmux) deploy_config tmux ;;
		*) return 2 ;;
	esac
}
