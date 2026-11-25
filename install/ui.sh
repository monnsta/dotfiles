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
	UI_MAGENTA=
	UI_WHITE=
	if [ -t 1 ] && [ -z "${NO_COLOR:-}" ] && [ "${TERM:-dumb}" != dumb ]; then
		UI_RESET=$(printf '\033[0m')
		UI_BOLD=$(printf '\033[1m')
		UI_DIM=$(printf '\033[2m')
		UI_CYAN=$(printf '\033[36m')
		UI_BLUE=$(printf '\033[34m')
		UI_GREEN=$(printf '\033[32m')
		UI_YELLOW=$(printf '\033[33m')
		UI_RED=$(printf '\033[31m')
		UI_MAGENTA=$(printf '\033[35m')
		UI_WHITE=$(printf '\033[97m')
	fi
}

ui_width() {
	width=$(stty size 2>/dev/null < /dev/tty | awk '{print $2}')
	case "$width" in
		''|*[!0-9]*) width=$(tput cols 2>/dev/null || true) ;;
	esac
	case "$width" in
		''|*[!0-9]*) width=${COLUMNS:-} ;;
	esac
	case "$width" in
		''|*[!0-9]*) width=80 ;;
	esac
	[ "$width" -ge 20 ] || width=20
	printf '%s\n' "$width"
}

ui_wrapped() (
	first_prefix=$1
	next_prefix=$2
	color=$3
	message=$4
	width=$(ui_width)
	first_width=${#first_prefix}
	next_width=${#next_prefix}
	[ "$next_width" -le "$first_width" ] || first_width=$next_width
	available=$((width - first_width))
	[ "$available" -ge 1 ] || available=1
	printf '%s\n' "$message" | fold -s -w "$available" | {
		first_line=1
		while IFS= read -r line || [ -n "$line" ]; do
			if [ "$first_line" -eq 1 ]; then
				prefix=$first_prefix
				first_line=0
			else
				prefix=$next_prefix
			fi
			printf '%s%s%s%s\n' "$color" "$prefix" "$line" "$UI_RESET"
		done
	}
)

ui_banner() {
	printf '\n%s%s  DOTFILES SETUP%s\n' "$UI_BOLD" "$UI_CYAN" "$UI_RESET"
	width=$(ui_width)
	rule_width=$((width - 2))
	[ "$rule_width" -ge 1 ] || rule_width=1
	printf '  '
	printf '%*s\n' "$rule_width" '' | tr ' ' '-'
	if [ -n "${1:-}" ]; then
		ui_wrapped '  ' '  ' "$UI_DIM" "$1"
	fi
	printf '\n'
}

ui_section() {
	printf '\n'
	ui_wrapped '' '' "$UI_BOLD$UI_BLUE" "▸ $1"
}

ui_help_option() (
	option=$1
	description=$2
	kind=$3
	flag=$option
	placeholder=
	case "$option" in
		*' ['*']')
			flag=${option%% \[*}
			placeholder=${option#"$flag "}
			;;
	esac
	width=$(ui_width)
	case "$kind" in
		alias) flag_color=$UI_MAGENTA ;;
		*) flag_color=$UI_CYAN ;;
	esac
	if [ "$width" -lt 52 ]; then
		printf '    %s%s%s' "$flag_color" "$flag" "$UI_RESET"
		if [ -n "$placeholder" ]; then
			printf ' %s%s%s' "$UI_YELLOW" "$placeholder" "$UI_RESET"
		fi
		printf '\n'
		ui_wrapped '      ' '      ' "$UI_RESET" "$description"
		printf '\n'
		exit 0
	fi
	option_width=26
	padding=$((option_width - ${#option}))
	[ "$padding" -ge 1 ] || padding=1
	prefix_width=$((4 + option_width))
	available=$((width - prefix_width))
	[ "$available" -ge 1 ] || available=1
	printf '    %s%s%s' "$flag_color" "$flag" "$UI_RESET"
	if [ -n "$placeholder" ]; then
		printf ' %s%s%s' "$UI_YELLOW" "$placeholder" "$UI_RESET"
	fi
	printf '%*s' "$padding" ''
	lines=$(printf '%s\n' "$description" | fold -s -w "$available")
	first_line=$(printf '%s\n' "$lines" | sed -n '1p')
	printf '%s\n' "$first_line"
	printf '%s\n' "$lines" | sed -n '2,$p' | while IFS= read -r line; do
		printf '%*s%s\n' "$prefix_width" '' "$line"
	done
	printf '\n'
)


ui_task_tree_line() (
	tree_prefix=$1
	branch=$2
	task=$3
	continuation_prefix=$4
	description=$(task_description "$task")
	width=$(ui_width)
	connector_width=${#branch}
	id_width=26
	column=$((${#tree_prefix} + connector_width + id_width + 2))
	if [ "$width" -lt 52 ]; then
		printf '%s%s%s%s%s%s\n' "$UI_DIM$UI_CYAN" "$tree_prefix" "$branch" "$UI_RESET" "$UI_BOLD$UI_CYAN" "$task$UI_RESET"
		description_column=$((${#tree_prefix} + connector_width + 2))
		available=$((width - description_column))
		[ "$available" -ge 1 ] || available=1
		printf '%s\n' "$description" | fold -s -w "$available" | while IFS= read -r line; do
			continuation_padding=$((description_column - ${#continuation_prefix}))
			[ "$continuation_padding" -ge 0 ] || continuation_padding=0
			if [ -n "$continuation_prefix" ]; then
				printf '%s%s%s' "$UI_DIM$UI_CYAN" "$continuation_prefix" "$UI_RESET"
			fi
			printf '%*s%s%s%s\n' "$continuation_padding" '' "$UI_DIM" "$line" "$UI_RESET"
		done
		exit 0
	fi
	padding=$((id_width - ${#task}))
	[ "$padding" -ge 1 ] || padding=1
	available=$((width - column))
	[ "$available" -ge 1 ] || available=1
	printf '%s%s%s%s%s%s%*s' "$UI_DIM$UI_CYAN" "$tree_prefix" "$branch" "$UI_RESET" "$UI_BOLD$UI_CYAN" "$task$UI_RESET" "$padding" ''
	lines=$(printf '%s\n' "$description" | fold -s -w "$available")
	first_line=$(printf '%s\n' "$lines" | sed -n '1p')
	printf '  %s%s%s\n' "$UI_DIM" "$first_line" "$UI_RESET"
	printf '%s\n' "$lines" | sed -n '2,$p' | while IFS= read -r line; do
		continuation_padding=$((column - ${#continuation_prefix}))
		[ "$continuation_padding" -ge 0 ] || continuation_padding=0
		if [ -n "$continuation_prefix" ]; then
			printf '%s%s%s' "$UI_DIM$UI_CYAN" "$continuation_prefix" "$UI_RESET"
		fi
		printf '%*s%s%s%s\n' "$continuation_padding" '' "$UI_DIM" "$line" "$UI_RESET"
	done
)

ui_task_guide() {
	depth=$1
	guide=
	while [ "$depth" -gt 0 ]; do
		guide="${guide}│  "
		depth=$((depth - 1))
	done
	printf '%s' "$guide"
}

ui_task_separator() {
	depth=$1
	guide=$(ui_task_guide "$depth")
	printf '%s%s%s\n' "$UI_CYAN" "$guide" "$UI_RESET"
}

ui_log() (
	level=$1
	message=$2
	case "$level" in
		i) level_color=$UI_CYAN ;;
		e) level_color=$UI_RED ;;
		s) level_color=$UI_GREEN ;;
		*) level_color=$UI_RESET ;;
	esac
	guide=${UI_TASK_GUIDE:-}
	if [ "${UI_TASK_GUIDE+x}" = x ]; then
		guide="${guide}│  "
	fi
	width=$(ui_width)
	visible_prefix=$((${#guide} + 4))
	available=$((width - visible_prefix))
	[ "$available" -ge 1 ] || available=1
	printf '%s\n' "$message" | fold -s -w "$available" | {
		first_line=1
		while IFS= read -r line || [ -n "$line" ]; do
			if [ "$first_line" -eq 1 ]; then
				printf '%s%s%s%s[%s%s%s]%s %s\n' "$UI_CYAN" "$guide" "$UI_RESET" "$UI_WHITE$UI_BOLD" "$level_color" "$level" "$UI_WHITE$UI_BOLD" "$UI_RESET" "$line"
				first_line=0
			else
				printf '%s%s%s    %s\n' "$UI_CYAN" "$guide" "$UI_RESET" "$line"
			fi
		done
	}
)

ui_info() {
	ui_log i "$*"
}

ui_detail() {
	guide=${UI_TASK_GUIDE:-}
	if [ -n "$guide" ]; then
		guide="${guide}│  "
	fi
	ui_wrapped "$guide    " "$guide    " "$UI_CYAN" "$*"
}

ui_success() {
	ui_log s "$*"
}

ui_warning() {
	ui_log e "$*" >&2
}

ui_error() {
	ui_log e "$*" >&2
}

ui_task_start() {
	UI_TASK_GUIDE=$(ui_task_guide "$4")
	export UI_TASK_GUIDE
	ui_wrapped "$UI_TASK_GUIDE[$1/$2] " "$UI_TASK_GUIDE    " "$UI_BOLD$UI_CYAN" "$3"
}

ui_task_status() (
	status=$1
	task=$2
	case "$status" in
		complete) label=complete; status_color=$UI_GREEN ;;
		failed) label=failed; status_color=$UI_RED ;;
		blocked) label=blocked; status_color=$UI_YELLOW ;;
	esac
	guide=${UI_TASK_GUIDE:-}
	visible_prefix=$((${#guide} + ${#label} + 4))
	width=$(ui_width)
	available=$((width - visible_prefix))
	[ "$available" -ge 1 ] || available=1
	printf '%s\n' "$task" | fold -s -w "$available" | {
		first_line=1
		while IFS= read -r line || [ -n "$line" ]; do
			if [ "$first_line" -eq 1 ]; then
				printf '%s%s%s%s[%s%s%s]%s %s\n' "$UI_CYAN" "$guide" "$UI_RESET" "$UI_WHITE$UI_BOLD" "$status_color" "$label" "$UI_WHITE$UI_BOLD" "$UI_RESET" "$line"
				first_line=0
			else
				printf '%s%s%s%*s%s\n' "$UI_CYAN" "$guide" "$UI_RESET" "$((${#label} + 4))" '' "$line"
			fi
		done
	}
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
	printf '\n'
	printf '%s[%scompleted %s%s]%s  ' "$UI_WHITE$UI_BOLD" "$UI_GREEN" "$1" "$UI_WHITE$UI_BOLD" "$UI_RESET"
	printf '%s[%sfailed %s%s]%s  ' "$UI_WHITE$UI_BOLD" "$UI_RED" "$2" "$UI_WHITE$UI_BOLD" "$UI_RESET"
	printf '%s[%sblocked %s%s]%s\n' "$UI_WHITE$UI_BOLD" "$UI_YELLOW" "$3" "$UI_WHITE$UI_BOLD" "$UI_RESET"
}
