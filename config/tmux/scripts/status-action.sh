#!/bin/sh
set -eu

script_dir="$HOME/.config/tmux/scripts"
tmux_bin="${TMUX_BIN:-tmux}"
action="${1:-}"
client="${2:-}"
range="${3:-}"
target_window="${4:-}"
pressed="${5:-}"

resolve_session() {
    if [ -z "$client" ]; then
        client="$("$tmux_bin" display-message -p '#{client_name}')"
    fi
    [ -n "$client" ] || return 1
    session_id="$("$tmux_bin" display-message -p -c "$client" '#{session_id}')"
    [ -n "$session_id" ]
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

case "$action" in
    expire)
        session_id="$client"
        target_client="$range"
        press_token="$target_window"
        [ -n "$session_id" ] && [ -n "$press_token" ] || exit 0

        sleep "${TMUX_STATUS_PRESS_TIMEOUT:-1}"
        current_token="$("$tmux_bin" show-options -qv -t "$session_id" @status-press-token 2>/dev/null || true)"
        [ "$current_token" = "$press_token" ] || exit 0

        "$tmux_bin" set-option -u -q -t "$session_id" @status-pressed 2>/dev/null || exit 0
        if [ -n "$target_client" ]; then
            "$tmux_bin" refresh-client -S -t "$target_client" 2>/dev/null || true
        fi
        exit 0
        ;;
    click)
        case "$pressed" in
            window:*)
                [ "$range" = window ] || exit 0
                pressed_window="${pressed#window:}"
                [ -n "$target_window" ] && [ "$target_window" = "$pressed_window" ] || exit 0
                run_action "$tmux_bin" select-window -t "$pressed_window"
                ;;
            mode)
                [ "$range" = mode ] || exit 0
                run_action "$script_dir/mode-action.sh" normal "$client"
                ;;
            menu)
                [ "$range" = menu ] || exit 0
                run_action "$script_dir/mode-menu.sh" modes "$client"
                ;;
            tab-new)
                [ "$range" = tab-new ] || exit 0
                run_action "$script_dir/new-tab.sh" "$client"
                ;;
            tab-prev)
                [ "$range" = tab-prev ] || exit 0
                run_action "$script_dir/tab-page.sh" prev "$client"
                ;;
            tab-next)
                [ "$range" = tab-next ] || exit 0
                run_action "$script_dir/tab-page.sh" next "$client"
                ;;
        esac
        exit 0
        ;;
    clear)
        resolve_session || exit 0
        "$tmux_bin" set-option -u -q -t "$session_id" @status-pressed \; \
            set-option -u -q -t "$session_id" @status-pressed-action \; \
            refresh-client -S -t "$client"
        exit 0
        ;;
esac

# Preserve the direct range-based entry point for internal callers.
range="$action"
resolve_session || exit 0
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
