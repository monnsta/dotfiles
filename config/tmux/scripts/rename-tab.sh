#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"
client="${1:-}"
return_table="${2:-root}"

if [ -z "$client" ]; then
    client="$($tmux_bin display-message -p '#{client_name}')"
fi

$tmux_bin switch-client -c "$client" -T mode-rename-tab
$tmux_bin command-prompt -t "$client" -F -p 'Rename tab:' \
    'rename-window -t "#{window_id}" "%%" \; switch-client -T root'
