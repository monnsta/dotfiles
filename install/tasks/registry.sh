#!/bin/sh
. "$repo_root/install/tasks/environment.sh"
. "$repo_root/install/tasks/configuration.sh"

task_registry_file=$repo_root/install/tasks/registry.tsv

task_field() {
	task_id=$1
	field_number=$2
	awk -F '|' -v task_id="$task_id" -v field_number="$field_number" '
		$0 !~ /^[[:space:]]*#/ && $1 == task_id {
			print $field_number
			found = 1
			exit
		}
		END {
			if (!found) {
				exit 1
			}
		}
	' "$task_registry_file"
}

task_roots() {
	awk -F '|' '$0 !~ /^[[:space:]]*#/ && $2 == "-" { print $1 }' "$task_registry_file"
}

task_ids() {
	awk -F '|' '$0 !~ /^[[:space:]]*#/ { printf "%s ", $1 }' "$task_registry_file"
}

task_children() {
	parent_id=$1
	awk -F '|' -v parent_id="$parent_id" '$0 !~ /^[[:space:]]*#/ && $2 == parent_id { print $1 }' "$task_registry_file"
}

task_parent() {
	parent_id=$(task_field "$1" 2) || return 1
	[ "$parent_id" != "-" ] || return 1
	printf '%s\n' "$parent_id"
}

task_description() {
	task_field "$1" 3
}

task_dependencies() {
	dependencies=$(task_field "$1" 4) || return 1
	[ "$dependencies" = "-" ] && return 0
	printf '%s\n' "$dependencies"
}

task_action() {
	task_field "$1" 5
}

task_argument() {
	argument=$(task_field "$1" 6) || return 1
	[ "$argument" = "-" ] && return 0
	printf '%s\n' "$argument"
}

task_run() {
	task_id=$1
	handler=$(task_action "$task_id") || return 2
	argument=$(task_argument "$task_id") || return 2
	case "$handler" in
		task_*) ;;
		*)
			ui_error "Invalid task handler for $task_id"
			return 2
			;;
	esac
	command -v "$handler" >/dev/null 2>&1 || {
		ui_error "Task handler is unavailable: $handler"
		return 2
	}
	"$handler" "$argument" "$task_id"
}

print_task_tree() (
	task=$1
	prefix=$2
	branch=$3
	continuation_prefix=$4
	case "$branch" in
		'├── '*) continuation_prefix="$prefix│   " ;;
		'╰── '*) continuation_prefix="$prefix    " ;;
		*) continuation_prefix=$continuation_prefix ;;
	esac
	description=$(task_description "$task")
	ui_task_tree_line "$prefix" "$branch" "$task" "$continuation_prefix" "$description"
	children=$(task_children "$task")
	[ -n "$children" ] || exit 0
	case "$branch" in
		'╰── ') children_prefix="$prefix    " ;;
		'├── ') children_prefix="$prefix│   " ;;
		*) children_prefix=$prefix ;;
	esac
	count=$(printf '%s\n' "$children" | wc -w | tr -d ' ')
	index=0
	for child in $children; do
		index=$((index + 1))
		if [ "$index" -eq "$count" ]; then
			child_branch='╰── '
		else
			child_branch='├── '
		fi
		print_task_tree "$child" "$children_prefix" "$child_branch" ""
	done
)
