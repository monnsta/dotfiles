#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"
action="${1:?Missing action}"
client="${2:-}"
mode="${3:-}"
script_dir="$HOME/.config/tmux/scripts"

if [ -z "$client" ]; then
    client="$("$tmux_bin" display-message -p '#{client_name}')"
fi
pane="$("$tmux_bin" display-message -p -c "$client" '#{pane_id}')"
session="$("$tmux_bin" display-message -p -c "$client" '#{session_name}')"

case "$action" in
    normal) "$tmux_bin" switch-client -c "$client" -T root ;;
    move-left|move-down|move-up|move-right|move-left-fine|move-down-fine|move-up-fine|move-right-fine)
        direction=${action#move-}
        step=5
        case "$direction" in
            *-fine) step=1; direction=${direction%-fine} ;;
        esac
        "$script_dir/move-pane.sh" "$direction" "$step" "$client"
        ;;
    resize-left) "$tmux_bin" resize-pane -L 5 -t "$pane" ;;
    resize-down) "$tmux_bin" resize-pane -D 5 -t "$pane" ;;
    resize-up) "$tmux_bin" resize-pane -U 5 -t "$pane" ;;
    resize-right) "$tmux_bin" resize-pane -R 5 -t "$pane" ;;
    shrink-right) "$tmux_bin" resize-pane -R -5 -t "$pane" ;;
    shrink-top) "$tmux_bin" resize-pane -U -5 -t "$pane" ;;
    shrink-bottom) "$tmux_bin" resize-pane -D -5 -t "$pane" ;;
    shrink-left) "$tmux_bin" resize-pane -L -5 -t "$pane" ;;
    pane-left) "$tmux_bin" select-pane -L -t "$pane" ;;
    pane-down) "$tmux_bin" select-pane -D -t "$pane" ;;
    pane-up) "$tmux_bin" select-pane -U -t "$pane" ;;
    pane-right) "$tmux_bin" select-pane -R -t "$pane" ;;
    split-down) "$tmux_bin" split-window -v -t "$pane"; "$tmux_bin" switch-client -c "$client" -T root ;;
    split-right) "$tmux_bin" split-window -h -t "$pane"; "$tmux_bin" switch-client -c "$client" -T root ;;
    zoom) "$tmux_bin" resize-pane -Z -t "$pane"; "$tmux_bin" switch-client -c "$client" -T root ;;
    previous) "$tmux_bin" previous-window -t "$session" ;;
    next) "$tmux_bin" next-window -t "$session" ;;
    new) "$script_dir/new-tab.sh" "$client" ;;
    rename) "$script_dir/rename-tab.sh" "$client" ;;
    page-up) "$tmux_bin" send-keys -t "$pane" -X page-up ;;
    page-down) "$tmux_bin" send-keys -t "$pane" -X page-down ;;
    top) "$tmux_bin" send-keys -t "$pane" -X history-top ;;
    bottom) "$tmux_bin" send-keys -t "$pane" -X history-bottom ;;
    search-forward) "$tmux_bin" command-prompt -t "$client" -p 'Search forward:' 'send-keys -X search-forward "%%"' ;;
    search-backward) "$tmux_bin" command-prompt -t "$client" -p 'Search backward:' 'send-keys -X search-backward "%%"' ;;
    choose-session) "$tmux_bin" choose-tree -Zs ;;
    new-session)
        new_session="$("$tmux_bin" new-session -d -P -F '#{session_name}')"
        "$tmux_bin" switch-client -c "$client" -t "$new_session"
        ;;
    detach) "$tmux_bin" detach-client -t "$client" ;;
    rename-tab) "$script_dir/rename-tab.sh" "$client" ;;
    rename-pane) "$tmux_bin" command-prompt -t "$client" -p 'Rename pane:' 'select-pane -T "%%"' ;;
    rename-session) "$tmux_bin" command-prompt -t "$client" -p 'Rename session:' 'rename-session "%%"' ;;
    *) printf 'Unknown panel action: %s\n' "$action" >&2; exit 2 ;;
esac

case "$action" in
    normal|rename|rename-tab|rename-pane|rename-session|detach|choose-session) ;;
    *)
        if [ -n "$mode" ]; then
            "$script_dir/mode-panel.sh" "$mode" "$client"
        fi
        ;;
esac
