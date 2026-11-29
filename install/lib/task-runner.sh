#!/bin/sh

run_selected_tasks() {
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
	cleanup_skipped_tasks || die "failed to clean skipped task configuration"
	completed=0
	failed=0
	blocked=0
	failed_tasks=' '
	blocked_tasks=' '
	pending_tasks=
	set -- $resolved_tasks
	step=0
	while [ "$#" -gt 0 ]; do
		task=$1
		shift
		next_task=${1:-}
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
		if [ "$step" -gt 1 ]; then
			printf '\n'
		fi
		category=$(task_category "$task")
		ui_task_start "$step" "$selected_count" "$description" "$category"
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
}

is_skipped() {
	skip_candidate=$1
	while [ -n "$skip_candidate" ]; do
		case "$skip_list" in
			*" $skip_candidate "*) return 0 ;;
		esac
		skip_candidate=$(task_parent "$skip_candidate" || true)
	done
	return 1
}

cleanup_skipped_tasks() {
	for skipped_task in $(task_ids); do
		is_skipped "$skipped_task" || continue
		handler=$(task_cleanup_handler "$skipped_task" || true)
		[ -n "$handler" ] || continue
		case "$handler" in
			task_*) ;;
			*)
				ui_error "Invalid cleanup handler for $skipped_task"
				return 1
				;;
		esac
		command -v "$handler" >/dev/null 2>&1 || {
			ui_error "Cleanup handler is unavailable: $handler"
			return 1
		}
		argument=$(task_cleanup_argument "$skipped_task" || true)
		ui_info "Cleaning skipped task: $skipped_task"
		"$handler" "$argument" "$skipped_task" || return 1
	done
}
resolve_task() {
	task=$1
	ancestors=$2
	case " $ancestors " in *" $task "*) die "dependency cycle detected at $task" ;; esac
	ancestors="$ancestors $task"
	output=
	for dependency in $(task_dependencies "$task"); do
		task_exists "$dependency" || die "task $task declares unknown dependency: $dependency"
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

task_depth() {
	depth=0
	candidate=$1
	parent=$(task_parent "$candidate" || true)
	while [ -n "$parent" ]; do
		case "$resolved_tasks" in
			*" $parent "*) depth=$((depth + 1)) ;;
		esac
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
