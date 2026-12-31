#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"
action="${1:-sync}"
client="${2:-}"
focus_index="${3:-}"
session_id=""

if [ "$action" = sync-session ]; then
    session_id="$client"
    [ -n "$session_id" ] || exit 0
    client="$("$tmux_bin" list-clients -t "$session_id" -F '#{client_name}' 2>/dev/null | sed -n '1p')"
elif [ -z "$client" ]; then
    client="$("$tmux_bin" display-message -p '#{client_name}' 2>/dev/null || true)"
fi

if [ -n "$client" ]; then
    context="$("$tmux_bin" display-message -p -c "$client" \
        '#{session_id}|#{client_width}|#{window_index}|#{session_windows}' 2>/dev/null || true)"
elif [ -n "$session_id" ]; then
    context="$("$tmux_bin" display-message -p -t "$session_id" \
        '#{session_id}|80|1|#{session_windows}' 2>/dev/null || true)"
else
    exit 0
fi
[ -n "$context" ] || exit 0

IFS='|' read -r session_id width active count <<EOF_CONTEXT
$context
EOF_CONTEXT

case "$width" in ''|*[!0-9]*) width=80 ;; esac
if [ "$action" = focus-index ]; then
    case "$focus_index" in ''|*[!0-9]*) focus_index="$active" ;; esac
    active="$focus_index"
fi

case "$active" in ''|*[!0-9]*) active=1 ;; esac
case "$count" in ''|*[!0-9]*) count=1 ;; esac

slot_width=8
page_size=$(((width - 27) / slot_width))
[ "$page_size" -lt 1 ] && page_size=1

offset="$("$tmux_bin" show-options -qv -t "$session_id" @tab-offset 2>/dev/null || printf '1')"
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
    sync|sync-session|normalize|focus-index)
        [ "$offset" -gt "$max_offset" ] && offset=$max_offset
        ;;
    *)
        printf 'Unknown tab-page action: %s\n' "$action" >&2
        exit 2
        ;;
esac

"$tmux_bin" set-option -t "$session_id" @tab-page-size "$page_size"
"$tmux_bin" set-option -t "$session_id" @tab-max-offset "$max_offset"
"$tmux_bin" set-option -t "$session_id" @tab-offset "$offset"
"$tmux_bin" refresh-client -S -t "$client"
