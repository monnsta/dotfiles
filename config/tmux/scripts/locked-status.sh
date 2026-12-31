#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"
script_dir="$HOME/.config/tmux/scripts"
range="${1:-}"
client="${2:-}"

"$script_dir/status-feedback.sh" release "$client"

case "$range" in
    mode)
        "$script_dir/mode-action.sh" normal "$client"
        ;;
    menu)
        "$script_dir/mode-menu.sh" modes "$client"
        ;;
    window)
        "$tmux_bin" set-option -u -w -q -t = @status-pressed
        "$tmux_bin" select-window -t =
        ;;
    tab-new)
        "$script_dir/new-tab.sh" "$client" mode-locked
        ;;
    tab-next)
        "$script_dir/tab-page.sh" next "$client"
        ;;
    tab-prev)
        "$script_dir/tab-page.sh" prev "$client"
        ;;
esac
