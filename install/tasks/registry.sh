#!/bin/sh
. "$repo_root/install/tasks/environment.sh"
task_roots() { printf '%s
' environment config; }
task_ids() { printf '%s ' environment environment.preflight environment.install-fish environment.install-tmux environment.set-shell config config.fish config.tmux config.tmux.tpm config.tmux.config; }
task_children() {
	case "$1" in
		environment) printf '%s
' environment.preflight environment.install-fish environment.install-tmux environment.set-shell ;;
		config) printf '%s
' config.fish config.tmux ;;
		config.tmux) printf '%s
' config.tmux.tpm config.tmux.config ;;
	esac
}
task_parent() {
	case "$1" in
		environment.preflight|environment.install-fish|environment.install-tmux|environment.set-shell) printf '%s
' environment ;;
		config.fish|config.tmux) printf '%s
' config ;;
		config.tmux.tpm|config.tmux.config) printf '%s
' config.tmux ;;
		*) return 1 ;;
	esac
}
task_description() {
	case "$1" in
		environment) printf '%s
' 'Prepare the operating environment' ;;
		environment.preflight) printf '%s
' 'Check prerequisites and detect the platform' ;;
		environment.install-fish) printf '%s
' 'Install Fish if it is missing' ;;
		environment.install-tmux) printf '%s
' 'Install tmux and Termux shell support if needed' ;;
		environment.set-shell) printf '%s
' 'Set Fish as the login shell' ;;
		config) printf '%s
' 'Set up application configurations' ;;
		config.fish) printf '%s
' 'Deploy Fish configuration' ;;
		config.tmux) printf '%s
' 'Set up tmux' ;;
		config.tmux.tpm) printf '%s
' 'Install or verify TPM' ;;
		config.tmux.config) printf '%s
' 'Deploy tmux configuration' ;;
		*) return 1 ;;
	esac
}
task_dependencies() {
	case "$1" in
		environment.install-fish|environment.install-tmux) printf '%s
' environment.preflight ;;
		environment.set-shell|config.fish) printf '%s
' environment.install-fish ;;
		config.tmux|config.tmux.tpm|config.tmux.config) printf '%s
' environment.install-tmux ;;
	esac
}
task_run() {
	case "$1" in
		environment|config|config.tmux) return 0 ;;
		environment.preflight) task_environment_preflight ;;
		environment.install-fish) task_environment_install_fish ;;
		environment.install-tmux) task_environment_install_tmux ;;
		environment.set-shell) task_environment_set_shell ;;
		config.fish) deploy_config fish ;;
		config.tmux.tpm)
			if [ "$dry_run" -eq 1 ]; then sh "$repo_root/install/install-tpm.sh" --dry-run
			else sh "$repo_root/install/install-tpm.sh"; fi ;;
		config.tmux.config) deploy_config tmux ;;
		*) return 2 ;;
	esac
}
print_task_tree() (
	task=$1
	prefix=$2
	branch=$3
	if [ -n "$branch" ]; then
		printf '%s%s%s%s  %s\n' "$prefix" "$UI_DIM$branch$UI_RESET " "$UI_BOLD$UI_CYAN" "$task" "$UI_RESET$UI_DIM$(task_description "$task")$UI_RESET"
	else
		printf '%s%s%s  %s\n' "$UI_BOLD$UI_CYAN" "$task" "$UI_RESET$UI_DIM" "$(task_description "$task")$UI_RESET"
	fi
	children=$(task_children "$task")
	[ -n "$children" ] || exit 0
	count=$(printf '%s\n' "$children" | wc -w | tr -d ' ')
	index=0
	for child in $children; do
		index=$((index + 1))
		if [ "$index" -eq "$count" ]; then
			child_branch='└──'
			child_prefix="$prefix    "
		else
			child_branch='├──'
			child_prefix="$prefix│   "
		fi
		print_task_tree "$child" "$child_prefix" "$child_branch"
	done
)
