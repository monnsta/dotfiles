#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"
page="${1:-modes}"
client="${2:-}"

if [ -z "$client" ]; then
    client="$("$tmux_bin" display-message -p '#{client_name}')"
fi

style='bg=#{@theme_background},fg=#{@theme_muted}'
border='bg=#{@theme_background},fg=#{@theme_accent}'
selected='bg=#{@theme_accent},fg=#{@theme_background},bold'

case "$page" in
    modes)
        exec "$tmux_bin" display-menu -c "$client" -M -x R -y S \
            -T 'MODES' -s "$style" -S "$border" -H "$selected" \
            'Normal  [Esc]' 'Escape' 'run-shell -b "$HOME/.config/tmux/scripts/mode-panel.sh normal #{client_name}"' \
            'Locked  [M-`]' 'M-`' 'run-shell -b "$HOME/.config/tmux/scripts/mode-panel.sh locked #{client_name}"' \
            'Resize  [C-n]' 'C-n' 'run-shell -b "$HOME/.config/tmux/scripts/mode-panel.sh resize #{client_name}"' \
            'Pane  [C-p]' 'C-p' 'run-shell -b "$HOME/.config/tmux/scripts/mode-panel.sh pane #{client_name}"' \
            'Move  [C-h]' 'C-h' 'run-shell -b "$HOME/.config/tmux/scripts/mode-panel.sh move #{client_name}"' \
            'Tab  [C-t]' 'C-t' 'run-shell -b "$HOME/.config/tmux/scripts/mode-panel.sh tab #{client_name}"' \
            'Scroll  [C-b []' '[' 'run-shell -b "$HOME/.config/tmux/scripts/mode-panel.sh scroll #{client_name}"' \
            'Search  [C-f]' 'C-f' 'run-shell -b "$HOME/.config/tmux/scripts/mode-panel.sh search #{client_name}"' \
            'Enter Search  [Enter]' 'Enter' 'run-shell -b "$HOME/.config/tmux/scripts/mode-panel.sh enter-search #{client_name}"' \
            'Rename Tab  [C-t r]' 'T' 'run-shell -b "$HOME/.config/tmux/scripts/mode-panel.sh rename-tab #{client_name}"' \
            'Rename Pane  [C-p r]' 'P' 'run-shell -b "$HOME/.config/tmux/scripts/mode-panel.sh rename-pane #{client_name}"' \
            'Rename Session  [C-o r]' 'S' 'run-shell -b "$HOME/.config/tmux/scripts/mode-panel.sh rename-session #{client_name}"' \
            'Session  [C-o]' 'C-o' 'run-shell -b "$HOME/.config/tmux/scripts/mode-panel.sh session #{client_name}"' \
            'Tmux  [C-b]' 'C-b' 'run-shell -b "$HOME/.config/tmux/scripts/mode-panel.sh tmux #{client_name}"' \
            'Keybinds  →' 'b' 'run-shell -b "$HOME/.config/tmux/scripts/mode-menu.sh keybinds #{client_name}"'
        ;;
    keybinds)
        exec "$tmux_bin" display-menu -c "$client" -M -x R -y S \
            -T 'TMUX KEYBINDS' -s "$style" -S "$border" -H "$selected" \
            'New tab  [C-b c]' 'c' 'run-shell -b "$HOME/.config/tmux/scripts/new-tab.sh #{client_name}"' \
            'Split below  [C-b "]' '"' 'split-window -v \; switch-client -T root' \
            'Split right  [C-b %]' '%' 'split-window -h \; switch-client -T root' \
            'Next tab  [C-b n]' 'n' 'run-shell -b "$HOME/.config/tmux/scripts/menu-action.sh next #{client_name}"' \
            'Previous tab  [C-b p]' 'p' 'run-shell -b "$HOME/.config/tmux/scripts/menu-action.sh previous #{client_name}"' \
            'Kill pane  [C-b x]' 'x' 'confirm-before -p "Kill this pane? (y/n)" "kill-pane \\; switch-client -T root"' \
            'Zoom pane  [C-b z]' 'z' 'resize-pane -Z \; switch-client -T root' \
            'Detach  [C-b d]' 'd' 'detach-client' \
            'Choose session  [C-b s]' 's' 'choose-tree -Zs \; switch-client -T root' \
            'Scrollback  [C-b [ ]' '[' 'run-shell -b "$HOME/.config/tmux/scripts/mode-panel.sh scroll #{client_name}"' \
            'Command prompt  [C-b :]' ':' 'command-prompt -p "Command:" "%% \; switch-client -T root"' \
            'List keybinds  [C-b ?]' '?' 'display-popup -E -w 80% -h 80% "tmux list-keys" \; switch-client -T root' \
            'Rename tab  [C-b ,]' ',' 'run-shell -b "$HOME/.config/tmux/scripts/rename-tab.sh #{client_name}"' \
            'Next pane  [C-b o]' 'o' 'select-pane -t :.+ \; switch-client -T root' \
            'Break pane  [C-b !]' '!' 'break-pane \; switch-client -T root' \
            'Kill tab  [C-b &]' '&' 'confirm-before -p "Kill this tab? (y/n)" "kill-window \\; switch-client -T root"' \
            'Modes  ←' 'm' 'run-shell -b "$HOME/.config/tmux/scripts/mode-menu.sh modes #{client_name}"'
        ;;
    *)
        printf 'Unknown menu page: %s\n' "$page" >&2
        exit 2
        ;;
esac
