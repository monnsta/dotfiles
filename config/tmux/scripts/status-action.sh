#!/bin/sh
set -eu

script_dir="$HOME/.config/tmux/scripts"
range="${1:-}"
client="${2:-}"

case "$range" in
    mode)
        "$script_dir/mode-action.sh" normal "$client"
        ;;
    tab-prev)
        "$script_dir/tab-page.sh" prev "$client"
        ;;
    tab-next)
        "$script_dir/tab-page.sh" next "$client"
        ;;
    menu)
        "$script_dir/mode-menu.sh" modes "$client"
        ;;
esac
