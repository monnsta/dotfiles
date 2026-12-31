#!/bin/sh
set -eu

script_dir="$HOME/.config/tmux/scripts"
range="${1:-}"
client="${2:-}"

"$script_dir/status-feedback.sh" release "$client"
error_file=$(mktemp "${TMPDIR:-/tmp}/tmux-status-action.XXXXXX")
trap 'rm -f "$error_file"' EXIT HUP INT TERM

run_action() {
    if "$@" 2>"$error_file"; then
        return 0
    fi

    error=$(cat "$error_file")
    [ -n "$error" ] || error="Command failed: $*"
    "$script_dir/notify.sh" show "$client" "$error" || {
        printf '%s\n' "$error" >&2
    }
}

case "$range" in
    mode)
        run_action "$script_dir/mode-action.sh" normal "$client"
        ;;
    tab-prev)
        run_action "$script_dir/tab-page.sh" prev "$client"
        ;;
    tab-next)
        run_action "$script_dir/tab-page.sh" next "$client"
        ;;
    tab-new)
        run_action "$script_dir/new-tab.sh" "$client"
        ;;
    menu)
        run_action "$script_dir/mode-menu.sh" modes "$client"
        ;;
esac
