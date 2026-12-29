#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"
window_id="${1:?Missing window ID}"

context="$("$tmux_bin" display-message -p -t "$window_id" \
    '#{window_index}|#{window_name}|#{pane_current_command}')"
IFS='|' read -r index window_name pane_command <<EOF_CONTEXT
$context
EOF_CONTEXT

case "$index" in
    ''|*[!0-9]*) exit 0 ;;
esac

if [ "$window_name" = "$pane_command" ]; then
    "$tmux_bin" rename-window -t "$window_id" "Tab #$index"
fi
