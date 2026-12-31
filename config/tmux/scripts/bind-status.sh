#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"
script_dir="$HOME/.config/tmux/scripts"
mode_action="$script_dir/mode-action.sh"
status_action="$script_dir/status-action.sh"

interactive_tables='root prefix mode-resize mode-pane mode-move mode-tab mode-scroll mode-search mode-enter-search mode-rename-tab mode-rename-pane mode-rename-session mode-session copy-mode-vi'

for table in $interactive_tables; do
    "$tmux_bin" bind-key -T "$table" F1 run-shell -b \
        "sh \"$script_dir/mode-menu.sh\" modes #{client_name}"
    "$tmux_bin" bind-key -T "$table" 'M-`' run-shell -b \
        "$mode_action locked #{client_name}"
    "$tmux_bin" bind-key -T "$table" MouseDown1Status \
        set-option -F -q @status-press-token '#{e|+|:#{@status-press-token},1}' \; \
        set-option -F -q @status-pressed \
        '#{?#{==:#{mouse_status_range},window},window:#{window_id},#{mouse_status_range}}' \; \
        set-option -F -q @status-pressed-action \
        '#{?#{==:#{mouse_status_range},window},window:#{window_id},#{mouse_status_range}}' \; \
        refresh-client -S \; \
        run-shell -b "'$status_action' expire '#{session_id}' '#{client_name}' '#{@status-press-token}'"
    "$tmux_bin" bind-key -T "$table" MouseUp1Status \
        run-shell -b "'$status_action' click '#{client_name}' '#{mouse_status_range}' '#{window_id}' '#{@status-pressed-action}'" \; \
        set-option -u -q @status-pressed \; \
        set-option -u -q @status-pressed-action \; \
        refresh-client -S
    "$tmux_bin" bind-key -T "$table" DoubleClick1Status if-shell -F \
        '#{==:#{mouse_status_range},window}' \
        'run-shell -b "$HOME/.config/tmux/scripts/rename-tab.sh #{client_name}"' \
        'run-shell -b true'
done

"$tmux_bin" bind-key -T mode-locked 'M-`' switch-client -T root
"$tmux_bin" bind-key -T mode-locked MouseDown1Status \
    set-option -F -q @status-press-token '#{e|+|:#{@status-press-token},1}' \; \
    set-option -F -q @status-pressed \
    '#{?#{==:#{mouse_status_range},window},window:#{window_id},#{mouse_status_range}}' \; \
    set-option -F -q @status-pressed-action \
    '#{?#{==:#{mouse_status_range},window},window:#{window_id},#{mouse_status_range}}' \; \
    refresh-client -S \; \
    run-shell -b "'$status_action' expire '#{session_id}' '#{client_name}' '#{@status-press-token}'"
"$tmux_bin" bind-key -T mode-locked MouseUp1Status \
    run-shell -b "'$status_action' click '#{client_name}' '#{mouse_status_range}' '#{window_id}' '#{@status-pressed-action}'" \; \
    set-option -u -q @status-pressed \; \
    set-option -u -q @status-pressed-action \; \
    refresh-client -S
"$tmux_bin" bind-key -T mode-locked DoubleClick1Status if-shell -F \
    '#{==:#{mouse_status_range},window}' \
    'run-shell -b "$HOME/.config/tmux/scripts/rename-tab.sh #{client_name} mode-locked"' \
    'run-shell -b true'
