#!/bin/sh
set -eu

script_dir="$HOME/.config/tmux/scripts"
tmux_bin="${TMUX_BIN:-tmux}"
action="${1:-}"
client="${2:-}"
range="${3:-}"
target_window="${4:-}"
key_table="${5:-}"

resolve_client() {
    if [ -z "$client" ]; then
        client="$("$tmux_bin" display-message -p '#{client_name}')"
    fi
    [ -n "$client" ]
}

run_action() {
    error_file=$(mktemp "${TMPDIR:-/tmp}/tmux-status-action.XXXXXX")
    trap 'rm -f "$error_file"' EXIT HUP INT TERM
    if "$@" 2>"$error_file"; then
        return 0
    fi

    error=$(cat "$error_file")
    [ -n "$error" ] || error="Command failed: $*"
    "$script_dir/notify.sh" show "$client" "$error" || {
        printf '%s\n' "$error" >&2
    }
}

dispatch() {
    case "$range" in
        window)
            if [ -n "$target_window" ]; then
                run_action "$tmux_bin" select-window -t "$target_window"
            fi
            ;;
        mode)
            case "$key_table" in
                mode-locked) mode_action=normal ;;
                "") mode_action=toggle ;;
                *) mode_action=locked ;;
            esac
            run_action "$script_dir/mode-action.sh" "$mode_action" "$client"
            ;;
        menu)
            run_action "$script_dir/mode-menu.sh" modes "$client"
            ;;
        tab-new)
            if [ "$key_table" = mode-locked ]; then
                run_action "$script_dir/new-tab.sh" "$client" mode-locked
            else
                run_action "$script_dir/new-tab.sh" "$client"
            fi
            ;;
        tab-prev)
            run_action "$script_dir/tab-page.sh" prev "$client"
            ;;
        tab-next)
            run_action "$script_dir/tab-page.sh" next "$client"
            ;;
    esac
}

if [ "$action" = click ]; then
    resolve_client || exit 0
    dispatch
    exit 0
fi

# Preserve the direct range-based entry point for internal callers.
range="$action"
resolve_client || exit 0
dispatch
