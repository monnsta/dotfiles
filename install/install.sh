#!/bin/sh
set -eu
repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
. "$repo_root/install/lib/ui.sh"
. "$repo_root/install/tasks/registry.sh"
. "$repo_root/install/lib/task-runner.sh"
UI_TASK_INDENT=
ui_init
dry_run=0
list_only=0
platform=
selected_tasks=' '
skip_list=' '
backup_replace=0
non_interactive=0
usage_option() {
	ui_help_option "$1" "$2" "${3:-primary}"
}
usage() {
	ui_banner 'Command-line reference'
	ui_section 'Usage'
	ui_command 'dotfiles install [OPTIONS]'
	ui_detail 'Runs every root task by default. Selecting a task includes its descendants.'

	ui_section 'Task selection'
	usage_option '--list' 'Show the recursive task list'
	usage_option '--task [ID]' 'Run a task and all descendants (repeatable)'
	usage_option '--only [ID]' 'Alias for --task' alias
	usage_option '--skip [ID]' 'Skip a task and its entire subtree (repeatable)'
	usage_option '--all' 'Run every root task (the default)'

	ui_section 'Execution'
	usage_option '--dry-run' 'Preview actions without changing files'
	usage_option '--platform [NAME]' 'Force a supported platform instead of auto-detection'
	usage_option '--backup-and-replace' 'Back up conflicting files before replacing them'
	usage_option '--non-interactive' 'Never prompt; fail on conflicts unless backup replacement is enabled'
	usage_option '--help' 'Show this help'
	usage_option '-h' 'Alias for --help' alias

	ui_section 'How task selection works'
	ui_detail 'Selecting a parent includes its descendants. For example, selecting config.tmux runs its tasks and configuration deployment. Skipping config.tmux.tpm leaves the other tmux tasks selected.'
	ui_detail 'Dependencies are added automatically. Selecting config.fish also checks the environment and installs Fish if it is missing. A task cannot run when a required dependency is skipped or has failed.'

	ui_section 'Common workflows'
	ui_command 'dotfiles list'
	ui_command 'dotfiles install --task config.tmux'
	ui_command 'dotfiles install --task config.tmux --skip config.tmux.tpm'
	ui_command 'dotfiles install --task config.fish --dry-run'
	ui_command 'dotfiles install --skip config.fish.chroot'

	ui_section 'Notes'
	ui_detail 'The --task and --skip options can be repeated. Skipping a parent skips every descendant.'
	ui_detail 'Each deployment mirrors the selected component: new files are linked and deleted source files have stale managed links removed.'
	ui_detail 'Skipping a config task removes its managed links and task-owned data when safe. Changed symlinks and replaced files are preserved.'
	ui_detail 'Skipping config.fish.chroot also removes its startup link and prevents proot installation during that run. Open a fresh Termux session to leave an already-running chroot.'
	ui_detail 'Skipping a task does not uninstall system packages that may be used by other tools. An already installed proot package is left in place.'
	ui_detail 'The installer never cleans Downloads. Configuration conflicts are preserved unless you approve replacement or use --backup-and-replace.'
	ui_detail 'Package installation may require root, sudo, or doas. Homebrew must run as the installing user. Changing the login shell may require authentication.'
	ui_detail 'Colors are used only in interactive terminals. Set NO_COLOR=1 to disable them.'
}
die() { ui_error "$*"; exit 2; }
while [ "$#" -gt 0 ]; do
	case "$1" in
		--list|list) list_only=1 ;;
		--all) selected_tasks=' ' ;;
		--dry-run) dry_run=1 ;;
		--task|--only)
			[ "$#" -ge 2 ] || die "$1 requires a task ID"
			task_exists "$2" || die "unknown task: $2"
			selected_tasks="$selected_tasks$2 "
			shift ;;
		--skip)
			[ "$#" -ge 2 ] || die "--skip requires a task ID"
			task_exists "$2" || die "unknown task: $2"
			skip_list="$skip_list$2 "
			shift ;;
		--platform)
			[ "$#" -ge 2 ] || die "--platform requires a value"
			platform=$2
			shift ;;
		--backup-and-replace) backup_replace=1 ;;
		--non-interactive) non_interactive=1 ;;
		--help|-h) usage; exit 0 ;;
		*) die "unknown option: $1" ;;
	esac
	shift
done
if [ "$list_only" -eq 1 ]; then
	ui_banner 'Available setup tasks'
	print_task_tree
	exit 0
fi
deploy_config() {
	component=$1
	shift
	extra_args="$@"
	set -- --component "$component"
	[ "$dry_run" -eq 0 ] || set -- "$@" --dry-run
	[ -z "$platform" ] || set -- "$@" --platform "$platform"
	[ "$backup_replace" -eq 0 ] || set -- "$@" --backup-and-replace
	[ "$non_interactive" -eq 0 ] || set -- "$@" --non-interactive
	for extra_arg in $extra_args; do
		set -- "$@" "$extra_arg"
	done
	sh "$repo_root/install/actions/deploy-config.sh" "$@"
}
run_selected_tasks
