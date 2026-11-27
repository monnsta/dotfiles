#!/bin/sh
set -eu
script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
install_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
runner=$install_root/install.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
COLUMNS=40 sh "$runner" --help > "$tmp/help"
COLUMNS=40 sh "$runner" --list > "$tmp/list"
COLUMNS=40 sh "$runner" --task config.tmux --dry-run > "$tmp/install"
for output in "$tmp/help" "$tmp/list" "$tmp/install"; do
	if ! awk 'length($0) > 40 { exit 1 }' "$output"; then
		printf 'Wrapped UI output exceeded 40 columns: %s\n' "$output" >&2
		cat "$output" >&2
		exit 1
	fi
done
grep -q '^    Show the recursive task list' "$tmp/help"
grep -q '^  environment.preflight$' "$tmp/list"
grep -q '^    Check prerequisites' "$tmp/list"
grep -q '^  \[i\] Platform:' "$tmp/install"
grep -q '^  \[done\] config.tmux' "$tmp/install"

sh -c '
	. "$1"
	UI_WIDTH=80
	UI_BOLD=BOLD
	UI_GREEN=GREEN
	UI_YELLOW=YELLOW
	UI_RED=RED
	UI_RESET=RESET
	ui_summary 3 0 0
' sh "$install_root/lib/ui.sh" > "$tmp/summary-success"
[ "$(sed -n '1p' "$tmp/summary-success")" = "" ]
grep -q '^BOLDGREENSummary: GREEN3 completed, 0 failed, 0 blockedRESETsh -n "$runner"

COLUMNS=40 sh -c '
	. "$1"
	ui_init
	UI_TASK_INDENT="  "
	ui_info "A long status message that needs to wrap and keep its alignment intact"
' sh "$install_root/lib/ui.sh" > "$tmp/status"
awk 'length($0) > 40 { exit 1 }' "$tmp/status"
grep -q '^      wrap' "$tmp/status"

COLUMNS=40 sh -c '
	. "$1"
	ui_init
	ui_task_start 1 2 "A deliberately long task description that must wrap and keep its continuation aligned" CONFIG
' sh "$install_root/lib/ui.sh" > "$tmp/task-heading"
awk 'length($0) > 40 { exit 1 }' "$tmp/task-heading"
grep -q '^  A deliberately long' "$tmp/task-heading"
grep -q '^  continuation' "$tmp/task-heading"
printf 'Installer UI tests passed.\n'
 "$tmp/summary-success"
sh -c '
	. "$1"
	UI_WIDTH=80
	UI_BOLD=BOLD
	UI_GREEN=GREEN
	UI_YELLOW=YELLOW
	UI_RED=RED
	UI_RESET=RESET
	ui_summary 2 0 1
' sh "$install_root/lib/ui.sh" > "$tmp/summary-blocked"
grep -q '^BOLDYELLOWSummary: YELLOW2 completed, 0 failed, 1 blockedRESETsh -n "$runner"

COLUMNS=40 sh -c '
	. "$1"
	ui_init
	UI_TASK_INDENT="  "
	ui_info "A long status message that needs to wrap and keep its alignment intact"
' sh "$install_root/lib/ui.sh" > "$tmp/status"
awk 'length($0) > 40 { exit 1 }' "$tmp/status"
grep -q '^      wrap' "$tmp/status"

COLUMNS=40 sh -c '
	. "$1"
	ui_init
	ui_task_start 1 2 "A deliberately long task description that must wrap and keep its continuation aligned" CONFIG
' sh "$install_root/lib/ui.sh" > "$tmp/task-heading"
awk 'length($0) > 40 { exit 1 }' "$tmp/task-heading"
grep -q '^  A deliberately long' "$tmp/task-heading"
grep -q '^  continuation' "$tmp/task-heading"
printf 'Installer UI tests passed.\n'
 "$tmp/summary-blocked"
sh -c '
	. "$1"
	UI_WIDTH=80
	UI_BOLD=BOLD
	UI_GREEN=GREEN
	UI_YELLOW=YELLOW
	UI_RED=RED
	UI_RESET=RESET
	ui_summary 1 1 1
' sh "$install_root/lib/ui.sh" > "$tmp/summary-failed"
grep -q '^BOLDREDSummary: RED1 completed, 1 failed, 1 blockedRESETsh -n "$runner"

COLUMNS=40 sh -c '
	. "$1"
	ui_init
	UI_TASK_INDENT="  "
	ui_info "A long status message that needs to wrap and keep its alignment intact"
' sh "$install_root/lib/ui.sh" > "$tmp/status"
awk 'length($0) > 40 { exit 1 }' "$tmp/status"
grep -q '^      wrap' "$tmp/status"

COLUMNS=40 sh -c '
	. "$1"
	ui_init
	ui_task_start 1 2 "A deliberately long task description that must wrap and keep its continuation aligned" CONFIG
' sh "$install_root/lib/ui.sh" > "$tmp/task-heading"
awk 'length($0) > 40 { exit 1 }' "$tmp/task-heading"
grep -q '^  A deliberately long' "$tmp/task-heading"
grep -q '^  continuation' "$tmp/task-heading"
printf 'Installer UI tests passed.\n'
 "$tmp/summary-failed"

sh -n "$install_root/lib/ui.sh"
sh -n "$runner"

COLUMNS=40 sh -c '
	. "$1"
	ui_init
	UI_TASK_INDENT="  "
	ui_info "A long status message that needs to wrap and keep its alignment intact"
' sh "$install_root/lib/ui.sh" > "$tmp/status"
awk 'length($0) > 40 { exit 1 }' "$tmp/status"
grep -q '^      wrap' "$tmp/status"

COLUMNS=40 sh -c '
	. "$1"
	ui_init
	ui_task_start 1 2 "A deliberately long task description that must wrap and keep its continuation aligned" CONFIG
' sh "$install_root/lib/ui.sh" > "$tmp/task-heading"
awk 'length($0) > 40 { exit 1 }' "$tmp/task-heading"
grep -q '^  A deliberately long' "$tmp/task-heading"
grep -q '^  continuation' "$tmp/task-heading"
printf 'Installer UI tests passed.\n'
