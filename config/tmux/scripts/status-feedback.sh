#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"
action="${1:?Missing feedback action}"
client="${2:-}"
range="${3:-}"

if [ -z "$client" ]; then
    client="$("$tmux_bin" display-message -p '#{client_name}')"
fi

session_id="$("$tmux_bin" display-message -p -c "$client" '#{session_id}')"

case "$action" in
    press)
        case "$range" in
            ''|window)
                exit 0
                ;;
        esac
        "$tmux_bin" set-option -t "$session_id" @status-pressed "$range"
        ;;
    release)
        "$tmux_bin" set-option -u -q -t "$session_id" @status-pressed
        ;;
    *)
        printf 'Unknown status feedback action: %s\n' "$action" >&2
        exit 2
        ;;
esac

"$tmux_bin" refresh-client -S -t "$client"
