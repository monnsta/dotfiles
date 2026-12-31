#!/bin/sh
set -eu

script_dir="$HOME/.config/tmux/scripts"
tmux_bin="\${TMUX_BIN:-tmux}"
action="$1"
client="\${2:-}"
range="\${3:-}"
target_window="\${4:-}"

resolve_session() {
    if [ -z "$client" ]; then
        client="$("$tmux_bin" display-message -p '#{client_name}')"
    fi
    [ -n "$client" ] || return 1
    session_id="$("$tmux_bin" display-message -p -c "$client" '#{session_id}')"
    [ -n "$session_id" ]
}

clear_pressed() {
    "$tmux_bin" set-option -u -q -t "$session_id" @status-pressed 2>/dev/null || true
    "$tmux_bin" set-option -u -q -t "$session_id" @status-press-id 2>/dev/null || true
    "$tmux_bin" set-option -u -q -t "$session_id" @status-press-client 2>/dev/null || true
    "$tmux_bin" set-option -u -q -t "$session_id" @status-press-action 2>/dev/null || true
}

refresh_status() {
    "$tmux_bin" refresh-client -S -t "$client"
}

run_action() {
    error_file=$(mktemp "\${TMPDIR:-/tmp}/tmux-status-action.XXXXXX")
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
    press)
        resolve_session || exit 0
        case "$range" in
            window)
                [ -n "$target_window" ] || exit 0
                pressed="window:$target_window"
                ;;
            mode|menu|tab-prev|tab-next|tab-new)
                pressed="$range"
                ;;
            *)
                exit 0
                ;;
        esac

        # Keep mouse-down/up ordering deterministic and recover from a missed release.
        press_id="$client:$$:$(date +%s)"
        "$tmux_bin" set-option -t "$session_id" @status-pressed "$pressed"
        "$tmux_bin" set-option -t "$session_id" @status-press-id "$press_id"
        "$tmux_bin" set-option -t "$session_id" @status-press-client "$client"
        "$tmux_bin" set-option -t "$session_id" @status-press-action "$pressed"
        refresh_status

        timeout="\${TMUX_STATUS_FEEDBACK_TIMEOUT:-2}"
        case "$timeout" in
            ''|0) ;;
            *[!0-9]*) ;;
            *)
                (
                    sleep "$timeout"
                    current_id=$("$tmux_bin" show-options -qv -t "$session_id" @status-press-id 2>/dev/null || true)
                    if [ "$current_id" = "$press_id" ]; then
                        "$tmux_bin" set-option -u -q -t "$session_id" @status-pressed 2>/dev/null || true
                        "$tmux_bin" set-option -u -q -t "$session_id" @status-press-id 2>/dev/null || true
                        "$tmux_bin" set-option -u -q -t "$session_id" @status-press-client 2>/dev/null || true
                        "$tmux_bin" refresh-client -S -t "$client" 2>/dev/null || true
                    fi
                ) >/dev/null 2>&1 </dev/null &
                ;;
        esac
        exit 0
        ;;
    release)
        resolve_session || exit 0
        press_client=$("$tmux_bin" show-options -qv -t "$session_id" @status-press-client 2>/dev/null || true)
        [ "$press_client" = "$client" ] || exit 0

        pressed=$("$tmux_bin" show-options -qv -t "$session_id" @status-press-action 2>/dev/null || true)
        clear_pressed
        refresh_status

        case "$pressed" in
            window:*)
                [ "$range" = window ] || exit 0
                pressed_window="\${pressed#window:}"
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
esac

# Keep the legacy range-only entry point for helpers that invoke actions directly.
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
