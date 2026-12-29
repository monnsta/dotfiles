#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"
client="${1:-}"

if [ -z "$client" ]; then
    client="$($tmux_bin display-message -p '#{client_name}')"
fi

context="$($tmux_bin display-message -p -c "$client" \
    '#{session_name}|#{window_index}|#{pane_current_path}')"
IFS='|' read -r session index pane_path <<EOF_CONTEXT
$context
EOF_CONTEXT

case "$index" in ''|*[!0-9]*) index=0 ;; esac
name="Tab #$((index + 1))"

$tmux_bin new-window -a -n "$name" -c "$pane_path" -t "$session"
$tmux_bin switch-client -c "$client" -T root
