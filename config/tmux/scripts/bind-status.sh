#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"
script_dir="$HOME/.config/tmux/scripts"
mode_action="$script_dir/mode-action.sh"
status_action="$script_dir/status-action.sh"

interactive_tables='root prefix mode-resize mode-pane mode-move mode-tab mode-scroll mode-search mode-enter-search mode-rename-tab mode-rename-pane mode-rename-session mode-session copy-mode-vi'
mouse_tables="$interactive_tables mode-locked mode-locked-prefix"

for table in $interactive_tables; do
    "$tmux_bin" bind-key -T "$table" F1 run-shell -b \
        "sh \"$script_dir/mode-menu.sh\" modes #{client_name}"
    "$tmux_bin" bind-key -T "$table" 'M-`' run-shell -b \
        "$mode_action locked #{client_name}"
done

for table in $mouse_tables; do
    "$tmux_bin" bind-key -T "$table" MouseDown1Status \
        set-option -F -q @status-press-token '#{e|+|:#{@status-press-token},1}' \; \
        set-option -F -q @status-pressed \
        '#{?#{==:#{mouse_status_range},window},window:#{window_id},#{mouse_status_range}}' \; \
        refresh-client -S \; \
        if-shell -F '#{==:#{mouse_status_range},window}' 'select-window -t =' \
            "run-shell -b \"'$status_action' click '#{client_name}' '#{mouse_status_range}' '#{window_id}'\"" \; \
        run-shell -b "'$status_action' expire '#{session_id}' '#{client_name}' '#{@status-press-token}'"
    "$tmux_bin" bind-key -T "$table" MouseUp1Status \
        set-option -u -q @status-pressed \; \
        refresh-client -S

    rename_return_table=root
    case "$table" in
        mode-locked|mode-locked-prefix)
            rename_return_table=mode-locked
            ;;
    esac

    rename_command="run-shell -b \"$script_dir/rename-tab.sh #{client_name} $rename_return_table\""
    "$tmux_bin" bind-key -T "$table" DoubleClick1Status if-shell -F \
        '#{==:#{mouse_status_range},window}' \
        "$rename_command" \
        'run-shell -b true'
done

"$tmux_bin" bind-key -T mode-locked 'M-`' switch-client -T root
