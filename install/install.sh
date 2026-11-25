#!/bin/sh
set -eu
repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
. "$repo_root/install/ui.sh"
. "$repo_root/install/tasks/registry.sh"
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
ui_workflow() {
	width=$(ui_width)
	command_prefix='  $ '
	command_text='sh install/install.sh'
	column=$((${#command_prefix} + ${#command_text}))
	printf '%s%s%s' "$command_prefix" "$UI_BLUE" "$command_text"
	while [ "$#" -gt 0 ]; do
		argument=$1
		case "$argument" in
			--task|--only|--skip|--platform)
				[ "$#" -ge 2 ] || break
				group="$argument $2"
				shift 2
				;;
			*)
				group=$argument
				shift
				;;
		esac
		if [ $((column + 1 + ${#group})) -gt "$width" ]; then
			printf '\n    '
			column=4
		else
			printf ' '
			column=$((column + 1))
		fi
		case "$group" in
			--only*|-h*) color=$UI_MAGENTA ;;
			--*) color=$UI_CYAN ;;
			*) color=$UI_YELLOW ;;
		esac
		case "$group" in
			*' '*)
				flag=${group%% *}
				value=${group#* }
				case "$flag" in
					--only) flag_color=$UI_MAGENTA ;;
					*) flag_color=$UI_CYAN ;;
				esac
				printf '%s%s%s %s%s%s' "$flag_color" "$flag" "$UI_RESET" "$UI_YELLOW" "$value" "$UI_RESET"
				;;
			*)
				printf '%s%s%s' "$color" "$group" "$UI_RESET"
				;;
		esac
		column=$((column + ${#group}))
	done
	printf '%s\n' "$UI_RESET"
}
usage() {
	ui_banner 'Command-line reference'
	ui_section 'Usage'
	if [ "$(ui_width)" -lt 36 ]; then
		printf '  %ssh install/install.sh%s\n    %s[OPTIONS]%s\n' "$UI_BLUE" "$UI_RESET" "$UI_YELLOW" "$UI_RESET"
	else
		printf '  %ssh install/install.sh%s %s[OPTIONS]%s\n' "$UI_BLUE" "$UI_RESET" "$UI_YELLOW" "$UI_RESET"
	fi
	ui_wrapped '  ' '  ' "$UI_DIM" 'Runs every root task by default. Selecting a task includes its descendants.'
	ui_section 'Task selection'
	usage_option '--list' 'Show the recursive task tree'
	usage_option '--task [ID]' 'Run a task and all descendants (repeatable)'
	usage_option '--only [ID]' 'Alias for --task' alias
	usage_option '--skip [ID]' 'Skip a task and its entire subtree (repeatable)'
	usage_option '--all' 'Run every root task (the default)'
	ui_section 'Execution'
	usage_option '--dry-run' 'Preview actions without changing files'
	usage_option '--platform [NAME]' 'Force termux or linux instead of auto-detection'
	usage_option '--backup-and-replace' 'Back up conflicting files before replacing them'
	usage_option '--non-interactive' 'Never prompt; fail on conflicts unless backup replacement is enabled'
	usage_option '--help' 'Show this help'
	usage_option '-h' 'Alias for --help' alias
	ui_section 'How task selection works'
	ui_wrapped '  ' '  ' "$UI_RESET" 'Selecting a parent includes its descendants. For example, selecting config.tmux runs the tmux task, its TPM task, and its configuration deployment task. Skipping config.tmux.tpm leaves the other tmux tasks selected.'
	ui_wrapped '  ' '  ' "$UI_RESET" 'Dependencies are added automatically. Selecting config.fish also checks the environment and installs Fish if it is missing. A task cannot run when a required dependency is explicitly skipped or has failed.'
	ui_section 'Common workflows'
	ui_workflow
	ui_workflow --list
	ui_workflow --task config.tmux
	ui_workflow --task config.tmux --skip config.tmux.tpm
	ui_workflow --task config.fish --dry-run
	ui_workflow --task environment
	ui_section 'Notes'
	ui_wrapped '  ' '  ' "$UI_RESET" 'The --task and --skip options can be repeated. Skipping a parent skips every descendant. The installer never cleans Downloads. Configuration conflicts are preserved unless you explicitly approve replacement or use --backup-and-replace.'
	ui_wrapped '  ' '  ' "$UI_RESET" 'Linux package installation may require root or sudo. Changing the login shell may require authentication.'
	ui_wrapped '  ' '  ' "$UI_RESET" 'Output adapts to the terminal width. Colors are used only in interactive terminals; set NO_COLOR=1 to disable them.'
}
die() { ui_error "$*"; exit 2; }
while [ "$#" -gt 0 ]; do
	case "$1" in
		--list|list) list_only=1 ;;
		--all) selected_tasks=' ' ;;
		--dry-run) dry_run=1 ;;
		--task|--only)
			[ "$#" -ge 2 ] || die "$1 requires a task ID"
			case " $(task_ids) " in *" $2 "*) ;; *) die "unknown task: $2" ;; esac
			selected_tasks="$selected_tasks$2 "
			shift ;;
		--skip)
			[ "$#" -ge 2 ] || die "--skip requires a task ID"
			case " $(task_ids) " in *" $2 "*) ;; *) die "unknown task: $2" ;; esac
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
	root_index=0
	root_count=$(task_roots | wc -w | tr -d ' ')
	for root in $(task_roots); do
		[ "$root_index" -eq 0 ] || printf '\n'
		continuation_prefix='│'
		print_task_tree "$root" '' '' "$continuation_prefix"
		root_index=$((root_index + 1))
	done
	exit 0
fi
deploy_config() {
	component=$1
	set -- --component "$component"
	[ "$dry_run" -eq 0 ] || set -- "$@" --dry-run
	[ -z "$platform" ] || set -- "$@" --platform "$platform"
	[ "$backup_replace" -eq 0 ] || set -- "$@" --backup-and-replace
	[ "$non_interactive" -eq 0 ] || set -- "$@" --non-interactive
	sh "$repo_root/install/deploy-config.sh" "$@"
}
is_skipped() (
	task=$1
	while [ -n "$task" ]; do
		case "$skip_list" in
			*" $task "*) return 0 ;;
		esac
		task=$(task_parent "$task" || true)
	done
	return 1
)
resolve_task() {
	task=$1
	ancestors=$2
	case " $ancestors " in *" $task "*) die "dependency cycle detected at $task" ;; esac
	ancestors="$ancestors $task"
	output=
	for dependency in $(task_dependencies "$task"); do
		case " $(task_ids) " in *" $dependency "*) ;; *) die "task $task declares unknown dependency: $dependency" ;; esac
		is_skipped "$dependency" && die "task $task requires skipped dependency $dependency"
		dependency_output=$(resolve_task "$dependency" "$ancestors") || return 1
		output="$output $dependency_output"
	done
	printf '%s %s' "$output" "$task"
}
expand_task() {
	task=$1
	is_skipped "$task" && return 0
	resolved=$(resolve_task "$task" '')
	printf '%s
' "$resolved"
	for child in $(task_children "$task"); do expand_task "$child"; done
}
roots=$selected_tasks
[ "$roots" != ' ' ] || roots=" $(task_roots) "
resolved_tasks=' '
for root in $roots; do
	for task in $(expand_task "$root"); do
		case "$resolved_tasks" in *" $task "*) ;; *) resolved_tasks="$resolved_tasks$task " ;; esac
	done
done
set -- $resolved_tasks
selected_count=$#
[ "$selected_count" -gt 0 ] || die "no tasks selected"
ui_banner
ui_info "Platform: ${platform:-auto-detect}"
ui_info "Selected $selected_count task actions"
completed=0
failed=0
blocked=0
failed_tasks=' '
blocked_tasks=' '
pending_tasks=
task_depth() {
	depth=0
	candidate=$1
	parent=$(task_parent "$candidate" || true)
	while [ -n "$parent" ]; do
		depth=$((depth + 1))
		parent=$(task_parent "$parent" || true)
	done
	printf '%s' "$depth"
}
is_descendant_of() {
	candidate=$1
	ancestor=$2
	while candidate_parent=$(task_parent "$candidate" || true) && [ -n "$candidate_parent" ]; do
		[ "$candidate_parent" = "$ancestor" ] && return 0
		candidate=$candidate_parent
	done
	return 1
}
set -- $resolved_tasks
step=0
while [ "$#" -gt 0 ]; do
	task=$1
	shift
	next_task=${1:-}
	step=$((step + 1))
	description=$(task_description "$task")
	depth=0
	parent=$(task_parent "$task" || true)
	while [ -n "$parent" ]; do
		depth=$((depth + 1))
		parent=$(task_parent "$parent" || true)
	done
	blocked_dependency=
	for dependency in $(task_dependencies "$task"); do
		case "$failed_tasks" in *" $dependency "*) blocked_dependency=$dependency; break ;; esac
	done
	parent=$(task_parent "$task" || true)
	while [ -n "$parent" ] && [ -z "$blocked_dependency" ]; do
		case "$failed_tasks" in *" $parent "*) blocked_dependency=$parent; break ;; esac
		parent=$(task_parent "$parent" || true)
	done
	if [ "$step" -gt 1 ]; then
		ui_task_separator "$depth"
	fi
	ui_task_start "$step" "$selected_count" "$description" "$depth"
	if [ -n "$blocked_dependency" ]; then
		blocked=$((blocked + 1))
		failed_tasks="$failed_tasks$task "
		blocked_tasks="$blocked_tasks$task "
		ui_error "Blocked by dependency: $blocked_dependency"
	elif task_run "$task"; then
		completed=$((completed + 1))
	else
		failed=$((failed + 1))
		failed_tasks="$failed_tasks$task "
	fi
	if [ -n "$(task_children "$task")" ]; then
		pending_tasks="${pending_tasks}${pending_tasks:+ }$task"
	else
		case "$blocked_tasks" in
			*" $task "*) ui_task_blocked "$task" ;;
			*)
				case "$failed_tasks" in
					*" $task "*) ui_task_failed "$task" ;;
					*) ui_task_complete "$task" ;;
				esac
				;;
		esac
	fi
	while [ -n "$pending_tasks" ]; do
		pending=${pending_tasks##* }
		if [ -n "$next_task" ] && is_descendant_of "$next_task" "$pending"; then
			break
		fi
		if [ "$pending_tasks" = "$pending" ]; then
			pending_tasks=
		else
			pending_tasks=${pending_tasks% "$pending"}
		fi
		UI_TASK_GUIDE=$(ui_task_guide "$(task_depth "$pending")")
		export UI_TASK_GUIDE
		case "$blocked_tasks" in
			*" $pending "*) ui_task_blocked "$pending" ;;
			*)
				case "$failed_tasks" in
					*" $pending "*) ui_task_failed "$pending" ;;
					*) ui_task_complete "$pending" ;;
				esac
				;;
		esac
	done
done
ui_summary "$completed" "$failed" "$blocked"
[ "$failed" -eq 0 ]
