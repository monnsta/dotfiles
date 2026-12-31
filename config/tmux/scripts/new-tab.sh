#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"
script_dir="$HOME/.config/tmux/scripts"
client="${1:-}"
return_table="${2:-root}"

if [ -z "$client" ]; then
    client="$("$tmux_bin" display-message -p '#{client_name}')"
fi

session_id="$("$tmux_bin" display-message -p -c "$client" '#{session_id}')"
count="$("$tmux_bin" display-message -p -c "$client" '#{session_windows}')"
pane_path="$("$tmux_bin" display-message -p -c "$client" '#{pane_current_path}')"

case "$count" in ''|*[!0-9]*|0) count=1 ;; esac
name="Tab #$((count + 1))"

new_window="$("$tmux_bin" new-window -d -a -P -F '#{window_id}' \
    -n "$name" -c "$pane_path" -t "$session_id:$count")"
[ -n "$new_window" ] || {
    printf 'tmux did not return the new window ID.\n' >&2
    exit 1
}

new_index="$("$tmux_bin" display-message -p -t "$new_window" '#{window_index}')"
"$script_dir/tab-page.sh" focus-index "$client" "$new_index"
"$tmux_bin" select-window -t "$new_window"
"$tmux_bin" switch-client -c "$client" -T "$return_table"
