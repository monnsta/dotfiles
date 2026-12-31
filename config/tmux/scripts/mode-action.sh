#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"
action="${1:?Missing mode}"
client="${2:-}"
script_dir="$HOME/.config/tmux/scripts"

if [ "$action" = pane-mode-changed ]; then
    pane="$client"
    mode_entered="${3:-0}"

    [ "$mode_entered" = 0 ] || exit 0

    clients="$("$tmux_bin" list-clients -F '#{client_name}|#{pane_id}|#{client_key_table}' 2>/dev/null || true)"

    [ -n "$clients" ] || exit 0

    printf '%s\n' "$clients" |
        while IFS='|' read -r candidate_client candidate_pane key_table; do
            [ "$candidate_pane" = "$pane" ] || continue

            case "$key_table" in
                mode-scroll|mode-search|mode-enter-search)
                    "$tmux_bin" switch-client -c "$candidate_client" -T root 2>/dev/null || true
                    ;;
            esac
        done

    exit 0
fi

if [ -z "$client" ]; then
    client="$("$tmux_bin" display-message -p '#{client_name}')"
fi

context="$("$tmux_bin" display-message -p -c "$client" '#{pane_id}|#{pane_in_mode}|#{client_key_table}')"
IFS='|' read -r pane in_mode key_table <<EOF_CONTEXT
$context
EOF_CONTEXT
session_id="$("$tmux_bin" display-message -p -c "$client" '#{session_id}')"

if [ "$action" = toggle ]; then
    if [ "$key_table" = root ] && [ "$in_mode" != 1 ]; then
        action=locked
    else
        action=normal
    fi
fi

case "$action" in
    toggle|normal|locked|resize|pane|move|tab|session|tmux|rename-tab|rename-pane|rename-session)
        if [ "$in_mode" = 1 ]; then
            "$tmux_bin" send-keys -t "$pane" -X cancel
        fi
        ;;
    scroll|search|enter-search)
        if [ "$in_mode" != 1 ]; then
            "$tmux_bin" copy-mode -t "$pane"
        fi
        ;;
    *)
        printf 'Unknown mode: %s\n' "$action" >&2
        exit 2
        ;;
esac

case "$action" in
    normal) table=root ;;
    locked) table=mode-locked ;;
    resize) table=mode-resize ;;
    pane) table=mode-pane ;;
    move) table=mode-move ;;
    tab) table=mode-tab ;;
    scroll) table=mode-scroll ;;
    search) table=mode-search ;;
    enter-search) table=mode-enter-search ;;
    rename-tab) table=mode-rename-tab ;;
    rename-pane) table=mode-rename-pane ;;
    rename-session) table=mode-rename-session ;;
    session) table=mode-session ;;
    tmux) table=prefix ;;
esac

default_table=root
if [ "$action" = locked ]; then
    default_table=mode-locked
fi

"$tmux_bin" set-option -t "$session_id" key-table "$default_table"
"$tmux_bin" switch-client -c "$client" -T "$table"

case "$action" in
    rename-tab)
        "$script_dir/rename-tab.sh" "$client"
        ;;
    rename-pane)
        "$tmux_bin" command-prompt -t "$client" -F -p 'Rename pane:' \
            'select-pane -T "%%%" \; switch-client -T root'
        ;;
    rename-session)
        "$tmux_bin" command-prompt -t "$client" -F -p 'Rename session:' \
            'rename-session "%%%" \; switch-client -T root'
        ;;
esac
