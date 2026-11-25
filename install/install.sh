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
usage() {
	cat <<'EOF'
DOTFILES SETUP

Usage
  sh install/install.sh [options]

The default run executes every root task. Each task performs its own action
and then includes its nested tasks. Dependencies run before the tasks that
need them. A task selected more than once is executed only once.

Task discovery
  --list                    Show every task and its nested tasks
  --task ID                 Select a task and all of its descendants
  --only ID                 Alias for --task (repeatable)
  --skip ID                 Skip a task and its entire subtree (repeatable)
  --all                     Select all root tasks (the default)

Execution options
  --dry-run                 Preview actions without changing files
  --platform NAME           Force termux or linux instead of auto-detection
  --backup-and-replace      Back up conflicting files before replacing them
  --non-interactive         Do not prompt; fail on conflicts unless backup
                            replacement was explicitly enabled
  --help, -h                Show this help

How task selection works
  Selecting a parent includes its descendants. For example, selecting
  config.tmux runs the tmux task, its TPM task, and its config deployment
  task. Skipping config.tmux.tpm leaves the other tmux tasks selected.

  Dependencies are added automatically. For example, selecting config.fish
  also runs the environment checks and installs Fish if it is missing.
  A task cannot run when a required dependency is explicitly skipped or
  has failed.

Common workflows
  Run the complete setup:
    sh install/install.sh

  Inspect the available tasks:
    sh install/install.sh --list

  Set up only tmux:
    sh install/install.sh --task config.tmux

  Set up tmux without installing TPM:
    sh install/install.sh --task config.tmux --skip config.tmux.tpm

  Preview Fish setup:
    sh install/install.sh --task config.fish --dry-run

  Run environment preparation only:
    sh install/install.sh --task environment

  Force Linux platform detection:
    sh install/install.sh --platform linux

Notes
  --task and --skip can each be repeated. Skipping a parent skips every
  descendant. The installer never cleans Downloads. Configuration conflicts
  are preserved unless you explicitly approve replacement or use
  --backup-and-replace.

Environment
  The environment tasks support Termux and common Linux package managers.
  Linux package installation may require root or sudo. Changing the login
  shell may require authentication.

Color and terminal layout
  Output adapts to the terminal width and wraps continuation lines with
  matching indentation. Colors are used only in interactive terminals.
  Set NO_COLOR=1 to disable colors.
EOF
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
	for root in $(task_roots); do print_task_tree "$root" '' ''; done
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
ui_banner "Platform: ${platform:-auto-detect}"
ui_info "Selected $selected_count task actions"
completed=0
failed=0
blocked=0
failed_tasks=' '
step=0
for task in $resolved_tasks; do
	step=$((step + 1))
	description=$(task_description "$task")
	blocked_dependency=
	for dependency in $(task_dependencies "$task"); do
		case "$failed_tasks" in *" $dependency "*) blocked_dependency=$dependency; break ;; esac
	done
	parent=$(task_parent "$task" || true)
	while [ -n "$parent" ] && [ -z "$blocked_dependency" ]; do
		case "$failed_tasks" in *" $parent "*) blocked_dependency=$parent; break ;; esac
		parent=$(task_parent "$parent" || true)
	done
	if [ -n "$blocked_dependency" ]; then
		blocked=$((blocked + 1))
		failed_tasks="$failed_tasks$task "
		ui_task_blocked "$task (blocked by $blocked_dependency)"
		continue
	fi
	ui_task_start "$step" "$selected_count" "$description"
	if task_run "$task"; then
		completed=$((completed + 1))
		ui_task_success "$task"
	else
		failed=$((failed + 1))
		failed_tasks="$failed_tasks$task "
		ui_task_failure "$task"
	fi
done
ui_summary "$completed" "$failed" "$blocked"
[ "$failed" -eq 0 ]
