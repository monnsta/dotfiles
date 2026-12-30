#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"
direction="${1:-}"
step="${2:-5}"
client="${3:-}"

if [ -z "$client" ]; then
    client="$("$tmux_bin" display-message -p '#{client_name}')"
fi

case "$step" in
    ''|*[!0-9]*|0)
        printf 'Movement step must be a positive integer.\n' >&2
        exit 2
        ;;
esac

case "$direction" in
    left)
        movement=L
        neighbour='{left-of}'
        ;;
    down)
        movement=D
        neighbour='{down-of}'
        ;;
    up)
        movement=U
        neighbour='{up-of}'
        ;;
    right)
        movement=R
        neighbour='{right-of}'
        ;;
    *)
        printf 'Unknown pane movement direction: %s\n' "$direction" >&2
        exit 2
        ;;
esac

context="$("$tmux_bin" display-message -p -c "$client" \
    '#{pane_id}|#{pane_floating_flag}|#{pane_at_left}|#{pane_at_bottom}|#{pane_at_top}|#{pane_at_right}')"
IFS='|' read -r pane floating at_left at_bottom at_top at_right <<EOF_CONTEXT
$context
EOF_CONTEXT

[ -n "$pane" ] || exit 0

case "$direction" in
    left) at_edge="$at_left" ;;
    down) at_edge="$at_bottom" ;;
    up) at_edge="$at_top" ;;
    right) at_edge="$at_right" ;;
esac

if [ "$floating" = 1 ]; then
    move_options="$("$tmux_bin" list-commands move-pane 2>/dev/null || true)"
    for option in '-D lines' '-L columns' '-R columns' '-U lines'; do
        case "$move_options" in
            *"$option"*)
                ;;
            *)
                printf 'This tmux build reports a floating pane but does not support all floating-pane movement options.\n' >&2
                exit 1
                ;;
        esac
    done
    if ! "$tmux_bin" move-pane "-$movement" "$step" -t "$pane" 2>/dev/null; then
        exit 0
    fi
else
    [ "$at_edge" != 1 ] || exit 0
    if ! "$tmux_bin" swap-pane -s "$pane" -t "$neighbour" 2>/dev/null; then
        exit 0
    fi
fi
