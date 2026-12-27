#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"

client="${1:?Missing client}"
pane_id="${2:?Missing pane ID}"
expected_table="${3:?Missing key table}"

delay="${TMUX_WHICH_KEY_DELAY:-0.18}"

sleep "$delay"

current_table="$("$tmux_bin" display-message \
    -p -t "$client" '#{client_key_table}' 2>/dev/null)" || exit 0

[ "$current_table" = "$expected_table" ] || exit 0

TMUX_CLIENT="$client" \
    "$HOME/.config/tmux/scripts/which-key-popup.sh" \
    "$pane_id" "${expected_table#which-}"
