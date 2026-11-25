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
	fi
}

ui_banner() {
	printf '\n%s%s  DOTFILES SETUP%s\n' "$UI_BOLD" "$UI_CYAN" "$UI_RESET"
	printf '%s  ───────────────────────────────────────────────────────────────%s\n' "$UI_DIM" "$UI_RESET"
	[ -z "${1:-}" ] || printf '  %s%s%s\n' "$UI_DIM" "$1" "$UI_RESET"
	printf '\n'
}

ui_section() {
	printf '\n%s%s▸ %s%s\n' "$UI_BOLD" "$UI_BLUE" "$1" "$UI_RESET"
}

ui_info() {
	printf '  %s•%s %s\n' "$UI_CYAN" "$UI_RESET" "$*"
}

ui_detail() {
	printf '    %s%s%s\n' "$UI_DIM" "$*" "$UI_RESET"
}

ui_success() {
	printf '  %s✓%s %s\n' "$UI_GREEN" "$UI_RESET" "$*"
}

ui_warning() {
	printf '  %s!%s %s\n' "$UI_YELLOW" "$UI_RESET" "$*" >&2
}

ui_error() {
	printf '  %s✗%s %s\n' "$UI_RED" "$UI_RESET" "$*" >&2
}

ui_task_start() {
	printf '\n%s%s┌─ [%s/%s] %s%s\n' "$UI_BOLD" "$UI_MAGENTA" "$1" "$2" "$3" "$UI_RESET"
}

ui_task_success() {
	printf '%s%s└─ ✓ %s%s\n' "$UI_GREEN" "$UI_BOLD" "$1" "$UI_RESET"
}

ui_task_failure() {
	printf '%s%s└─ ✗ %s%s\n' "$UI_RED" "$UI_BOLD" "$1" "$UI_RESET" >&2
}

ui_task_blocked() {
	printf '%s%s└─ ↷ %s%s\n' "$UI_YELLOW" "$UI_BOLD" "$1" "$UI_RESET"
}

ui_summary() {
	printf '\n%s%s╭─ Setup summary%s\n' "$UI_BOLD" "$UI_CYAN" "$UI_RESET"
	printf '  %s✓%s %s completed   %s✗%s %s failed   %s↷%s %s blocked\n' \
		"$UI_GREEN" "$UI_RESET" "$1" "$UI_RED" "$UI_RESET" "$2" "$UI_YELLOW" "$UI_RESET" "$3"
	if [ "$2" -eq 0 ]; then
		printf '%s%s╰─ All selected tasks finished successfully%s\n\n' "$UI_GREEN" "$UI_BOLD" "$UI_RESET"
	else
		printf '%s%s╰─ Setup finished with errors%s\n\n' "$UI_RED" "$UI_BOLD" "$UI_RESET"
	fi
}
