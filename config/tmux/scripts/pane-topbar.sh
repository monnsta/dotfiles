#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"
window="${1:-}"

if [ -z "$window" ]; then
    window="$("$tmux_bin" display-message -p '#{window_id}' 2>/dev/null || true)"
fi
[ -n "$window" ] || exit 0

windows="$("$tmux_bin" list-windows -a -F '#{window_id}' 2>/dev/null || true)"
printf '%s\n' "$windows" | grep -Fxq "$window" || exit 0

panes="$("$tmux_bin" list-panes -t "$window" \
    -F '#{pane_id}|#{pane_floating_flag}' 2>/dev/null || true)"
[ -n "$panes" ] || exit 0

topbar_assigned=0
while IFS='|' read -r pane_id floating; do
    [ -n "$pane_id" ] || continue

    pane_status=off
    if [ "$floating" = 0 ] && [ "$topbar_assigned" -eq 0 ]; then
        pane_status=top
        topbar_assigned=1
    fi

    "$tmux_bin" set-option -p -t "$pane_id" pane-border-status "$pane_status"
done <<EOF_PANES
$panes
EOF_PANES
