#!/bin/sh
. "$repo_root/install/tasks/handlers/environment.sh"
. "$repo_root/install/tasks/handlers/configuration.sh"

task_registry_file=$repo_root/install/tasks/registry.tsv

task_field() {
	task_id=$1
	field_number=$2
	awk -F '\t' -v task_id="$task_id" -v field_number="$field_number" '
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
	awk -F '\t' '$0 !~ /^[[:space:]]*#/ && $2 == "-" { print $1 }' "$task_registry_file"
}

task_ids() {
	awk -F '\t' '$0 !~ /^[[:space:]]*#/ { printf "%s ", $1 }' "$task_registry_file"
}

task_exists() {
	if [ -z "${TASK_IDS+x}" ]; then
		TASK_IDS=$(task_ids)
	fi
	case " $TASK_IDS " in *" $1 "*) return 0 ;; esac
	return 1
}

task_children() {
	parent_id=$1
	awk -F '\t' -v parent_id="$parent_id" '$0 !~ /^[[:space:]]*#/ && $2 == parent_id { print $1 }' "$task_registry_file"
}

task_parent() {
	parent_id=$(task_field "$1" 2) || return 1
	[ "$parent_id" != "-" ] || return 1
	printf '%s\n' "$parent_id"
}

task_description() {
	task_field "$1" 3
}

task_category() {
	awk -F '\t' -v task_id="$1" '
		$0 !~ /^[[:space:]]*#/ { parent[$1] = $2 }
		END {
			while (parent[task_id] != "" && parent[task_id] != "-") {
				task_id = parent[task_id]
			}
			print toupper(task_id)
		}
	' "$task_registry_file"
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

task_cleanup_handler() {
	handler=$(task_field "$1" 7) || return 1
	[ "$handler" = "-" ] && return 0
	printf '%s\n' "$handler"
}

task_cleanup_argument() {
	argument=$(task_field "$1" 8) || return 1
	[ "$argument" = "-" ] && return 0
	printf '%s\n' "$argument"
}

task_run() {
	task_id=$1
	task_record=$(awk -F '\t' -v task_id="$task_id" '
		$0 !~ /^[[:space:]]*#/ && $1 == task_id {
			printf "%s\n%s\n", $5, $6
			found = 1
			exit
		}
		END {
			if (!found) {
				exit 1
			}
		}
	' "$task_registry_file") || return 2
	newline='
'
	handler=${task_record%%"$newline"*}
	argument=${task_record#*"$newline"}
	[ "$argument" != "-" ] || argument=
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

print_task_tree() {
	awk -F '\t' -v width="$UI_WIDTH" -v bold="$UI_BOLD" -v cyan="$UI_CYAN" -v reset="$UI_RESET" '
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
			for (i = 1; i <= root_count; i++) {
				if (i > 1) printf "\n"
				render(roots[i], 0)
			}
		}
	' "$task_registry_file"
}
