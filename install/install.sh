#!/bin/sh
set -eu
repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
. "$repo_root/install/lib/ui.sh"
. "$repo_root/install/tasks/registry.sh"
. "$repo_root/install/tasks/profiles.sh"
. "$repo_root/install/lib/task-runner.sh"
UI_TASK_INDENT=
ui_init

dry_run=0
list_only=0
list_task=
list_depth=-1
profile=
profile_explicit=0
remove_only=0
platform=
selected_tasks=' '
included_tasks=' '
skip_list=' '
backup_replace=0
non_interactive=0

usage_option() {
	ui_help_option "$1" "$2"
}

install_usage() {
	ui_banner 'Install command'
	ui_section 'Usage'
	ui_command 'dotfiles install|i [OPTIONS] [TASK]'
	ui_detail 'Install all root tasks by default, or select a task and its descendants.'

	ui_section 'Task selection'
	usage_option '--skip|-s [ID]' 'Skip a task and its descendants during installation'
	usage_option '--task|-t [ID]' 'Install a task and its descendants (repeatable)'
	usage_option '--include|-i [ID]' 'Include an opt-in task in the installation (repeatable)'
	usage_option '--profile|-p [NAME]' 'Select a named installation profile (default: default)'
	usage_option '--all|-a' 'Install every root task (the default)'
	usage_option '--rm|-r [ID]' 'Remove a task and its managed artifacts without installing'
	usage_option '[TASK]' 'A positional task ID, equivalent to --task'

	ui_section 'Execution'
	usage_option '--platform [NAME]' 'Force termux, linux, macos, freebsd, or openbsd'
	usage_option '--backup|-b [y|n]' 'Back up managed links and replace conflicts (default: y)'
	usage_option '--dry-run|-d' 'Preview actions without changing files'
	usage_option '--non-interactive|-n' 'Do not prompt during installation'

	ui_section 'Examples'
	ui_command 'dotfiles install'
	ui_command 'dotfiles install config.tmux'
	ui_command 'dotfiles install -t config.tmux -s config.tmux.tpm'
	ui_command 'dotfiles install'
	ui_command 'dotfiles install -p minimal'
	ui_command 'dotfiles install -p slim -i tools.android-sdk'
	ui_command 'dotfiles install --profile minimal --skip config.fish.chroot'
	ui_command 'dotfiles install --include tools.android-sdk'
	ui_command 'dotfiles install --rm config.fish.chroot'
	ui_command 'dotfiles install --platform termux -b n -d'

	ui_section 'Notes'
	ui_detail 'The default profile installs every task. Use -p or --profile to select another profile.'
	ui_detail 'Use --include to add any task excluded by the selected profile; --task selects individual task trees.'
	ui_detail 'Selecting a parent includes its regular descendants. Dependency-only tasks run when required.'
	ui_detail 'An explicit --skip takes precedence over all task selections and includes.'
	ui_detail 'A task cannot run when a required dependency is skipped.'
	ui_detail 'Skipping a task during installation removes its managed artifacts when safe. Use --rm to remove them later without rerunning installation.'
	ui_detail 'Packages shared by other tools are not uninstalled. Changed symlinks, modified TPM checkouts, and custom dictionary files are preserved.'
}

remove_usage() {
	ui_banner 'Remove command'
	ui_section 'Usage'
	ui_command 'dotfiles remove|r [OPTIONS] [TASK]'
	ui_detail 'Remove managed artifacts from selected tasks without checking or installing dependencies.'

	ui_section 'Task selection'
	usage_option '--task|-t [ID]' 'Remove one task and its descendants (repeatable)'
	usage_option '--all|-a' 'Remove every registered managed artifact (the default)'
	usage_option '[TASK]' 'A positional task ID, equivalent to --task'

	ui_section 'Execution'
	usage_option '--backup|-b [y|n]' 'Move removed artifacts into the state backup directory (default: n)'
	usage_option '--dry-run|-d' 'Preview removals without changing files'
	usage_option '--non-interactive|-n' 'Do not ask for confirmation'
	usage_option '--platform [NAME]' 'Force the platform used for platform-specific cleanup'

	ui_section 'Examples'
	ui_command 'dotfiles remove config.fish.chroot'
	ui_command 'dotfiles remove -t config.tmux'
	ui_command 'dotfiles remove -t config.sdcv.dictionary -b y'
	ui_command 'dotfiles remove --all --dry-run'

	ui_section 'Notes'
	ui_detail 'Only task cleanup handlers run. Installation tasks, dependency checks, and package-manager detection are skipped.'
	ui_detail 'Without a terminal, removal is rejected unless --non-interactive is explicitly supplied.'
	ui_detail 'System packages such as Fish, tmux, and proot are left installed. Modified TPM checkouts and custom dictionary files are preserved.'
}

die() {
	ui_error "$*"
	exit 2
}

is_nonnegative_integer() {
	case "$1" in
		''|*[!0-9]*) return 1 ;;
		*) return 0 ;;
	esac
}

backup_option() {
	backup_replace=1
	if [ "$#" -ge 2 ]; then
		case "$2" in
			y|Y|yes|YES) backup_replace=1; return 0 ;;
			n|N|no|NO) backup_replace=0; return 0 ;;
		esac
	fi
}

deploy_config() {
	component=$1
	shift
	set -- --component "$component" "$@"
	[ "$dry_run" -eq 0 ] || set -- "$@" --dry-run
	[ -z "$platform" ] || set -- "$@" --platform "$platform"
	[ "$backup_replace" -eq 0 ] || set -- "$@" --backup-and-replace
	[ "$non_interactive" -eq 0 ] || set -- "$@" --non-interactive
	sh "$repo_root/install/actions/deploy-config.sh" "$@"
}

deploy_home_config() {
	set -- --component all --home-only "$@"
	[ "$dry_run" -eq 0 ] || set -- "$@" --dry-run
	[ -z "$platform" ] || set -- "$@" --platform "$platform"
	[ "$backup_replace" -eq 0 ] || set -- "$@" --backup-and-replace
	[ "$non_interactive" -eq 0 ] || set -- "$@" --non-interactive
	sh "$repo_root/install/actions/deploy-config.sh" "$@"
}

while [ "$#" -gt 0 ]; do
	case "$1" in
		--list|list)
			list_only=1
			;;
		--remove)
			remove_only=1
			;;
		--rm|-r)
			remove_only=1
			[ "$#" -ge 2 ] || die "$1 requires a task ID"
			task_exists "$2" || die "unknown task: $2"
			selected_tasks="$selected_tasks$2 "
			shift
			;;
		--all|-a)
			selected_tasks=' '
			;;
		--dry-run|-d)
			dry_run=1
			;;
		--task|-t|--only)
			[ "$#" -ge 2 ] || die "$1 requires a task ID"
			task_exists "$2" || die "unknown task: $2"
			selected_tasks="$selected_tasks$2 "
			shift
			;;
		--profile|-p|-P)
			[ "$#" -ge 2 ] || die "$1 requires a profile name"
			[ -z "$profile" ] || die 'only one --profile may be selected'
			profile_exists "$2" || die "unknown installation profile: $2"
			profile=$2
			profile_explicit=1
			shift
			;;
		--include|-i)
			[ "$#" -ge 2 ] || die "$1 requires a task ID"
			task_exists "$2" || die "unknown task: $2"
			[ "$(task_field "$2" 7)" = opt-in ] || die "task is not opt-in: $2"
			included_tasks="$included_tasks$2 "
			shift
			;;
		--skip|-s)
			[ "$#" -ge 2 ] || die "$1 requires a task ID"
			task_exists "$2" || die "unknown task: $2"
			skip_list="$skip_list$2 "
			shift
			;;
		--platform)
			[ "$#" -ge 2 ] || die "$1 requires a platform name"
			platform=$2
			shift
			;;
		--backup|-b)
			backup_option "$@"
			case "${2:-}" in y|Y|yes|YES|n|N|no|NO) shift ;; esac
			;;
		--backup-and-replace)
			backup_replace=1
			;;
		--non-interactive|-n)
			non_interactive=1
			;;
		--depth)
			[ "$#" -ge 2 ] || die '--depth requires a non-negative integer'
			is_nonnegative_integer "$2" || die '--depth requires a non-negative integer'
			list_depth=$2
			shift
			;;
		--help|-h|--print-help)
			if [ "$remove_only" -eq 1 ]; then
				remove_usage
			else
				install_usage
			fi
			exit 0
			;;
		-*)
			die "unknown option: $1"
			;;
		*)
			task_exists "$1" || die "unknown task: $1"
			selected_tasks="$selected_tasks$1 "
			;;
	esac
	shift
done

if [ "$list_only" -eq 1 ]; then
	[ "$remove_only" -eq 0 ] || die 'cannot combine --list and --remove'
	[ "$included_tasks" = ' ' ] || die '--include cannot be used with --list'
	[ "$profile_explicit" -eq 0 ] || die '--profile cannot be used with --list'
	if [ "$selected_tasks" != ' ' ]; then
		set -- $selected_tasks
		[ "$#" -eq 1 ] || die 'list tasks accepts only one --task ID'
		list_task=$1
	fi
	ui_banner 'Available setup tasks'
	if ! print_task_tree "$list_task" "$list_depth"; then
		die "unable to list task: $list_task"
	fi
	exit 0
fi

if [ "$remove_only" -eq 1 ]; then
	[ "$skip_list" = ' ' ] || die '--skip cannot be used with remove'
	[ "$included_tasks" = ' ' ] || die '--include cannot be used with remove'
	[ "$profile_explicit" -eq 0 ] || die '--profile cannot be used with remove'
	remove_selected_tasks
	exit $?
fi

if [ "$profile_explicit" -eq 0 ] && [ "$selected_tasks" = ' ' ]; then
	profile=default
fi

run_selected_tasks
