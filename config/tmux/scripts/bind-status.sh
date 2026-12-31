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
    "$tmux_bin" bind-key -T "$table" MouseDown1Status if-shell -F \
        '#{==:#{mouse_status_range},window}' \
        'set-option -w -t = @status-pressed 1 \\; refresh-client -S' \
        "run-shell -b '$script_dir/status-feedback.sh press #{client_name} #{mouse_status_range}'"
    "$tmux_bin" bind-key -T "$table" MouseUp1Status if-shell -F \
        '#{==:#{mouse_status_range},window}' \
        'set-option -u -w -q -t = @status-pressed \\; select-window -t = \\; refresh-client -S' \
        "run-shell -b '$status_action #{mouse_status_range} #{client_name}'"
    "$tmux_bin" bind-key -T "$table" DoubleClick1Status if-shell -F \
        '#{==:#{mouse_status_range},window}' \
        'run-shell -b "$HOME/.config/tmux/scripts/rename-tab.sh #{client_name}"' \
        'run-shell -b true'
done

"$tmux_bin" bind-key -T mode-locked 'M-`' switch-client -T root
"$tmux_bin" bind-key -T mode-locked MouseDown1Status if-shell -F \
    '#{==:#{mouse_status_range},window}' \
    'set-option -w -t = @status-pressed 1 \\; refresh-client -S' \
    "run-shell -b '$script_dir/status-feedback.sh press #{client_name} #{mouse_status_range}'"
"$tmux_bin" bind-key -T mode-locked MouseUp1Status if-shell -F \
    '#{==:#{mouse_status_range},window}' \
    'set-option -u -w -q -t = @status-pressed \\; select-window -t = \\; refresh-client -S' \
    "run-shell -b \"$script_dir/locked-status.sh #{mouse_status_range} #{client_name}\""
"$tmux_bin" bind-key -T mode-locked DoubleClick1Status if-shell -F \
    '#{==:#{mouse_status_range},window}' \
    'run-shell -b "$HOME/.config/tmux/scripts/rename-tab.sh #{client_name} mode-locked"' \
    'run-shell -b true'
