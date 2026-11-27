#!/bin/sh

ui_init() {
	UI_RESET=
	UI_BOLD=
	UI_DIM=
	UI_CYAN=
	UI_BLUE=
	UI_GREEN=
	UI_YELLOW=
	UI_RED=
	UI_TASK_INDENT=${UI_TASK_INDENT:-}
	export UI_TASK_INDENT
	if [ -t 1 ] && [ -z "${NO_COLOR:-}" ] && [ "${TERM:-dumb}" != dumb ]; then
		UI_RESET=$(printf '\033[0m')
		UI_BOLD=$(printf '\033[1m')
		UI_DIM=$(printf '\033[2m')
		UI_CYAN=$(printf '\033[36m')
		UI_BLUE=$(printf '\033[34m')
		UI_GREEN=$(printf '\033[32m')
		UI_YELLOW=$(printf '\033[33m')
		UI_RED=$(printf '\033[31m')
	fi
}

ui_indent() {
	depth=$1
	indent=
	while [ "$depth" -gt 0 ]; do
		indent="${indent}  "
		depth=$((depth - 1))
	done
	printf '%s' "$indent"
}

ui_banner() {
	printf '\n%s%sDOTFILES SETUP%s\n' "$UI_BOLD" "$UI_CYAN" "$UI_RESET"
	if [ -n "${1:-}" ]; then
		printf '%s\n' "$1"
	fi
	printf '\n'
}

ui_section() {
	printf '\n%s%s%s\n' "$UI_BOLD$UI_BLUE" "$1" "$UI_RESET"
}

ui_help_option() {
	option=$1
	description=$2
	printf '  %s%-28s%s %s\n' "$UI_CYAN" "$option" "$UI_RESET" "$description"
}

ui_task_tree_line() {
	indent=$1
	task=$2
	description=$(task_description "$task")
	printf '%s%s%s%s  %s\n' "$indent" "$UI_BOLD$UI_CYAN" "$task" "$UI_RESET" "$description"
}

ui_log() (
	level=$1
	message=$2
	case "$level" in
		i) marker=i; color=$UI_CYAN ;;
		s) marker=ok; color=$UI_GREEN ;;
		w) marker='!'; color=$UI_YELLOW ;;
		e) marker=x; color=$UI_RED ;;
		*) marker=i; color=$UI_RESET ;;
	esac
	printf '%s%s[%s]%s %s\n' "${UI_TASK_INDENT:-}" "$color" "$marker" "$UI_RESET" "$message"
)

ui_info() {
	ui_log i "$*"
}

ui_detail() {
	printf '%s  %s%s%s\n' "${UI_TASK_INDENT:-}" "$UI_DIM" "$*" "$UI_RESET"
}

ui_success() {
	ui_log s "$*"
}

ui_warning() {
	ui_log w "$*" >&2
}

ui_error() {
	ui_log e "$*" >&2
}

ui_task_start() {
	UI_TASK_INDENT=$(ui_indent "$4")
	export UI_TASK_INDENT
	printf '%s%s[%s/%s]%s %s\n' "$UI_TASK_INDENT" "$UI_BOLD$UI_CYAN" "$1" "$2" "$UI_RESET" "$3"
}

ui_task_status() (
	status=$1
	task=$2
	indent=$(ui_indent "$(task_depth "$task")")
	case "$status" in
		complete) label=done; color=$UI_GREEN ;;
		failed) label=failed; color=$UI_RED ;;
		blocked) label=blocked; color=$UI_YELLOW ;;
	esac
	printf '%s%s[%s]%s %s\n' "$indent" "$color" "$label" "$UI_RESET" "$task"
)

ui_task_complete() {
	ui_task_status complete "$1"
}

ui_task_failed() {
	ui_task_status failed "$1" >&2
}

ui_task_blocked() {
	ui_task_status blocked "$1"
}

ui_summary() {
	printf '\nSummary: %s%s completed%s, %s%s failed%s, %s%s blocked%s\n' \
		"$UI_GREEN" "$1" "$UI_RESET" \
		"$UI_RED" "$2" "$UI_RESET" \
		"$UI_YELLOW" "$3" "$UI_RESET"
}
