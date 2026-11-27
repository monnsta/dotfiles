#!/bin/sh

ui_init() {
	UI_RESET= UI_BOLD= UI_DIM= UI_CYAN= UI_BLUE= UI_GREEN= UI_YELLOW= UI_RED=
	if [ -z "${UI_WIDTH:-}" ]; then
		width=
		if [ -t 1 ] && [ "${TERM:-dumb}" != dumb ] && command -v tput >/dev/null 2>&1; then
			width=$(tput cols 2>/dev/null || true)
		fi
		case "$width" in ''|*[!0-9]*) width=${COLUMNS:-80} ;; esac
		case "$width" in ''|*[!0-9]*) width=80 ;; esac
		UI_WIDTH=$width
	fi
	case "$UI_WIDTH" in ''|*[!0-9]*) UI_WIDTH=80 ;; esac
	[ "$UI_WIDTH" -ge 20 ] || UI_WIDTH=20
	export UI_WIDTH UI_TASK_INDENT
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
	while [ "$depth" -gt 0 ]; do
		printf '  '
		depth=$((depth - 1))
	done
}

ui_wrap_message() (
	prefix=$1
	prefix_width=$2
	continuation=$3
	color=$4
	message=$5
	available=$((UI_WIDTH - prefix_width))
	[ "$available" -ge 1 ] || available=1
	if [ "${#message}" -le "$available" ]; then
		printf '%s%s%s%s\n' "$color" "$prefix" "$message" "$UI_RESET"
		exit 0
	fi
	printf '%s\n' "$message" | fold -s -w "$available" | {
		first_line=1
		while IFS= read -r line || [ -n "$line" ]; do
			if [ "$first_line" -eq 1 ]; then
				printf '%s' "$prefix"
				first_line=0
			else
				printf '%s' "$continuation"
			fi
			printf '%s%s%s\n' "$color" "$line" "$UI_RESET"
		done
	}
)

ui_banner() {
	printf '\n%s%sDOTFILES SETUP%s\n' "$UI_BOLD" "$UI_CYAN" "$UI_RESET"
	if [ -n "${1:-}" ]; then ui_wrap_message '' 0 '' "$UI_DIM" "$1"; fi
	printf '\n'
}

ui_section() {
	printf '\n%s%s%s\n' "$UI_BOLD$UI_BLUE" "$1" "$UI_RESET"
}

ui_help_option() {
	option=$1
	description=$2
	if [ "$UI_WIDTH" -lt 52 ]; then
		printf '  %s%s%s\n' "$UI_CYAN" "$option" "$UI_RESET"
		ui_wrap_message '    ' 4 '    ' "$UI_RESET" "$description"
		printf '\n'
		return
	fi
	option_column=$(printf '%-22s' "$option")
	prefix="  $UI_CYAN$option_column$UI_RESET  "
	continuation=$(printf '%26s' '')
	ui_wrap_message "$prefix" 26 "$continuation" "$UI_RESET" "$description"
}

ui_detail() {
	prefix="${UI_TASK_INDENT:-}  "
	prefix_width=${#prefix}
	ui_wrap_message "$prefix" "$prefix_width" "$prefix" "$UI_DIM" "$*"
}

ui_command() {
	ui_wrap_message '  ' 2 '  ' "$UI_RESET" "$1"
}

ui_task_tree_line() {
	indent=$1
	task=$2
	depth=$3
	description=$(task_description "$task")
	if [ "$UI_WIDTH" -lt 52 ]; then
		printf '%s%s%s%s\n' "$indent" "$UI_BOLD$UI_CYAN" "$task" "$UI_RESET"
		prefix="$indent  "
		prefix_width=$((2 + depth * 2))
		ui_wrap_message "$prefix" "$prefix_width" "$prefix" "$UI_RESET" "$description"
		return
	fi
	padding=$((28 - ${#task}))
	[ "$padding" -ge 2 ] || padding=2
	printf '%s%s%s%*s' "$indent" "$UI_BOLD$UI_CYAN" "$task" "$padding" ''
	prefix_width=$((30 + depth * 2))
	continuation=$(printf '%*s' "$prefix_width" '')
	ui_wrap_message '' "$prefix_width" "$continuation" "$UI_RESET" "$description"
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
	prefix="${UI_TASK_INDENT:-}[$marker] "
	prefix_width=${#prefix}
	continuation=$(printf '%*s' "$prefix_width" '')
	ui_wrap_message "$prefix" "$prefix_width" "$continuation" "$color" "$message"
)

ui_info() { ui_log i "$*"; }
ui_success() { ui_log s "$*"; }
ui_warning() { ui_log w "$*" >&2; }
ui_error() { ui_log e "$*" >&2; }

ui_task_start() {
	prefix="[$1/$2] [$4] "
	if [ "$UI_WIDTH" -lt 52 ]; then
		printf '%s%s%s\n' "$UI_BOLD$UI_CYAN" "${prefix% }" "$UI_RESET"
		prefix='  '
		prefix_width=2
	else
		prefix_width=${#prefix}
	fi
	UI_TASK_INDENT='  '
	export UI_TASK_INDENT
	continuation=$(printf '%*s' "$prefix_width" '')
	ui_wrap_message "$prefix" "$prefix_width" "$continuation" "$UI_BOLD$UI_CYAN" "$3"
}

ui_task_status() (
	status=$1
	task=$2
	case "$status" in
		complete) label=done; color=$UI_GREEN ;;
		failed) label=failed; color=$UI_RED ;;
		blocked) label=blocked; color=$UI_YELLOW ;;
	esac
	prefix="  [$label] "
	prefix_width=${#prefix}
	continuation=$(printf '%*s' "$prefix_width" '')
	ui_wrap_message "$prefix" "$prefix_width" "$continuation" "$color" "$task"
)

ui_task_complete() { ui_task_status complete "$1"; }
ui_task_failed() { ui_task_status failed "$1" >&2; }
ui_task_blocked() { ui_task_status blocked "$1"; }

ui_summary() {
	message="$1 completed, $2 failed, $3 blocked"
	ui_wrap_message 'Summary: ' 9 '         ' "$UI_RESET" "$message"
}
