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

style='bg=#{@theme_background},fg=#{@theme_muted}'
border='bg=#{@theme_background},fg=#{@theme_background}'
selected='bg=#{@theme_accent_alt},fg=#{@theme_background},bold'
run="$script_dir/panel-action.sh"

case "$mode" in
    normal|locked)
        title='MODE'
        set -- 'Return to normal' '' "run-shell -b '$run normal $client $mode'"
        ;;
    move)
        title='MOVE PANE'
        set -- 'Move left [h/←]' 'h' "run-shell -b '$run move-left $client $mode'" \
            'Move down [j/↓]' 'j' "run-shell -b '$run move-down $client $mode'" \
            'Move up [k/↑]' 'k' "run-shell -b '$run move-up $client $mode'" \
            'Move right [l/→]' 'l' "run-shell -b '$run move-right $client $mode'" \
            'Exit mode [q]' 'q' "run-shell -b '$run normal $client $mode'"
        ;;
    resize)
        title='RESIZE PANE'
        set -- 'Expand left [h/←]' 'h' "run-shell -b '$run resize-left $client $mode'" \
            'Expand down [j/↓]' 'j' "run-shell -b '$run resize-down $client $mode'" \
            'Expand up [k/↑]' 'k' "run-shell -b '$run resize-up $client $mode'" \
            'Expand right [l/→]' 'l' "run-shell -b '$run resize-right $client $mode'" \
            'Shrink from right [M-h/M-←]' 'M-h' "run-shell -b '$run shrink-right $client $mode'" \
            'Shrink from up [M-j/M-↓]' 'M-j' "run-shell -b '$run shrink-top $client $mode'" \
            'Shrink from down [M-k/M-↑]' 'M-k' "run-shell -b '$run shrink-bottom $client $mode'" \
            'Shrink from left [M-l/M-→]' 'M-l' "run-shell -b '$run shrink-left $client $mode'" \
            'Exit mode [q]' 'q' "run-shell -b '$run normal $client $mode'"
        ;;
    pane)
        title='PANE CONTROL'
        set -- 'Focus left [h/←]' 'h' "run-shell -b '$run pane-left $client $mode'" \
            'Focus down [j/↓]' 'j' "run-shell -b '$run pane-down $client $mode'" \
            'Focus up [k/↑]' 'k' "run-shell -b '$run pane-up $client $mode'" \
            'Focus right [l/→]' 'l' "run-shell -b '$run pane-right $client $mode'" \
            'Split pane below [n]' 'n' "run-shell -b '$run split-down $client $mode'" \
            'Split pane right [m]' 'm' "run-shell -b '$run split-right $client $mode'" \
            'Floating pane [,]' ',' "run-shell -b '$run floating $client $mode'" \
            'Zoom [z]' 'z' "run-shell -b '$run zoom $client $mode'" \
            'Exit mode [q]' 'q' "run-shell -b '$run normal $client $mode'"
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
