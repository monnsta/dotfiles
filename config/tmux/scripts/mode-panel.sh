#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"
script_dir="$HOME/.config/tmux/scripts"
mode="${1:?Missing mode}"
client="${2:-}"

if [ -z "$client" ]; then
    client="$("$tmux_bin" display-message -p '#{client_name}')"
fi

case "$mode" in
    rename-tab|rename-pane|rename-session)
        "$tmux_bin" switch-client -c "$client" -T "mode-$mode"
        ;;
    *)
        "$script_dir/mode-action.sh" "$mode" "$client"
        ;;
esac

style='bg=#000000,fg=#c8cdd6'
border='bg=#000000,fg=#000000'
selected='bg=#7dcfff,fg=#000000,bold'
run="$script_dir/panel-action.sh"

case "$mode" in
    normal|locked)
        title='MODE'
        set -- 'Return to normal' '' "run-shell -b '$run' normal $client"
        ;;
    move)
        title='MOVE PANE'
        set -- '← Left' 'h' "run-shell -b '$run' move-left $client" \
            '↓ Down' 'j' "run-shell -b '$run' move-down $client" \
            '↑ Up' 'k' "run-shell -b '$run' move-up $client" \
            '→ Right' 'l' "run-shell -b '$run' move-right $client" \
            'Fine left' 'H' "run-shell -b '$run' move-left-fine $client" \
            'Fine down' 'J' "run-shell -b '$run' move-down-fine $client" \
            'Fine up' 'K' "run-shell -b '$run' move-up-fine $client" \
            'Fine right' 'L' "run-shell -b '$run' move-right-fine $client" \
            'Exit mode' 'q' "run-shell -b '$run' normal $client"
        ;;
    resize)
        title='RESIZE PANE'
        set -- '← Narrow' 'h' "run-shell -b '$run' resize-left $client" \
            '↓ Shorter' 'j' "run-shell -b '$run' resize-down $client" \
            '↑ Taller' 'k' "run-shell -b '$run' resize-up $client" \
            '→ Wider' 'l' "run-shell -b '$run' resize-right $client" \
            'Exit mode' 'q' "run-shell -b '$run' normal $client"
        ;;
    pane)
        title='PANE CONTROL'
        set -- 'Focus left' 'h' "run-shell -b '$run' pane-left $client" \
            'Focus down' 'j' "run-shell -b '$run' pane-down $client" \
            'Focus up' 'k' "run-shell -b '$run' pane-up $client" \
            'Focus right' 'l' "run-shell -b '$run' pane-right $client" \
            'Split below' 'n' "run-shell -b '$run' split-down $client" \
            'Split right' 's' "run-shell -b '$run' split-right $client" \
            'Zoom' 'z' "run-shell -b '$run' zoom $client" \
            'Exit mode' 'q' "run-shell -b '$run' normal $client"
        ;;
    tab)
        title='TAB CONTROL'
        set -- 'Previous tab' 'h' "run-shell -b '$run' previous $client" \
            'Next tab' 'l' "run-shell -b '$run' next $client" \
            'New tab' 'n' "run-shell -b '$run' new $client" \
            'Rename tab' 'r' "run-shell -b '$run' rename $client" \
            'Exit mode' 'q' "run-shell -b '$run' normal $client"
        ;;
    scroll)
        title='SCROLLBACK'
        set -- 'Page up' 'u' "run-shell -b '$run' page-up $client" \
            'Page down' 'd' "run-shell -b '$run' page-down $client" \
            'Top' 'g' "run-shell -b '$run' top $client" \
            'Bottom' 'G' "run-shell -b '$run' bottom $client" \
            'Exit mode' 'q' "run-shell -b '$run' normal $client"
        ;;
    search|enter-search)
        title='SEARCH'
        set -- 'Search forward' '/' "run-shell -b '$run' search-forward $client" \
            'Search backward' '?' "run-shell -b '$run' search-backward $client" \
            'Exit mode' 'q' "run-shell -b '$run' normal $client"
        ;;
    session)
        title='SESSION CONTROL'
        set -- 'Choose session' 's' "run-shell -b '$run' choose-session $client" \
            'New session' 'n' "run-shell -b '$run' new-session $client" \
            'Detach' 'd' "run-shell -b '$run' detach $client" \
            'Exit mode' 'q' "run-shell -b '$run' normal $client"
        ;;
    rename-tab|rename-pane|rename-session)
        title='RENAME'
        set -- 'Enter name' '' "run-shell -b '$run' $mode $client" \
            'Exit mode' 'q' "run-shell -b '$run' normal $client"
        ;;
    tmux)
        title='TMUX'
        set -- 'New tab' 'c' "run-shell -b '$run' new $client" \
            'Next tab' 'n' "run-shell -b '$run' next $client" \
            'Previous tab' 'p' "run-shell -b '$run' previous $client" \
            'Exit mode' 'q' "run-shell -b '$run' normal $client"
        ;;
    *)
        printf 'No control panel for mode: %s\n' "$mode" >&2
        exit 2
        ;;
esac

exec "$tmux_bin" display-menu -c "$client" -M -x R -y S \
    -T "$title" -s "$style" -S "$border" -H "$selected" "$@"
