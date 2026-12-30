#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"
window="${1:-}"

if [ -z "$window" ]; then
    window="$("$tmux_bin" display-message -p '#{window_id}' 2>/dev/null || true)"
fi
[ -n "$window" ] || exit 0

panes="$("$tmux_bin" list-panes -t "$window" \
    -F '#{pane_id}|#{pane_index}|#{pane_floating_flag}' 2>/dev/null || true)"
[ -n "$panes" ] || exit 0

while IFS='|' read -r pane_id pane_index floating; do
    [ -n "$pane_id" ] || continue

    pane_status=off
    if [ "$pane_index" = 1 ] && [ "$floating" = 0 ]; then
        pane_status=top
    fi

    "$tmux_bin" set-option -p -t "$pane_id" pane-border-status "$pane_status"
done <<EOF_PANES
$panes
EOF_PANES
