#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"
script_dir="$HOME/.config/tmux/scripts"
client="${1:-}"
return_table="${2:-root}"

if [ -z "$client" ]; then
    client="$("$tmux_bin" display-message -p '#{client_name}')"
fi

context="$("$tmux_bin" display-message -p -c "$client" \
    '#{session_name}|#{session_windows}|#{pane_current_path}')"
IFS='|' read -r session count pane_path <<EOF_CONTEXT
$context
EOF_CONTEXT

case "$count" in ''|*[!0-9]*|0) count=1 ;; esac
name="Tab #$((count + 1))"

new_window="$("$tmux_bin" new-window -a -P -F '#{window_id}' \
    -n "$name" -c "$pane_path" -t "$session:$count")"
[ -n "$new_window" ] || {
    printf 'tmux did not return the new window ID.\n' >&2
    exit 1
}

"$tmux_bin" select-window -t "$new_window"
"$tmux_bin" switch-client -c "$client" -T "$return_table"
"$script_dir/tab-page.sh" focus "$client"
