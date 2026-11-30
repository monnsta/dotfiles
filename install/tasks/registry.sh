#!/bin/sh
. "$repo_root/install/tasks/handlers/environment.sh"
. "$repo_root/install/tasks/handlers/tools.sh"
. "$repo_root/install/tasks/handlers/configuration.sh"

task_registry_file=$repo_root/install/tasks/registry.tsv
task_registry_tab=$(printf '\t')

task_field() {
	registry_lookup_id=$1
	registry_field_number=$2
	while IFS="$task_registry_tab" read -r registry_id registry_parent registry_description registry_dependencies registry_handler registry_argument registry_mode registry_cleanup; do
		case "$registry_id" in ''|'#'*) continue ;; esac
		[ "$registry_id" = "$registry_lookup_id" ] || continue
		case "$registry_field_number" in
			1) registry_value=$registry_id ;;
			2) registry_value=$registry_parent ;;
			3) registry_value=$registry_description ;;
			4) registry_value=$registry_dependencies ;;
			5) registry_value=$registry_handler ;;
			6) registry_value=$registry_argument ;;
			7) registry_value=$registry_mode ;;
			8) registry_value=$registry_cleanup ;;
			*) return 1 ;;
		esac
		printf '%s\n' "$registry_value"
		return 0
	done < "$task_registry_file"
	return 1
)

task_roots() {
	while IFS="$task_registry_tab" read -r registry_id registry_parent registry_description registry_dependencies registry_handler registry_argument registry_mode registry_cleanup; do
		case "$registry_id" in ''|'#'*) continue ;; esac
		[ "$registry_parent" = "-" ] && printf '%s\n' "$registry_id"
	done < "$task_registry_file"
	return 0
)

task_ids() {
	while IFS="$task_registry_tab" read -r registry_id registry_parent registry_description registry_dependencies registry_handler registry_argument registry_mode registry_cleanup; do
		case "$registry_id" in ''|'#'*) continue ;; esac
		printf '%s ' "$registry_id"
	done < "$task_registry_file"
	return 0
)

task_exists() {
	if [ -z "${TASK_IDS+x}" ]; then
		TASK_IDS=$(task_ids)
	fi
	case " $TASK_IDS " in *" $1 "*) return 0 ;; esac
	return 1
}

task_children() {
	registry_parent_id=$1
	while IFS="$task_registry_tab" read -r registry_id registry_parent registry_description registry_dependencies registry_handler registry_argument registry_mode registry_cleanup; do
		case "$registry_id" in ''|'#'*) continue ;; esac
		[ "$registry_parent" = "$registry_parent_id" ] && printf '%s\n' "$registry_id"
	done < "$task_registry_file"
	return 0
)

task_parent() {
	parent_id=$(task_field "$1" 2) || return 1
	[ "$parent_id" != "-" ] || return 1
	printf '%s\n' "$parent_id"
)

task_description() {
	task_field "$1" 3
)

task_category() {
	registry_category_id=$1
	while registry_category_parent=$(task_parent "$registry_category_id" || true) && [ -n "$registry_category_parent" ]; do
		registry_category_id=$registry_category_parent
	done
	case "$registry_category_id" in
		environment) printf 'ENVIRONMENT\n' ;;
		config) printf 'CONFIG\n' ;;
		tools) printf 'TOOLS\n' ;;
		*) printf '%s\n' "$registry_category_id" | tr '[:lower:]' '[:upper:]' ;;
	esac
)

task_dependencies() {
	dependencies=$(task_field "$1" 4) || return 1
	[ "$dependencies" = "-" ] && return 0
	printf '%s\n' "$dependencies"
)

task_action() {
	task_field "$1" 5
)

task_argument() {
	argument=$(task_field "$1" 6) || return 1
	[ "$argument" = "-" ] && return 0
	printf '%s\n' "$argument"
)

task_cleanup_action() {
	cleanup_action=$(task_field "$1" 8) || return 1
	if [ -z "$cleanup_action" ] || [ "$cleanup_action" = "-" ]; then
		return 0
	fi
	printf '%s\n' "$cleanup_action"
)

task_run() {
	task_run_id=$1
	task_run_handler=
	task_run_argument=
	while IFS="$task_registry_tab" read -r registry_id registry_parent registry_description registry_dependencies registry_handler registry_argument registry_mode registry_cleanup; do
		[ "$registry_id" = "$task_run_id" ] || continue
		task_run_handler=$registry_handler
		task_run_argument=$registry_argument
		break
	done < "$task_registry_file"
	[ -n "$task_run_handler" ] || return 2
	[ "$task_run_argument" != "-" ] || task_run_argument=
	case "$task_run_handler" in
		task_*) ;;
		*)
			ui_error "Invalid task handler for $task_run_id"
			return 2
			;;
	esac
	command -v "$task_run_handler" >/dev/null 2>&1 || {
		ui_error "Task handler is unavailable: $task_run_handler"
		return 2
	}
	"$task_run_handler" "$task_run_argument" "$task_run_id"
}

print_task_tree() {
	selected_task=${1:-}
	max_depth=${2:--1}
	awk -F '\t' -v width="$UI_WIDTH" -v bold="$UI_BOLD" -v cyan="$UI_CYAN" -v reset="$UI_RESET" -v selected_task="$selected_task" -v max_depth="$max_depth" '
		function wrap_description(description, prefix, available, first_line, words, count, i, word, line) {
			if (available < 1) available = 1
			count = split(description, words, /[[:space:]]+/)
			line = ""
			for (i = 1; i <= count; i++) {
				word = words[i]
				while (length(word) > available) {
					if (line != "") {
						if (first_line) printf "%s", line
						else printf "%s%s", prefix, line
						printf "\n"
						first_line = 0
						line = ""
					}
					if (first_line) printf "%s", substr(word, 1, available)
					else printf "%s%s", prefix, substr(word, 1, available)
					printf "\n"
					first_line = 0
					word = substr(word, available + 1)
				}
				if (word == "") continue
				if (line == "") line = word
				else if (length(line) + 1 + length(word) <= available) line = line " " word
				else {
					if (first_line) printf "%s", line
					else printf "%s%s", prefix, line
					printf "\n"
					first_line = 0
					line = word
				}
			}
			if (line != "") {
				if (first_line) printf "%s", line
				else printf "%s%s", prefix, line
			}
			printf "\n"
		}
		function render(id, depth, child, indent, padding, prefix, prefix_width) {
			if (max_depth >= 0 && depth > max_depth) return
			indent = sprintf("%*s", depth * 2, "")
			if (width < 52) {
				printf "%s%s%s%s%s\n", indent, bold, cyan, id, reset
				prefix = indent "  "
				prefix_width = length(prefix)
				wrap_description(description[id], prefix, width - prefix_width, 0)
			} else {
				padding = 28 - length(id)
				if (padding < 2) padding = 2
				printf "%s%s%s%s%*s", indent, bold cyan, id, reset, padding, ""
				prefix = indent id sprintf("%*s", padding, "")
				prefix_width = length(prefix)
				wrap_description(description[id], sprintf("%*s", prefix_width, ""), width - prefix_width, 1)
			}
			for (child = first_child[id]; child != ""; child = next_sibling[child]) {
				render(child, depth + 1)
			}
		}

		$0 !~ /^[[:space:]]*#/ {
			description[$1] = $3
			if ($2 == "-") {
				root_count++
				roots[root_count] = $1
			} else {
				if (last_child[$2] != "") next_sibling[last_child[$2]] = $1
				else first_child[$2] = $1
				last_child[$2] = $1
			}
		}
		END {
			if (selected_task != "") {
				if (!(selected_task in description)) {
					exit 1
				}
				render(selected_task, 0)
			} else {
				for (i = 1; i <= root_count; i++) {
					if (i > 1) printf "\n"
					render(roots[i], 0)
				}
			}
		}
	' "$task_registry_file"
)
