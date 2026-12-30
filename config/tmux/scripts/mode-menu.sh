#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"
page="${1:-modes}"
client="${2:-}"

if [ -z "$client" ]; then
    client="$("$tmux_bin" display-message -p '#{client_name}')"
fi

case "$page" in
    modes)
        menu_label() {
            name=$1
            shortcut=$2
            padding=$((30 - ${#name} - ${#shortcut}))
            printf '#[fg=colour7]%s#[default]%*s#[fg=colour6]%s#[default]' \
                "$name" "$padding" '' "$shortcut"
        }

        exec "$tmux_bin" display-menu -c "$client" -M -x R -y S \
            -T '#[fg=colour6]MODES#[default]' \
            "$(menu_label 'Normal' 'Esc')" 'NoKey' 'run-shell -b "$HOME/.config/tmux/scripts/mode-panel.sh normal #{client_name}"' \
            "$(menu_label 'Locked' 'Alt `')" 'NoKey' 'run-shell -b "$HOME/.config/tmux/scripts/mode-panel.sh locked #{client_name}"' \
            "$(menu_label 'Resize' 'Ctrl n')" 'NoKey' 'run-shell -b "$HOME/.config/tmux/scripts/mode-panel.sh resize #{client_name}"' \
            "$(menu_label 'Pane' 'Ctrl p')" 'NoKey' 'run-shell -b "$HOME/.config/tmux/scripts/mode-panel.sh pane #{client_name}"' \
            "$(menu_label 'Move' 'ctrl h')" 'NoKey' 'run-shell -b "$HOME/.config/tmux/scripts/mode-panel.sh move #{client_name}"' \
            "$(menu_label 'Tab' 'ctrl t')" 'NoKey' 'run-shell -b "$HOME/.config/tmux/scripts/mode-panel.sh tab #{client_name}"' \
            "$(menu_label 'Scroll' '[')" 'NoKey' 'run-shell -b "$HOME/.config/tmux/scripts/mode-panel.sh scroll #{client_name}"' \
            "$(menu_label 'Search' 'Ctrl f')" 'NoKey' 'run-shell -b "$HOME/.config/tmux/scripts/mode-panel.sh search #{client_name}"' \
            "$(menu_label 'Enter Search' 'Enter')" 'NoKey' 'run-shell -b "$HOME/.config/tmux/scripts/mode-panel.sh enter-search #{client_name}"' \
            "$(menu_label 'Rename Tab' 'T')" 'NoKey' 'run-shell -b "$HOME/.config/tmux/scripts/mode-panel.sh rename-tab #{client_name}"' \
            "$(menu_label 'Rename Pane' 'P')" 'NoKey' 'run-shell -b "$HOME/.config/tmux/scripts/mode-panel.sh rename-pane #{client_name}"' \
            "$(menu_label 'Rename Session' 'S')" 'NoKey' 'run-shell -b "$HOME/.config/tmux/scripts/mode-panel.sh rename-session #{client_name}"' \
            "$(menu_label 'Session' 'Ctrl o')" 'NoKey' 'run-shell -b "$HOME/.config/tmux/scripts/mode-panel.sh session #{client_name}"' \
            "$(menu_label 'Tmux' 'Ctrl b')" 'NoKey' 'run-shell -b "$HOME/.config/tmux/scripts/mode-panel.sh tmux #{client_name}"' \
            "$(menu_label 'Keybinds  →' 'b')" 'NoKey' 'run-shell -b "$HOME/.config/tmux/scripts/mode-menu.sh keybinds #{client_name}"'
        ;;
    keybinds)
        exec "$tmux_bin" display-menu -c "$client" -M -x R -y S \
            -T 'TMUX KEYBINDS' \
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
