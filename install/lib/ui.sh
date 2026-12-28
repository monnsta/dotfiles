#!/bin/sh

ui_init() {
	UI_RESET= UI_BOLD= UI_DIM= UI_CYAN= UI_BLUE= UI_GREEN= UI_YELLOW= UI_RED=
	if [ -z "${UI_WIDTH:-}" ]; then
		width=
		if [ -t 1 ] && [ "${TERM:-dumb}" != dumb ]; then
			if command -v stty >/dev/null 2>&1; then
				width=$(stty size <&2 2>/dev/null | awk 'NF >= 2 { print $2; exit }')
			fi
			case "$width" in
				''|*[!0-9]*)
					if command -v tput >/dev/null 2>&1; then
						width=$(tput cols 2>/dev/null || true)
					fi
					;;
			esac
		fi
		case "$width" in ''|*[!0-9]*) width=${COLUMNS:-80} ;; esac
		case "$width" in ''|*[!0-9]*) width=80 ;; esac
		UI_WIDTH=$width
	fi
	case "$UI_WIDTH" in ''|*[!0-9]*) UI_WIDTH=80 ;; esac
	[ "$UI_WIDTH" -ge 20 ] || UI_WIDTH=20
	export UI_WIDTH UI_TASK_INDENT
	if [ -t 1 ] && [ -z "${NO_COLOR:-}" ] && [ "${TERM:-dumb}" != dumb ]; then
		UI_COLOR_CODES=$(printf '\033[0m \033[1m \033[2m \033[36m \033[34m \033[32m \033[33m \033[31m')
		IFS=' ' read -r UI_RESET UI_BOLD UI_DIM UI_CYAN UI_BLUE UI_GREEN UI_YELLOW UI_RED <<EOF
$UI_COLOR_CODES
EOF
	fi
}

ui_indent() {
	depth=$1
	while [ "$depth" -gt 0 ]; do
		printf '  '
		depth=$((depth - 1))
	done
}

ui_make_spaces() {
	UI_SPACES=
	UI_SPACE_COUNT=$1
	while [ "$UI_SPACE_COUNT" -gt 0 ]; do
		UI_SPACES="$UI_SPACES "
		UI_SPACE_COUNT=$((UI_SPACE_COUNT - 1))
	done
}

ui_wrap_message() (
	UI_WRAP_PREFIX=$1
	UI_WRAP_WIDTH=$2
	UI_WRAP_CONTINUATION=$3
	UI_WRAP_COLOR=$4
	UI_WRAP_MESSAGE=$5
	UI_WRAP_AVAILABLE=$((UI_WIDTH - UI_WRAP_WIDTH))
	[ "$UI_WRAP_AVAILABLE" -ge 1 ] || UI_WRAP_AVAILABLE=1
	case "$-" in
		*f*) UI_WRAP_RESTORE_GLOB=0 ;;
		*) UI_WRAP_RESTORE_GLOB=1; set -f ;;
	esac
	set -- $UI_WRAP_MESSAGE
	UI_WRAP_LINE=
	UI_WRAP_FIRST=1
	while [ "$#" -gt 0 ]; do
		UI_WRAP_WORD=$1
		shift
		if [ -n "$UI_WRAP_LINE" ] && [ $((${#UI_WRAP_LINE} + 1 + ${#UI_WRAP_WORD})) -gt "$UI_WRAP_AVAILABLE" ]; then
			if [ "$UI_WRAP_FIRST" -eq 1 ]; then
				printf '%s%s%s%s\n' "$UI_WRAP_PREFIX" "$UI_WRAP_COLOR" "$UI_WRAP_LINE" "$UI_RESET"
				UI_WRAP_FIRST=0
			else
				printf '%s%s%s%s\n' "$UI_WRAP_CONTINUATION" "$UI_WRAP_COLOR" "$UI_WRAP_LINE" "$UI_RESET"
			fi
			UI_WRAP_LINE=
		fi
		while [ "${#UI_WRAP_WORD}" -gt "$UI_WRAP_AVAILABLE" ]; do
			UI_WRAP_CHUNK=
			while [ "${#UI_WRAP_CHUNK}" -lt "$UI_WRAP_AVAILABLE" ]; do
				UI_WRAP_REMAINDER=${UI_WRAP_WORD#?}
				UI_WRAP_CHUNK=$UI_WRAP_CHUNK${UI_WRAP_WORD%"$UI_WRAP_REMAINDER"}
				UI_WRAP_WORD=$UI_WRAP_REMAINDER
			done
			if [ "$UI_WRAP_FIRST" -eq 1 ]; then
				printf '%s%s%s%s\n' "$UI_WRAP_PREFIX" "$UI_WRAP_COLOR" "$UI_WRAP_CHUNK" "$UI_RESET"
				UI_WRAP_FIRST=0
			else
				printf '%s%s%s%s\n' "$UI_WRAP_CONTINUATION" "$UI_WRAP_COLOR" "$UI_WRAP_CHUNK" "$UI_RESET"
			fi
		done
		if [ -n "$UI_WRAP_LINE" ]; then
			UI_WRAP_LINE="$UI_WRAP_LINE $UI_WRAP_WORD"
		else
			UI_WRAP_LINE=$UI_WRAP_WORD
		fi
	done
	if [ "$UI_WRAP_FIRST" -eq 1 ]; then
		printf '%s%s%s%s\n' "$UI_WRAP_PREFIX" "$UI_WRAP_COLOR" "$UI_WRAP_LINE" "$UI_RESET"
	else
		printf '%s%s%s%s\n' "$UI_WRAP_CONTINUATION" "$UI_WRAP_COLOR" "$UI_WRAP_LINE" "$UI_RESET"
	fi
	[ "$UI_WRAP_RESTORE_GLOB" -eq 0 ] || set +f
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
	ui_make_spaces 26
	printf '  %s%-22s%s  ' "$UI_CYAN" "$option" "$UI_RESET"
	ui_wrap_message '' 26 "$UI_SPACES" "$UI_RESET" "$description"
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
	prefix_width=$((28 + depth * 2))
	continuation=$(printf '%*s' "$prefix_width" '')
	ui_wrap_message '' "$prefix_width" "$continuation" "$UI_RESET" "$description"
}

ui_log() {
	UI_LOG_LEVEL=$1
	UI_LOG_MESSAGE=$2
	case "$UI_LOG_LEVEL" in
		i) UI_LOG_MARKER=i; UI_LOG_COLOR=$UI_CYAN ;;
		s) UI_LOG_MARKER=ok; UI_LOG_COLOR=$UI_GREEN ;;
		w) UI_LOG_MARKER='!'; UI_LOG_COLOR=$UI_YELLOW ;;
		e) UI_LOG_MARKER=x; UI_LOG_COLOR=$UI_RED ;;
		*) UI_LOG_MARKER=i; UI_LOG_COLOR=$UI_RESET ;;
	esac
	UI_LOG_PREFIX="${UI_TASK_INDENT:-}[$UI_LOG_MARKER] "
	UI_LOG_PREFIX_WIDTH=${#UI_LOG_PREFIX}
	ui_make_spaces "$UI_LOG_PREFIX_WIDTH"
	UI_LOG_CONTINUATION=$UI_SPACES
	ui_wrap_message "$UI_LOG_PREFIX" "$UI_LOG_PREFIX_WIDTH" "$UI_LOG_CONTINUATION" "$UI_LOG_COLOR" "$UI_LOG_MESSAGE"
}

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
	ui_make_spaces "$prefix_width"
	continuation=$UI_SPACES
	ui_wrap_message "$prefix" "$prefix_width" "$continuation" "$UI_BOLD$UI_CYAN" "$3"
}

ui_task_status() {
	UI_STATUS=$1
	UI_STATUS_TASK=$2
	case "$UI_STATUS" in
		complete) UI_STATUS_LABEL='done'; UI_STATUS_COLOR=$UI_GREEN ;;
		failed) UI_STATUS_LABEL=failed; UI_STATUS_COLOR=$UI_RED ;;
		blocked) UI_STATUS_LABEL=blocked; UI_STATUS_COLOR=$UI_YELLOW ;;
	esac
	UI_STATUS_PREFIX="  [$UI_STATUS_LABEL] "
	UI_STATUS_PREFIX_WIDTH=${#UI_STATUS_PREFIX}
	ui_make_spaces "$UI_STATUS_PREFIX_WIDTH"
	UI_STATUS_CONTINUATION=$UI_SPACES
	ui_wrap_message "$UI_STATUS_PREFIX" "$UI_STATUS_PREFIX_WIDTH" "$UI_STATUS_CONTINUATION" "$UI_STATUS_COLOR" "$UI_STATUS_TASK"
}

ui_task_complete() { ui_task_status complete "$1"; }
ui_task_failed() { ui_task_status failed "$1" >&2; }
ui_task_blocked() { ui_task_status blocked "$1"; }

ui_summary() {
	message="$1 completed, $2 failed, $3 blocked"
	if [ "$2" -gt 0 ]; then
		summary_color=$UI_RED
	elif [ "$3" -gt 0 ]; then
		summary_color=$UI_YELLOW
	else
		summary_color=$UI_GREEN
	fi
	printf '\n'
	ui_wrap_message "$UI_BOLD$summary_color"'Summary: ' 9 '         ' "$summary_color" "$message"
}

ui_input() {
	UI_INPUT_PROMPT=$1
	UI_INPUT_DEFAULT=${2:-}
	UI_INPUT_COMPLETION=${3:-none}

	if [ -t 0 ] && command -v bash >/dev/null 2>&1; then
		UI_INPUT_VALUE=$(bash -c '
			prompt=$1
			default=$2
			completion=$3
			bold=$4
			cyan=$5
			reset=$6
			printf -v prompt "\\001%s%s\\002? %s\\001%s\\002" "$bold" "$cyan" "$prompt" "$reset"
			if help read 2>/dev/null | grep -q -- '-i'; then
				IFS= read -e -r -p "$prompt" -i "$default" value || exit $?
			else
				IFS= read -e -r -p "$prompt" value || exit $?
			fi
			printf "%s" "${value:-$default}"
		' dotfiles-input "$UI_INPUT_PROMPT" "$UI_INPUT_DEFAULT" "$UI_INPUT_COMPLETION" "$UI_BOLD" "$UI_CYAN" "$UI_RESET") || return 1
	else
		printf '%s? %s%s' "$UI_BOLD$UI_CYAN" "$UI_INPUT_PROMPT" "$UI_RESET" >&2
		IFS= read -r UI_INPUT_VALUE || return 1
		[ -n "$UI_INPUT_VALUE" ] || UI_INPUT_VALUE=$UI_INPUT_DEFAULT
	fi
}
