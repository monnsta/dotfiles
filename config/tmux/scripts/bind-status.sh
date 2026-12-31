#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"
script_dir="$HOME/.config/tmux/scripts"
status_action="$script_dir/status-action.sh"

interactive_tables='root prefix mode-resize mode-pane mode-move mode-tab mode-scroll mode-search mode-enter-search mode-rename-tab mode-rename-pane mode-rename-session mode-session copy-mode copy-mode-vi'
mouse_tables="$interactive_tables mode-locked"

for table in $interactive_tables; do
    "$tmux_bin" bind-key -T "$table" F1 run-shell -b \
        "sh \"$script_dir/mode-menu.sh\" modes #{client_name}"

    case "$table" in
        prefix)
            "$tmux_bin" bind-key -T "$table" C-b send-keys C-b
            ;;
        *)
            "$tmux_bin" bind-key -T "$table" C-b switch-client -T prefix
            ;;
    esac

    case "$table" in
        copy-mode|copy-mode-vi)
            "$tmux_bin" bind-key -T "$table" 'M-\;' send-keys -X cancel \; switch-client -T mode-locked
            ;;
        *)
            "$tmux_bin" bind-key -T "$table" 'M-\;' switch-client -T mode-locked
            ;;
    esac
done

for table in $mouse_tables; do
    "$tmux_bin" bind-key -T "$table" MouseDown1Status run-shell -b \
        "'$status_action' click '#{client_name}' '#{mouse_status_range}' '#{window_id}' '#{client_key_table}'"

    rename_return_table=root
    if [ "$table" = mode-locked ]; then
        rename_return_table=mode-locked
    fi

    rename_command="run-shell -b \"$script_dir/rename-tab.sh #{client_name} $rename_return_table\""
    "$tmux_bin" bind-key -T "$table" DoubleClick1Status if-shell -F \
        '#{==:#{mouse_status_range},window}' \
        "$rename_command" \
        'run-shell -b true'
done

"$tmux_bin" bind-key -T mode-locked 'M-\;' switch-client -T root
