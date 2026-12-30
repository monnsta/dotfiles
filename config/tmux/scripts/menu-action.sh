#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"
action="${1:?Missing action}"
client="${2:-}"

if [ -z "$client" ]; then
    client="$("$tmux_bin" display-message -p '#{client_name}')"
fi

case "$action" in
    next) "$tmux_bin" next-window -t "$client" ;;
    previous) "$tmux_bin" previous-window -t "$client" ;;
    *) printf 'Unknown menu action: %s\n' "$action" >&2; exit 2 ;;
esac
"$tmux_bin" switch-client -c "$client" -T root
