#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"
script_dir="$HOME/.config/tmux/scripts"
mode_menu="$script_dir/mode-menu.sh"
mode_action="$script_dir/mode-action.sh"
status_action="$script_dir/status-action.sh"
rename_tab="$script_dir/rename-tab.sh"

interactive_tables='root prefix mode-resize mode-pane mode-move mode-tab mode-scroll mode-search mode-enter-search mode-rename-tab mode-rename-pane mode-rename-session mode-session copy-mode-vi'

for table in $interactive_tables; do
    "$tmux_bin" bind-key -T "$table" F1 run-shell -b \
        "$mode_menu modes #{client_name}"
    "$tmux_bin" bind-key -T "$table" 'M-`' run-shell -b \
        "$mode_action locked #{client_name}"
    "$tmux_bin" bind-key -T "$table" MouseUp1Status if-shell -F \
        '#{==:#{mouse_status_range},window}' \
        'select-window -t = \; switch-client -T root' \
        "run-shell -b '$status_action #{mouse_status_range} #{client_name}'"
    "$tmux_bin" bind-key -T "$table" DoubleClick1Status if-shell -F \
        '#{==:#{mouse_status_range},window}' \
        "select-window -t = \; run-shell -b '$rename_tab #{client_name}'" \
        'run-shell -b true'
done

"$tmux_bin" bind-key -T mode-locked 'M-`' switch-client -T root
"$tmux_bin" bind-key -T mode-locked MouseUp1Status if-shell -F \
    '#{==:#{mouse_status_range},mode}' \
    "run-shell -b '$mode_action normal #{client_name}'" \
    'run-shell -b true'
"$tmux_bin" bind-key -T mode-locked DoubleClick1Status run-shell -b true
