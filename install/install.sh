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
Usage: sh install/install.sh [options]
Run a task and all of its nested tasks, or run every root task.
Selection:
  --list                    List the task tree
  --all                     Run every root task (the default)
  --task ID                 Run a task and its descendants (repeatable)
  --skip ID                 Skip a task and its entire subtree (repeatable)
Execution:
  --dry-run                 Preview actions without changing files
  --platform NAME           Select termux or linux (auto-detected)
  --backup-and-replace      Back up unmanaged config conflicts
  --non-interactive         Stop on conflicts unless backup is explicit
  --help                    Show this help
Examples:
  sh install/install.sh
  sh install/install.sh --task config
  sh install/install.sh --task config.tmux
  sh install/install.sh --task config.tmux --skip config.tmux.tpm
  sh install/install.sh --task config.tmux.config --dry-run
EOF
}
die() { ui_error "$*"; exit 2; }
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
