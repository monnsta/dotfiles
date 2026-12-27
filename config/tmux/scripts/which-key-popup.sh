#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"
scripts_dir="$HOME/.config/tmux/scripts"
menu="$scripts_dir/which-key.sh"
registry="$scripts_dir/keybinds.conf"

pane_id="${1:?Missing pane ID}"
initial_view="${2:-root}"

if [ ! -x "$menu" ]; then
	printf 'which-key: menu script is missing or not executable: %s\n' "$menu" >&2
	exit 1
fi

if [ ! -f "$registry" ]; then
	printf 'which-key: registry is missing: %s\n' "$registry" >&2
	exit 1
fi

context="$("$tmux_bin" display-message -p -t "$pane_id" \
	'#{session_name}|#{window_index}|#{pane_index}|#{pane_current_path}|#{client_width}|#{client_height}')"

IFS='|' read -r session_name win_idx pane_idx pane_path client_width client_height <<EOF
$context
EOF

case "$client_width" in
	''|*[!0-9]*) client_width=80 ;;
esac
case "$client_height" in
	''|*[!0-9]*) client_height=24 ;;
esac

width="$("$menu" --width all)"
max_width=$((client_width * 64 / 100))
[ "$max_width" -lt 20 ] && max_width=$((client_width - 2))
[ "$max_width" -lt 1 ] && max_width=1
[ "$width" -gt "$max_width" ] && width="$max_width"

height=$("$menu" --height max "$client_height")
height=$((height + 5))
max_height=$((client_height - 5))
[ "$max_height" -lt 5 ] && max_height=5
[ "$height" -gt "$max_height" ] && height="$max_height"

target="${session_name}:${win_idx}.${pane_idx}"

shell_quote() {
	printf "'"
	printf '%s' "$1" | sed "s/'/'\\\\''/g"
	printf "'"
}

popup_command="$(shell_quote "$menu")"
popup_command="$popup_command $(shell_quote "$target")"
popup_command="$popup_command $(shell_quote "$pane_id")"
popup_command="$popup_command $(shell_quote "$session_name")"
popup_command="$popup_command $(shell_quote "$win_idx")"
popup_command="$popup_command $(shell_quote "$pane_idx")"
popup_command="$popup_command $(shell_quote "$pane_path")"
popup_command="$popup_command $(shell_quote "$client_width")"
popup_command="$popup_command $(shell_quote "$client_height")"
popup_command="$popup_command $(shell_quote "$initial_view")"

if [ -n "${TMUX_CLIENT:-}" ]; then
	exec "$tmux_bin" display-popup \
		-E \
		-c "$TMUX_CLIENT" \
		-s 'bg=#000000' \
		-S 'bg=#000000,fg=white' \
		-b rounded \
		-w "$width" \
		-h "$height" \
		-x R \
		-y P \
		-d "$pane_path" \
		"$popup_command"
else
	exec "$tmux_bin" display-popup \
		-E \
		-s 'bg=#000000' \
		-S 'bg=#000000,fg=white' \
		-b rounded \
		-w "$width" \
		-h "$height" \
		-x R \
		-y P \
		-d "$pane_path" \
		"$popup_command"
fi
