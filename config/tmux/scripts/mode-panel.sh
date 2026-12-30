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
        set -- 'Return to normal' '' "run-shell -b '$run normal $client $mode'"
        ;;
    move)
        title='MOVE PANE'
        set -- '← Left' 'h' "run-shell -b '$run move-left $client $mode'" \
            '↓ Down' 'j' "run-shell -b '$run move-down $client $mode'" \
            '↑ Up' 'k' "run-shell -b '$run move-up $client $mode'" \
            '→ Right' 'l' "run-shell -b '$run move-right $client $mode'" \
            'Fine left' 'H' "run-shell -b '$run move-left-fine $client $mode'" \
            'Fine down' 'J' "run-shell -b '$run move-down-fine $client $mode'" \
            'Fine up' 'K' "run-shell -b '$run move-up-fine $client $mode'" \
            'Fine right' 'L' "run-shell -b '$run move-right-fine $client $mode'" \
            'Exit mode' 'q' "run-shell -b '$run normal $client $mode'"
        ;;
    resize)
        title='RESIZE PANE'
        set -- '← Narrow' 'h' "run-shell -b '$run resize-left $client $mode'" \
            '↓ Shorter' 'j' "run-shell -b '$run resize-down $client $mode'" \
            '↑ Taller' 'k' "run-shell -b '$run resize-up $client $mode'" \
            '→ Wider' 'l' "run-shell -b '$run resize-right $client $mode'" \
            'Exit mode' 'q' "run-shell -b '$run normal $client $mode'"
        ;;
    pane)
        title='PANE CONTROL'
        set -- 'Focus left' 'h' "run-shell -b '$run pane-left $client $mode'" \
            'Focus down' 'j' "run-shell -b '$run pane-down $client $mode'" \
            'Focus up' 'k' "run-shell -b '$run pane-up $client $mode'" \
            'Focus right' 'l' "run-shell -b '$run pane-right $client $mode'" \
            'Split below' 'n' "run-shell -b '$run split-down $client $mode'" \
            'Split right' 's' "run-shell -b '$run split-right $client $mode'" \
            'Zoom' 'z' "run-shell -b '$run zoom $client $mode'" \
            'Exit mode' 'q' "run-shell -b '$run normal $client $mode'"
        ;;
    tab)
        title='TAB CONTROL'
        set -- 'Previous tab' 'h' "run-shell -b '$run previous $client $mode'" \
            'Next tab' 'l' "run-shell -b '$run next $client $mode'" \
            'New tab' 'n' "run-shell -b '$run new $client $mode'" \
            'Rename tab' 'r' "run-shell -b '$run rename $client $mode'" \
            'Exit mode' 'q' "run-shell -b '$run normal $client $mode'"
        ;;
    scroll)
        title='SCROLLBACK'
        set -- 'Page up' 'u' "run-shell -b '$run page-up $client $mode'" \
            'Page down' 'd' "run-shell -b '$run page-down $client $mode'" \
            'Top' 'g' "run-shell -b '$run top $client $mode'" \
            'Bottom' 'G' "run-shell -b '$run bottom $client $mode'" \
            'Exit mode' 'q' "run-shell -b '$run normal $client $mode'"
        ;;
    search|enter-search)
        title='SEARCH'
        set -- 'Search forward' '/' "run-shell -b '$run search-forward $client $mode'" \
            'Search backward' '?' "run-shell -b '$run search-backward $client $mode'" \
            'Exit mode' 'q' "run-shell -b '$run normal $client $mode'"
        ;;
    session)
        title='SESSION CONTROL'
        set -- 'Choose session' 's' "run-shell -b '$run choose-session $client $mode'" \
            'New session' 'n' "run-shell -b '$run new-session $client $mode'" \
            'Detach' 'd' "run-shell -b '$run detach $client $mode'" \
            'Exit mode' 'q' "run-shell -b '$run normal $client $mode'"
        ;;
    rename-tab|rename-pane|rename-session)
        title='RENAME'
        set -- 'Enter name' '' "run-shell -b '$run $mode $client $mode'" \
            'Exit mode' 'q' "run-shell -b '$run normal $client $mode'"
        ;;
    tmux)
        title='TMUX'
        set -- 'New tab' 'c' "run-shell -b '$run new $client $mode'" \
            'Next tab' 'n' "run-shell -b '$run next $client $mode'" \
            'Previous tab' 'p' "run-shell -b '$run previous $client $mode'" \
            'Exit mode' 'q' "run-shell -b '$run normal $client $mode'"
        ;;
    *)
        printf 'No control panel for mode: %s\n' "$mode" >&2
        exit 2
        ;;
esac

exec "$tmux_bin" display-menu -c "$client" -M -x R -y S \
    -T "$title" -s "$style" -S "$border" -H "$selected" "$@"
