#!/bin/sh
set -eu

script_dir="$HOME/.config/tmux/scripts"
tmux_bin="${TMUX_BIN:-tmux}"
action="${1:-}"
client="${2:-}"
range="${3:-}"

set_feedback() {
    feedback_action=$1
    feedback_client=$2
    feedback_range="${3:-}"

    if [ -z "$feedback_client" ]; then
        feedback_client="$("$tmux_bin" display-message -p '#{client_name}')"
    fi

    feedback_session="$("$tmux_bin" display-message -p -c "$feedback_client" '#{session_id}')"
    case "$feedback_action" in
        press)
            case "$feedback_range" in
                ''|window)
                    return 0
                    ;;
            esac
            "$tmux_bin" set-option -t "$feedback_session" @status-pressed "$feedback_range"
            ;;
        release)
            "$tmux_bin" set-option -u -q -t "$feedback_session" @status-pressed
            ;;
    esac

    "$tmux_bin" refresh-client -S -t "$feedback_client"
}

case "$action" in
    press|release)
        set_feedback "$action" "$client" "$range"
        exit 0
        ;;
esac

range="$action"
set_feedback release "$client"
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
