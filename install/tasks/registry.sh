#!/bin/sh
. "$repo_root/install/tasks/handlers/environment.sh"
. "$repo_root/install/tasks/handlers/tools.sh"
. "$repo_root/install/tasks/handlers/configuration.sh"
. "$repo_root/install/tasks/handlers/projects.sh"

task_registry_file=$repo_root/install/tasks/registry.tsv
task_registry_base_file=$task_registry_file
task_registry_tab=$(printf '\t')
projects_manifest_file=\${DOTFILES_PROJECTS_FILE:-\${XDG_CONFIG_HOME:-\${HOME:-.}/.config}/dotfiles/projects.tsv}

task_registry_prepare() {
	[ -f "$projects_manifest_file" ] || return 0
	awk -F '\t' '
		$0 ~ /^[[:space:]]*#/ || NF == 0 { next }
		NF != 4 || $1 !~ /^[A-Za-z0-9][A-Za-z0-9_-]*$/ ||
		$2 == "" || $2 ~ /[[:space:]]/ ||
		$3 == "" || $3 ~ /^\// || $3 ~ /(^|\/)\.\.?($|\/)/ || $3 ~ /\\/ ||
		$4 == "" || $4 ~ /[[:space:]]/ || seen[$1]++ { invalid = 1 }
		END { exit invalid }
	' "$projects_manifest_file" || {
		ui_error "Invalid project manifest: $projects_manifest_file"
		ui_detail 'Each row must contain: name, Git URL, HOME-relative destination, and branch/tag (or -).'
		return 1
	}

	registry_cache_root=\${XDG_CACHE_HOME:-\${HOME:-.}/.cache}/dotfiles
	mkdir -p "$registry_cache_root" || {
		ui_error "Unable to create task registry cache: $registry_cache_root"
		return 1
	}
	registry_temp=$(mktemp "$registry_cache_root/registry.XXXXXX") || return 1
	if ! cat "$task_registry_base_file" > "$registry_temp"; then
		rm -f "$registry_temp"
		return 1
	fi
	while IFS="$task_registry_tab" read -r project_name project_url project_destination project_ref || [ -n "\${project_name:-}" ]; do
		case "$project_name" in ''|'#'*) continue ;; esac
		printf 'projects.%s\tprojects\tClone %s\t-\ttask_clone_project\t%s\t-\t-\n' \
			"$project_name" "$project_name" "$project_name" >> "$registry_temp"
	done < "$projects_manifest_file"
	registry_cache_file=$registry_cache_root/registry.tsv
	if ! mv -f "$registry_temp" "$registry_cache_file"; then
		rm -f "$registry_temp"
		return 1
	fi
	task_registry_file=$registry_cache_file
}

task_registry_prepare || exit 2

task_field() (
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

task_roots() (
	while IFS="$task_registry_tab" read -r registry_id registry_parent registry_description registry_dependencies registry_handler registry_argument registry_mode registry_cleanup; do
		case "$registry_id" in ''|'#'*) continue ;; esac
		[ "$registry_parent" = "-" ] && printf '%s\n' "$registry_id"
	done < "$task_registry_file"
	return 0
)

task_ids() (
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

task_children() (
	registry_parent_id=$1
	while IFS="$task_registry_tab" read -r registry_id registry_parent registry_description registry_dependencies registry_handler registry_argument registry_mode registry_cleanup; do
		case "$registry_id" in ''|'#'*) continue ;; esac
		[ "$registry_parent" = "$registry_parent_id" ] && printf '%s\n' "$registry_id"
	done < "$task_registry_file"
	return 0
)

task_parent() (
	parent_id=$(task_field "$1" 2) || return 1
	[ "$parent_id" != "-" ] || return 1
	printf '%s\n' "$parent_id"
)

task_description() (
	task_field "$1" 3
)

task_category() (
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

task_dependencies() (
	dependencies=$(task_field "$1" 4) || return 1
	[ "$dependencies" = "-" ] && return 0
	printf '%s\n' "$dependencies"
)

task_action() (
	task_field "$1" 5
)

task_argument() (
	argument=$(task_field "$1" 6) || return 1
	[ "$argument" = "-" ] && return 0
	printf '%s\n' "$argument"
)

task_cleanup_action() (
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

print_task_tree() (
	selected_task=${1:-}
	max_depth=${2:--1}
	awk -F '\t' -v width="$UI_WIDTH" -v bold="$UI_BOLD" -v cyan="$UI_CYAN" -v reset="$UI_RESET" -v selected_task="$selected_task" -v max_depth="$max_depth" '
		function print_description_line(line, first_line, indent_width) {
			if (!first_line) printf "%*s", indent_width, ""
			printf "%s\n", line
		}
		function wrap_description(description, indent_width, available, first_line, words, count, i, word, line) {
			if (available < 1) available = 1
			count = split(description, words, /[[:space:]]+/)
			line = ""
			for (i = 1; i <= count; i++) {
				word = words[i]
				while (length(word) > available) {
					if (line != "") {
						print_description_line(line, first_line, indent_width)
						first_line = 0
						line = ""
					}
					if (first_line) printf "%s\n", substr(word, 1, available)
					else printf "%*s%s\n", indent_width, "", substr(word, 1, available)
					first_line = 0
					word = substr(word, available + 1)
				}
				if (word == "") continue
				if (line == "") line = word
				else if (length(line) + 1 + length(word) <= available) line = line " " word
				else {
					print_description_line(line, first_line, indent_width)
					first_line = 0
					line = word
				}
			}
			if (line != "") print_description_line(line, first_line, indent_width)
		}
		function render(id, depth, child, indent, padding, indent_width) {
			if (max_depth >= 0 && depth > max_depth) return
			indent = sprintf("%*s", depth * 2, "")
			if (width < 52) {
				printf "%s%s%s%s%s\n", indent, bold, cyan, id, reset
				indent_width = length(indent) + 2
				wrap_description(description[id], indent_width, width - indent_width, 0)
			} else {
				padding = 28 - length(id)
				if (padding < 2) padding = 2
				printf "%s%s%s%s%*s", indent, bold cyan, id, reset, padding, ""
				indent_width = length(indent) + length(id) + padding
				wrap_description(description[id], indent_width, width - indent_width, 1)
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
