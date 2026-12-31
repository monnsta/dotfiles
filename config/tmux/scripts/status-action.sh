#!/bin/sh
set -eu

script_dir="$HOME/.config/tmux/scripts"
tmux_bin="${TMUX_BIN:-tmux}"
action="${1:-}"
client="${2:-}"
range="${3:-}"
target_window="${4:-}"

set_feedback() {
    feedback_action=$1
    feedback_client=$2
    feedback_range=$3
    feedback_window=$4

    [ -n "$feedback_client" ] || feedback_client="$("$tmux_bin" display-message -p '#{client_name}')"
    feedback_session="$("$tmux_bin" display-message -p -c "$feedback_client" '#{session_id}')"

    if [ "$feedback_range" = window ]; then
        [ -n "$feedback_window" ] || feedback_window="$("$tmux_bin" display-message -p -c "$feedback_client" '#{window_id}')"
        if [ "$feedback_action" = press ]; then
            "$tmux_bin" set-window-option -t "$feedback_window" @status-pressed 1
        else
            "$tmux_bin" set-window-option -u -q -t "$feedback_window" @status-pressed
        fi
    elif [ "$feedback_action" = press ]; then
        "$tmux_bin" set-option -t "$feedback_session" @status-pressed "$feedback_range"
    else
        "$tmux_bin" set-option -u -q -t "$feedback_session" @status-pressed
    fi

    "$tmux_bin" refresh-client -S -t "$feedback_client"
}

case "$action" in
    press)
        set_feedback press "$client" "$range" "$target_window"
        exit 0
        ;;
    release)
        set_feedback release "$client" "$range" "$target_window"
        case "$range" in
            window)
                "$tmux_bin" select-window -t "$target_window"
                ;;
            tab-new)
                "$script_dir/new-tab.sh" "$client"
                ;;
            menu)
                "$script_dir/mode-menu.sh" modes "$client"
                ;;
            tab-prev)
                "$script_dir/tab-page.sh" prev "$client"
                ;;
            tab-next)
                "$script_dir/tab-page.sh" next "$client"
                ;;
        esac
        exit 0
        ;;
esac

range="$action"
set_feedback release "$client" "$range" "$target_window"
error_file=$(mktemp "${TMPDIR:-/tmp}/tmux-status-action.XXXXXX")
trap 'rm -f "$error_file"' EXIT HUP INT TERM

run_action() {
    if "$@" 2>"$error_file"; then
        return 0
    fi

    error=$(cat "$error_file")
    [ -n "$error" ] || error="Command failed: $*"
    "$script_dir/notify.sh" show "$client" "$error" || {
        printf '%s\n' "$error" >&2
    }
}

case "$range" in
    mode)
        run_action "$script_dir/mode-action.sh" normal "$client"
        ;;
    tab-prev)
        run_action "$script_dir/tab-page.sh" prev "$client"
        ;;
    tab-next)
        run_action "$script_dir/tab-page.sh" next "$client"
        ;;
    tab-new)
        run_action "$script_dir/new-tab.sh" "$client"
        ;;
    menu)
        run_action "$script_dir/mode-menu.sh" modes "$client"
        ;;
esac
