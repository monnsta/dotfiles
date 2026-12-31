#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"
script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
action="${1:-show}"
client="${2:-}"
message="${3:-}"

if [ -z "$client" ]; then
    client="$("$tmux_bin" display-message -p '#{client_name}')"
fi

session_id="$("$tmux_bin" display-message -p -c "$client" '#{session_id}')"

case "$action" in
    show)
        [ -n "$message" ] || exit 0
        display_message=$(printf '%s' "$message" | tr '\r\n' '  ' | cut -c 1-58)
        "$tmux_bin" set-option -t "$session_id" @tmux-notice-message "$message"
        "$tmux_bin" set-option -t "$session_id" @tmux-notice-display "$display_message"
        copy_command="run-shell -b '$script_dir/notify.sh copy #{client_name}'"
        close_command="run-shell -b '$script_dir/notify.sh close #{client_name}'"
        exec "$tmux_bin" display-menu -c "$client" -M -x R -y 0 \
            -T 'COMMAND ERROR' \
            -s 'bg=#{@theme_background},fg=#{@theme_muted}' \
            -S 'bg=#{@theme_background},fg=#{@theme_danger}' \
            -H 'bg=#{@theme_danger},fg=#{@theme_background},bold' \
            '-#{q/h:@tmux-notice-display}' '' '' \
            'Copy to clipboard' 'c' "$copy_command" \
            '× Close' 'x' "$close_command"
        ;;
    command-error)
        message="tmux command failed: $message"
        exec "$0" show "$client" "$message"
        ;;
    copy)
        message="$("$tmux_bin" show-options -qv -t "$session_id" @tmux-notice-message)"
        [ -n "$message" ] || exit 0
        "$tmux_bin" set-buffer -w -t "$client" -b tmux-notice-error "$message"
        "$tmux_bin" display-message -c "$client" -d 1500 'Error copied to clipboard'
        ;;
    close)
        "$tmux_bin" set-option -u -t "$session_id" @tmux-notice-message 2>/dev/null || true
        "$tmux_bin" set-option -u -t "$session_id" @tmux-notice-display 2>/dev/null || true
        ;;
    *)
        printf 'Unknown notification action: %s\n' "$action" >&2
        exit 2
        ;;
esac
