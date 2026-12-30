#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"
client="${1:?Missing client}"
window_id="${2:?Missing window ID}"

"$tmux_bin" select-window -t "$window_id"
"$HOME/.config/tmux/scripts/rename-tab.sh" "$client"
