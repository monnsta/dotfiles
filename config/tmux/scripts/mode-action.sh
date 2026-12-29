#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"
action="${1:?Missing mode}"
client="${2:-}"

if [ -z "$client" ]; then
    client="$($tmux_bin display-message -p '#{client_name}')"
fi

context="$($tmux_bin display-message -p -c "$client" '#{pane_id}|#{pane_in_mode}')"
IFS='|' read -r pane in_mode <<EOF_CONTEXT
$context
EOF_CONTEXT

case "$action" in
    normal|locked|resize|pane|move|tab|session|tmux|rename-tab|rename-pane|rename-session)
        if [ "$in_mode" = 1 ]; then
            $tmux_bin send-keys -t "$pane" -X cancel
        fi
        ;;
    scroll|search|enter-search)
        if [ "$in_mode" != 1 ]; then
            $tmux_bin copy-mode -t "$pane"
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

$tmux_bin switch-client -c "$client" -T "$table"

case "$action" in
    rename-tab)
        $tmux_bin command-prompt -t "$client" -F -p 'Rename tab:' \
            'rename-window -t "#{window_id}" "%%" \; switch-client -T root'
        ;;
    rename-pane)
        $tmux_bin command-prompt -t "$client" -F -p 'Rename pane:' \
            'select-pane -T "%%" \; switch-client -T root'
        ;;
    rename-session)
        $tmux_bin command-prompt -t "$client" -F -p 'Rename session:' \
            'rename-session "%%" \; switch-client -T root'
        ;;
esac
