#!/bin/sh

cleanup_skipped_deployments() {
	for task in $(task_ids); do
		is_skipped "$task" || continue
		cleanup_handler=$(task_cleanup_action "$task" || true)
		[ -n "$cleanup_handler" ] || continue
		argument=$(task_argument "$task" || true)
		command -v "$cleanup_handler" >/dev/null 2>&1 || {
			ui_error "Cleanup handler is unavailable for $task: $cleanup_handler"
			return 1
		}
		"$cleanup_handler" "$argument" "$task" || return 1
	done
}

task_selected_for_removal() {
	[ "$selected_tasks" = ' ' ] && return 0
	remove_candidate=$1
	while [ -n "$remove_candidate" ]; do
		case "$selected_tasks" in
			*" $remove_candidate "*) return 0 ;;
		esac
		remove_candidate=$(task_parent "$remove_candidate" || true)
	done
	return 1
}

remove_selected_tasks() {
	removal_tasks=
	for task in $(task_ids); do
		cleanup_handler=$(task_cleanup_action "$task" || true)
		[ -n "$cleanup_handler" ] || continue
		task_selected_for_removal "$task" || continue
		removal_tasks="$removal_tasks $task"
	done

	set -- $removal_tasks
	remove_count=$#
	ui_banner 'Remove managed task artifacts'
	if [ "$remove_count" -eq 0 ]; then
		ui_info 'No removable managed artifacts are registered for the selected task.'
		return 0
	fi
	ui_info "Selected $remove_count cleanup actions"
	if [ "$dry_run" -eq 0 ] && [ "$non_interactive" -eq 0 ]; then
		[ -t 0 ] || {
			ui_error 'Removal requires terminal confirmation; use --non-interactive to proceed without a prompt.'
			return 2
		}
		printf 'Remove the selected managed artifacts? [y/N] ' >&2
		IFS= read -r remove_answer || remove_answer=
		case "$remove_answer" in
			y|Y|yes|YES) ;;
			*) ui_info 'Removal cancelled.'; return 0 ;;
		esac
	fi

	completed=0
	failed=0
	step=0
	for task do
		step=$((step + 1))
		description=$(task_description "$task")
		category=$(task_category "$task")
		ui_task_start "$step" "$remove_count" "$description" "$category"
		cleanup_handler=$(task_cleanup_action "$task")
		argument=$(task_argument "$task" || true)
		if "$cleanup_handler" "$argument" "$task"; then
			completed=$((completed + 1))
			ui_task_complete "$task"
		else
			failed=$((failed + 1))
			ui_task_failed "$task"
		fi
	done
	ui_summary "$completed" "$failed" 0
	[ "$failed" -eq 0 ]
}

run_selected_tasks() {
	resolved_tasks=' '
	if [ -n "$profile" ]; then
		profile_root_tasks=$(profile_tasks "$profile") || die "unknown installation profile: $profile"
		profile_excluded_tasks=$(profile_excludes "$profile") || die "unknown installation profile: $profile"
		profile_user_skips=$skip_list
		skip_list="$skip_list $profile_excluded_tasks "
		for root in $profile_root_tasks; do
			for task in $(expand_task "$root"); do
				case "$resolved_tasks" in *" $task "*) ;; *) resolved_tasks="$resolved_tasks$task " ;; esac
			done
		done
		skip_list=$profile_user_skips
	fi
	for root in $selected_tasks $included_tasks; do
		for task in $(expand_task "$root"); do
			case "$resolved_tasks" in *" $task "*) ;; *) resolved_tasks="$resolved_tasks$task " ;; esac
		done
	done
	cleanup_skipped_deployments || die 'failed to clean links for skipped configuration tasks'
	set -- $resolved_tasks
	selected_count=$#
	[ "$selected_count" -gt 0 ] || die "no tasks selected"
	ui_banner
	if [ -n "$profile" ]; then
		ui_info "Profile: $profile"
		ui_detail "$(profile_description "$profile")"
	fi
	ui_info "Platform: ${platform:-auto-detect}"
	ui_info "Selected $selected_count task actions"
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
	for child in $(task_children "$task"); do
		child_mode=$(task_field "$child" 7)
		case "$child_mode" in dependency) continue ;; esac
		expand_task "$child"
	done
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
