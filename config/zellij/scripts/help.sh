#!/bin/sh
set -eu

if ! command -v fzf >/dev/null 2>&1; then
    printf 'fzf is unavailable. Install the dotfiles tools.fzf task.\n'
    read -r _
    exit 1
fi

tab=$(printf '\t')
items=$(printf '%s\n' \
    "Ctrl g${tab}Lock mode${tab}locked" \
    "Ctrl p${tab}Pane mode${tab}pane" \
    "Ctrl t${tab}Tab mode${tab}tab" \
    "Ctrl n${tab}Resize mode${tab}resize" \
    "Ctrl h${tab}Move mode${tab}move" \
    "Ctrl s${tab}Scroll mode${tab}scroll" \
    "Ctrl o${tab}Session mode${tab}session")

if selection=$(
    printf '%s\n' "$items" |
        fzf \
            --delimiter="$tab" \
            --with-nth=1,2 \
            --nth=1,2 \
            --no-sort \
            --no-info \
            --layout=reverse \
            --height=100% \
            --border=rounded \
            --padding=1 \
            --prompt='Mode > ' \
            --header='Enter or double-click to switch · Esc to close' \
            --color='fg:#c8cdd6,bg:#000000,hl:#47c2cc,fg+:#ffffff,bg+:#3a3d4a,hl+:#9cf4fc,prompt:#98a3db,pointer:#6ec478,marker:#d94b6b,spinner:#47c2cc,header:#6c7185,border:#3a3d4a'
); then
    mode=$(printf '%s\n' "$selection" | awk -F '\t' '{ print $3 }')
    case "$mode" in
        locked|pane|tab|resize|move|scroll|session)
            zellij action switch-mode "$mode"
            ;;
    esac
else
    status=$?
    if [ "$status" -ne 1 ] && [ "$status" -ne 130 ]; then
        printf 'The mode picker exited with status %s. Press Enter to close.\n' "$status"
        read -r _
    fi
fi
