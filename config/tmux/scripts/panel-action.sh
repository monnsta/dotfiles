#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"
action="${1:?Missing action}"
client="${2:-}"
mode="${3:-}"
script_dir="$HOME/.config/tmux/scripts"

resize_pane() {
    direction="$1"
    amount="$2"
    edge_format="$3"
    if [ -n "$edge_format" ]; then
        at_edge="$("$tmux_bin" display-message -p -t "$pane" "$edge_format")"
        [ "$at_edge" != 1 ] || return 0
    fi
    "$tmux_bin" resize-pane "$direction" "$amount" -t "$pane"
}

if [ -z "$client" ]; then
    client="$("$tmux_bin" display-message -p '#{client_name}')"
fi
pane="$("$tmux_bin" display-message -p -c "$client" '#{pane_id}')"
session="$("$tmux_bin" display-message -p -c "$client" '#{session_name}')"
pane_path="$("$tmux_bin" display-message -p -c "$client" '#{pane_current_path}')"

case "$action" in
    normal) "$tmux_bin" switch-client -c "$client" -T root ;;
    move-left|move-down|move-up|move-right)
        direction=${action#move-}
        step=1
        "$script_dir/move-pane.sh" "$direction" "$step" "$client"
        ;;
    resize-left) resize_pane -L 1 '#{pane_at_left}' ;;
    resize-down) resize_pane -D 1 '#{pane_at_bottom}' ;;
    resize-up) resize_pane -U 1 '#{pane_at_top}' ;;
    resize-right) resize_pane -R 1 '#{pane_at_right}' ;;
    shrink-right) resize_pane -R -1 '' ;;
    shrink-top) resize_pane -U -1 '' ;;
    shrink-bottom) resize_pane -D -1 '' ;;
    shrink-left) resize_pane -L -1 '' ;;
    pane-left) "$tmux_bin" select-pane -L -t "$pane" ;;
    pane-down) "$tmux_bin" select-pane -D -t "$pane" ;;
    pane-up) "$tmux_bin" select-pane -U -t "$pane" ;;
    pane-right) "$tmux_bin" select-pane -R -t "$pane" ;;
    split-down) "$tmux_bin" split-window -v -t "$pane" ;;
    split-right) "$tmux_bin" split-window -h -t "$pane" ;;
    floating) "$tmux_bin" new-pane -c "$pane_path" -t "$pane" ;;
    zoom) "$tmux_bin" resize-pane -Z -t "$pane" ;;
    previous) "$tmux_bin" previous-window -t "$session" ;;
    next) "$tmux_bin" next-window -t "$session" ;;
    new) "$script_dir/new-tab.sh" "$client" ;;
    rename) "$script_dir/rename-tab.sh" "$client" ;;
    page-up) "$tmux_bin" send-keys -t "$pane" -X page-up ;;
    page-down) "$tmux_bin" send-keys -t "$pane" -X page-down ;;
    top) "$tmux_bin" send-keys -t "$pane" -X history-top ;;
    bottom) "$tmux_bin" send-keys -t "$pane" -X history-bottom ;;
    search-forward) "$tmux_bin" command-prompt -t "$client" -T search -p 'Search forward:' 'send-keys -X search-forward "%%%"' ;;
    search-backward) "$tmux_bin" command-prompt -t "$client" -T search -p 'Search backward:' 'send-keys -X search-backward "%%%"' ;;
    choose-session) "$tmux_bin" choose-tree -Zs -t "$pane" ;;
    new-session)
        new_session="$("$tmux_bin" new-session -d -P -F '#{session_name}')"
        "$tmux_bin" switch-client -c "$client" -t "$new_session"
        ;;
    detach) "$tmux_bin" detach-client -t "$client" ;;
    rename-tab) "$script_dir/rename-tab.sh" "$client" ;;
    rename-pane) "$tmux_bin" command-prompt -t "$client" -p 'Rename pane:' 'select-pane -T "%%%" \; switch-client -T root' ;;
    rename-session) "$tmux_bin" command-prompt -t "$client" -p 'Rename session:' 'rename-session "%%%" \; switch-client -T root' ;;
    *) printf 'Unknown panel action: %s\n' "$action" >&2; exit 2 ;;
esac

case "$action" in
    normal|rename|rename-tab|rename-pane|rename-session|detach|choose-session|search-forward|search-backward) ;;
    *)
        if [ -n "$mode" ]; then
            "$script_dir/mode-panel.sh" "$mode" "$client"
        fi
        ;;
esac
