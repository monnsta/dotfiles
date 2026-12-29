#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"
action="${1:-sync}"
client="${2:-}"

if [ -z "$client" ]; then
    client="$($tmux_bin display-message -p '#{client_name}' 2>/dev/null || true)"
fi
[ -n "$client" ] || exit 0

context="$($tmux_bin display-message -p -c "$client" \
    '#{session_name}|#{client_width}|#{window_index}|#{session_windows}' 2>/dev/null || true)"
[ -n "$context" ] || exit 0

IFS='|' read -r session width active count <<EOF_CONTEXT
$context
EOF_CONTEXT

case "$width" in ''|*[!0-9]*) width=80 ;; esac
case "$active" in ''|*[!0-9]*) active=1 ;; esac
case "$count" in ''|*[!0-9]*) count=1 ;; esac

if [ "$width" -lt 70 ]; then
    slot_width=8
else
    slot_width=14
fi
page_size=$(((width - 27) / slot_width))
[ "$page_size" -lt 2 ] && page_size=2
[ "$page_size" -gt 9 ] && page_size=9

offset="$($tmux_bin show-options -qv -t "$session" @tab-offset 2>/dev/null || printf '1')"
case "$offset" in ''|*[!0-9]*) offset=1 ;; esac
[ "$offset" -lt 1 ] && offset=1

max_offset=$((count - page_size + 1))
[ "$max_offset" -lt 1 ] && max_offset=1

case "$action" in
    next)
        [ "$offset" -lt "$max_offset" ] && offset=$((offset + 1))
        ;;
    prev)
        [ "$offset" -gt 1 ] && offset=$((offset - 1))
        ;;
    focus)
        if [ "$active" -lt "$offset" ]; then
            offset=$active
        elif [ "$active" -ge $((offset + page_size)) ]; then
            offset=$((active - page_size + 1))
        fi
        ;;
    sync|normalize)
        [ "$offset" -gt "$max_offset" ] && offset=$max_offset
        ;;
    *)
        printf 'Unknown tab-page action: %s\n' "$action" >&2
        exit 2
        ;;
esac

$tmux_bin set-option -t "$session" @tab-page-size "$page_size"
$tmux_bin set-option -t "$session" @tab-offset "$offset"
$tmux_bin refresh-client -S -t "$client"
