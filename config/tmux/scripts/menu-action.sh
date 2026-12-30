#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"
action="${1:?Missing action}"
client="${2:-}"

if [ -z "$client" ]; then
    client="$("$tmux_bin" display-message -p '#{client_name}')"
fi
session="$("$tmux_bin" display-message -p -c "$client" '#{session_name}')"

case "$action" in
    next) "$tmux_bin" next-window -t "$session" ;;
    previous) "$tmux_bin" previous-window -t "$session" ;;
    *) printf 'Unknown menu action: %s\n' "$action" >&2; exit 2 ;;
esac
"$tmux_bin" switch-client -c "$client" -T root
