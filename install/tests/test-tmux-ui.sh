#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd -P)
tmux_dir=$repo_root/config/tmux
scripts_dir=$tmux_dir/scripts
status_dir=$tmux_dir/status
keymaps_dir=$tmux_dir/keymaps
tmux_config=$tmux_dir/tmux.conf
status_format=$status_dir/format.conf
status_mode=$status_dir/mode.conf
status_tabs=$status_dir/tabs.conf
modes=$keymaps_dir/modes.conf
menu=$scripts_dir/mode-menu.sh

for script in "$scripts_dir"/*.sh; do
    sh -n "$script"
    [ -x "$script" ] || {
        printf 'tmux helper is not executable: %s\n' "$script" >&2
        exit 1
    }
done

for helper in "$status_format" "$status_mode" "$status_tabs"; do
    [ -f "$helper" ] || {
        printf 'Missing tmux status helper: %s\n' "$helper" >&2
        exit 1
    }
done

for required in bind-status.sh locked-status.sh menu-action.sh mode-action.sh mode-menu.sh mode-panel.sh panel-action.sh move-pane.sh notify.sh name-window.sh new-tab.sh pane-topbar.sh rename-tab.sh status-action.sh tab-page.sh pwd.sh; do
    [ -f "$scripts_dir/$required" ] || {
        printf 'Missing tmux UI file: %s\n' "$required" >&2
        exit 1
    }
done

[ -f "$modes" ] || {
    printf 'Missing tmux keymap file: %s\n' "$modes" >&2
    exit 1
}

if find "$scripts_dir" -type f -name '*.conf' | grep -q .; then
    printf 'tmux configuration fragments must not live in scripts/.\n' >&2
    exit 1
fi

if [ -e "$tmux_dir/tab-pad.sh" ] || [ -e "$scripts_dir/tab-pad.sh" ]; then
    printf 'Obsolete tmux helper remains: tab-pad.sh\n' >&2
    exit 1
fi

for obsolete in keybinds.conf which-key-delay.sh which-key-exec.sh which-key-generate.sh which-key-popup.sh which-key.sh; do
    if [ -e "$scripts_dir/$obsolete" ]; then
        printf 'Obsolete tmux key dispatcher remains: %s\n' "$obsolete" >&2
        exit 1
    fi
done

if grep -Eq 'tab-pad|which-key-delay|which-key-popup|which-key-generate|which-key-exec|which-key\.sh|status-right' "$tmux_config" "$modes"; then
    printf 'The current tmux configuration still references the old key dispatcher or tab padding.\n' >&2
    exit 1
fi

for expected in \
    'status 2' \
    'status-position bottom' \
    'status-format[0]' \
    'status-format[1]' \
    '#{pane_width}×#{pane_height}' \
    '#[default,norange]' \
    '#{W/i:' \
    '#{loop_index' \
    'window_active' \
    'e|>=|' \
    'e|<|' \
    '@tab-offset' \
    '@tab-page-size' \
    '@tab-max-offset' \
    '#[fg=#{@theme_danger}#,bg=#{@theme_surface_alt}#,bold]' \
    '#[fg=#{@theme_background}#,bg=#{@theme_accent_alt}#,bold]' \
    'status-justify left' \
    'pane-border-format' \
    'P#{pane_index} #{pane_current_command}' \
    '#{pane_width}×#{pane_height}' \
    'pane-topbar.sh #{hook_window}' \
    'pane-topbar.sh #{window_id}' \
    'pane-topbar.sh' \
    '#{=/5/…:window_name}' \
    'range=user|mode' \
    'range=user|menu' \
    'range=user|tab-prev' \
    'range=user|tab-next' \
    'range=user|tab-new' \
    '#[align=left]' \
    '#[align=right]' \
    'F1 Menu' \
    'client_key_table' \
    'name-window.sh #{window_id}' \
    'prefix C-b' \
    'C-h switch-client -T mode-move' \
    'C-n switch-client -T mode-resize' \
    'C-p switch-client -T mode-pane' \
    'C-t switch-client -T mode-tab' \
    'C-f copy-mode' \
    'C-o switch-client -T mode-session' \
    'M-n next-window' \
    'M-p previous-window'; do
    grep -Fq "$expected" "$tmux_config" "$status_format" "$status_mode" "$status_tabs" || {
        printf 'Missing tmux configuration feature: %s\n' "$expected" >&2
        exit 1
    }
done

grep -Fq 'pane-border-status off' "$tmux_config"
grep -Fq 'pane_status=top' "$scripts_dir/pane-topbar.sh"
grep -Fq 'if [ "$floating" = 1 ]' "$scripts_dir/pane-topbar.sh"
grep -Fq 'pane-border-status "$pane_status"' "$scripts_dir/pane-topbar.sh"
grep -Fq "set-window-option -g pane-border-style 'bg=#000000,fg=#ffffff'" "$tmux_config"
grep -Fq "set-window-option -g pane-active-border-style 'bg=#000000,fg=#ffffff'" "$tmux_config"
pane_status_format=$(sed -n '/^set-option -g pane-border-format/,/^set-window-option -g remain-on-exit/p' "$tmux_config")
if printf '%s\n' "$pane_status_format" | grep -Eq 'bg=|·'; then
    printf 'Pane information blocks must not define backgrounds or bullet separators.\n' >&2
    exit 1
fi
grep -Fq 'set-hook -g client-session-changed' "$tmux_config"
grep -Fq 'set-hook -g window-linked' "$tmux_config"
grep -Fq 'set-hook -g window-unlinked' "$tmux_config"
grep -Fq 'sync-session #{hook_session}' "$tmux_config"
grep -Fq 'set-hook -g pane-mode-changed' "$tmux_config"
grep -Fq 'mode-action.sh pane-mode-changed #{hook_pane} #{hook_mode_entered}' "$tmux_config"
grep -Eq 'set-hook -g client-attached .*tab-page[.]sh focus' "$tmux_config"
grep -Eq 'set-hook -g client-resized .*tab-page[.]sh focus' "$tmux_config"
grep -Eq 'set-hook -g client-session-changed .*tab-page[.]sh focus' "$tmux_config"
grep -Fq 'source-file "$HOME/.config/tmux/status/format.conf"' "$tmux_config"
grep -Fq 'source-file "$HOME/.config/tmux/status/mode.conf"' "$status_format"
grep -Fq 'source-file "$HOME/.config/tmux/status/tabs.conf"' "$status_format"
grep -Fq '#[fg=#{@theme_muted},bg=#{@theme_background},nobold]#{E:@status-tab-list}#[align=right]#{E:@status-tab-prev}' "$tmux_config"
grep -Fq '#{E:@status-tab-counter} #{E:@status-tab-next}' "$tmux_config"
grep -Fq '#[range=user|tab-new]' "$tmux_config"
grep -Fq '#[range=user|menu]' "$status_format"
grep -Fq ' < ,   }#[default]#[norange]' "$status_tabs"
grep -Fq ' > ,   }#[default]#[norange]' "$status_tabs"
grep -Fq '#[default]#[norange]' "$status_tabs"
grep -Fq "@status-tab-counter '#{?#{@tab-offset},#{@tab-offset},1}/#{?#{@tab-max-offset},#{@tab-max-offset},1}'" "$status_tabs"
grep -Fq 'bg=#{@theme_success}#,bold]} + #[default]#[norange]' "$tmux_config"
grep -Fq 'F1 Menu #[default,norange]' "$status_format"
grep -Fq '#[align=right]#[range=user|menu]' "$status_format"
grep -Fq '#{E:@status-tab-next} #[range=user|tab-new]' "$tmux_config"
grep -Fq '#[fg=#{@theme_background}#,bg=#{@theme_accent}#,bold]' "$status_format"
grep -Fq '#[fg=#{@theme_background}#,bg=#{@theme_accent_alt}#,bold]' "$status_format"
grep -Fq '#[fg=#{@theme_background}#,bg=#{@theme_accent}#,bold]' "$tmux_config"
grep -Fq '#[fg=#{@theme_background}#,bg=#{@theme_success}#,bold]' "$tmux_config"
grep -Fq '#{==:#{@status-pressed},menu}' "$status_format"
grep -Fq '#[range=user|tab-new]#{?#{==:#{@status-pressed},tab-new}' "$tmux_config"
grep -Fq '#[norange default]' "$status_tabs"
grep -Fq '#{=/5/…:window_name},#{p6:window_name}} #[norange default] #[default],}}' "$status_tabs"
grep -Fq '#[range=user|tab-prev]' "$status_tabs"
grep -Fq '#[range=user|tab-next]' "$status_tabs"
grep -Fq '#{==:#{@status-pressed},tab-prev}' "$status_tabs"
grep -Fq '#{==:#{@status-pressed},tab-next}' "$status_tabs"
grep -Fq 'window:#{window_id}' "$status_tabs"
grep -Fq '#{==:#{@status-pressed},mode}' "$status_format"
grep -Fq 'fg=#{@theme_muted}#,bg=#{@theme_surface}' "$status_tabs"

grep -Fq 'pwd.sh #{q/s:pane_current_path}' "$tmux_config"

if grep -Eq 'pwd[.]sh|pane_current_path' "$status_format" ||
    sed -n '/^set-option -g status-format\[1\]/p' "$tmux_config" |
        grep -Eq 'pwd[.]sh|pane_current_path'; then
    printf 'The path must appear only in the pane-border path block.\n' >&2
    exit 1
fi

if grep -Fq 'align=centre,width=8' "$tmux_config"; then
    printf 'Tab alignment must not constrain the status segment to a fixed width.\n' >&2
    exit 1
fi

if grep -Fq 'C-s copy-mode' "$tmux_config"; then
    printf 'Ctrl+S must remain available to applications.\n' >&2
    exit 1
fi
if grep -Eq 'bind-key -T copy-mode-vi (v|V|y) ' "$tmux_config" "$modes"; then
    printf 'Copy mode must retain tmux native selection and copy keys.\n' >&2
    exit 1
fi
grep -Fq 'set-option -s set-clipboard external' "$tmux_config"
grep -Fq 'copy-pipe-and-cancel termux-clipboard-set' "$tmux_config"
grep -Fq "slot_width=8" "$scripts_dir/tab-page.sh"
if grep -Fq '[ "$page_size" -gt 9 ]' "$scripts_dir/tab-page.sh"; then
    printf 'Tab paging must not impose an arbitrary nine-tab limit.\n' >&2
    exit 1
fi
grep -Fq '#(~/.config/tmux/scripts/pwd.sh #{q/s:pane_current_path})' "$tmux_config"
grep -Fq 'mode-panel.sh scroll #{client_name}' "$scripts_dir/mode-menu.sh"

for mode in \
    Normal Locked Resize Pane Move Tab Scroll Search 'Enter Search' \
    'Rename Tab' 'Rename Pane' 'Rename Session' Session Tmux; do
    grep -Fq "$mode" "$menu" || {
        printf 'Missing mode in the F1 menu: %s\n' "$mode" >&2
        exit 1
    }
done

grep -Fq 'bind-key -T mode-locked Any send-keys \; switch-client -T mode-locked' "$modes"
grep -Fq 'bind-key -T mode-locked C-b switch-client -T mode-locked-prefix' "$modes"
grep -Fq 'bind-key -T mode-locked-prefix Any send-keys' "$modes"
grep -Fq "bind-key -T mode-locked-prefix 'M-\`' switch-client -T root" "$modes"
grep -Fq 'new-tab.sh "#{client_name}" mode-locked' "$modes"
grep -Fq 'next-window \; switch-client -T mode-locked' "$modes"
grep -Fq "bind-key -T mode-locked 'M-\`'" "$scripts_dir/bind-status.sh"
if grep -Fq 'mode-locked F1' "$scripts_dir/bind-status.sh"; then
    printf 'F1 must not open the menu while Locked mode is active.\n' >&2
    exit 1
fi

grep -Fq 'bind-key -T mode-move h run-shell' "$modes"
grep -Fq 'move-pane.sh left 1' "$modes"
grep -Fq 'move-pane.sh right 1' "$modes"
grep -Fq 'bind-key -T mode-move Left run-shell' "$modes"
grep -Fq 'switch-client -T mode-move' "$modes"
grep -Fq "bind-key -T mode-resize h if-shell -F '#{pane_at_left}'" "$modes"
grep -Fq "'resize-pane -L 1' \; switch-client -T mode-resize" "$modes"
grep -Fq "'resize-pane -D 1' \; switch-client -T mode-resize" "$modes"
grep -Fq "'resize-pane -U 1' \; switch-client -T mode-resize" "$modes"
grep -Fq "'resize-pane -R 1' \; switch-client -T mode-resize" "$modes"
grep -Fq 'bind-key -T mode-resize M-h resize-pane -R -1' "$modes"
grep -Fq 'bind-key -T mode-resize M-Left resize-pane -R -1' "$modes"
grep -Fq 'bind-key -T mode-resize M-j resize-pane -U -1' "$modes"
grep -Fq 'bind-key -T mode-resize M-Down resize-pane -U -1' "$modes"
grep -Fq 'bind-key -T mode-resize M-k resize-pane -D -1' "$modes"
grep -Fq 'bind-key -T mode-resize M-Up resize-pane -D -1' "$modes"
grep -Fq 'bind-key -T mode-resize M-l resize-pane -L -1' "$modes"
grep -Fq 'bind-key -T mode-resize M-Right resize-pane -L -1' "$modes"
if grep -Fq "\; switch-client -T mode-resize'" "$modes"; then
    printf 'Resize if-shell branches must not contain nested command separators.\n' >&2
    exit 1
fi

grep -Fq "bind-key -T mode-resize Left if-shell -F '#{pane_at_left}'" "$modes"
grep -Fq 'bind-key -T mode-resize M-h resize-pane' "$modes"
grep -Fq 'bind-key -T mode-resize M-j resize-pane' "$modes"
grep -Fq 'bind-key -T mode-resize M-k resize-pane' "$modes"
grep -Fq 'bind-key -T mode-resize M-l resize-pane' "$modes"
grep -Fq 'bind-key -T mode-resize M-Left resize-pane' "$modes"
grep -Fq 'bind-key -T mode-resize M-Down resize-pane' "$modes"
grep -Fq 'bind-key -T mode-resize M-Up resize-pane' "$modes"
grep -Fq 'bind-key -T mode-resize M-Right resize-pane' "$modes"
grep -Fq 'bind-key -T mode-move q switch-client -T root' "$modes"
grep -Fq 'bind-key -T mode-resize q switch-client -T root' "$modes"
grep -Fq 'bind-key -T mode-pane h select-pane -L' "$modes"
grep -Fq 'bind-key -T mode-pane Left select-pane -L' "$modes"
grep -Fq 'bind-key -T mode-pane Down select-pane -D' "$modes"
grep -Fq 'bind-key -T mode-pane Up select-pane -U' "$modes"
grep -Fq 'bind-key -T mode-pane Right select-pane -R' "$modes"
grep -Fq 'bind-key -T mode-pane n split-window -v' "$modes"
grep -Fq 'bind-key -T mode-pane m split-window -h' "$modes"
grep -Fq "bind-key -T mode-pane ',' new-pane" "$modes"
grep -Fq 'bind-key -T mode-pane q switch-client -T root' "$modes"
grep -Fq 'Focus left [h/←]' "$scripts_dir/mode-panel.sh"
grep -Fq 'Split pane right [m]' "$scripts_dir/mode-panel.sh"
grep -Fq 'Floating pane [,]' "$scripts_dir/mode-panel.sh"
grep -Fq 'bind-key -T mode-tab h previous-window' "$modes"
grep -Fq 'bind-key -T mode-tab q switch-client -T root' "$modes"
grep -Fq 'bind-key -T mode-session s choose-tree -Zs' "$modes"
grep -Fq 'bind-key -T mode-session q switch-client -T root' "$modes"
if grep -Eq 'mode-(move|resize).*(5|fine)|Move left \(5\)|Fine left' "$modes" "$scripts_dir/mode-panel.sh"; then
    printf 'Move and resize modes must use only one-cell controls.\n' >&2
    exit 1
fi
grep -Fq 'Move left [h/←]' "$scripts_dir/mode-panel.sh"
grep -Fq 'Expand left [h/←]' "$scripts_dir/mode-panel.sh"
grep -Fq 'Shrink from up [M-j/M-↓]' "$scripts_dir/mode-panel.sh"
grep -Fq 'Shrink from down [M-k/M-↑]' "$scripts_dir/mode-panel.sh"
grep -Fq 'message-style "bg=#d94b6b,fg=#000000,fill=#d94b6b,bold"' "$tmux_dir/theme.conf"
grep -Fq 'message-command-style "bg=#000000,fg=#d94b6b,fill=#000000,bold"' "$tmux_dir/theme.conf"
grep -Fq 'DoubleClick1Status' "$scripts_dir/bind-status.sh"
grep -Fq 'MouseDown1Status' "$scripts_dir/bind-status.sh"
grep -Fq 'MouseDown1Status' "$scripts_dir/bind-status.sh"
grep -Fq "set-option -F -q @status-press-token '#{e|+|:#{@status-press-token},1}'" "$scripts_dir/bind-status.sh"
grep -Fq "set-option -F -q @status-pressed" "$scripts_dir/bind-status.sh"
grep -Fq "@status-pressed-action" "$scripts_dir/bind-status.sh"
grep -Fq "expire '#{session_id}' '#{client_name}' '#{@status-press-token}'" "$scripts_dir/bind-status.sh"
grep -Fq 'MouseUp1Status' "$scripts_dir/bind-status.sh"
if sed -n '/MouseUp1Status/,/refresh-client -S/p' "$scripts_dir/bind-status.sh" | grep -Fq 'run-shell -b'; then
    printf 'Mouse-up must dispatch the click before clearing the pressed state.\\n' >&2
    exit 1
fi
if sed -n '/MouseUp1Status/,/refresh-client -S/p' "$scripts_dir/bind-status.sh" | grep -Fq 'set-option -u -q @status-pressed-action'; then
    printf 'Mouse-up must preserve the saved action until its background handler reads it.\n' >&2
    exit 1
fi
grep -Fq "click '#{client_name}' '#{mouse_status_range}' '#{window_id}' '#{@status-pressed-action}'" "$scripts_dir/bind-status.sh"
grep -Fq 'sleep "${TMUX_STATUS_PRESS_TIMEOUT:-1}"' "$scripts_dir/status-action.sh"
if sed -n '/MouseDown1Status/,/refresh-client -S/p' "$scripts_dir/bind-status.sh" | grep -Fq 'run-shell'; then
    printf 'Mouse-down feedback must not spawn a shell process.\n' >&2
    exit 1
fi
grep -Fq 'status-action.sh" clear "$client"' "$scripts_dir/locked-status.sh"
grep -Fq 'window:#{window_id}' "$status_tabs"
grep -Fq '#{==:#{@status-pressed},tab-new}' "$tmux_config"
grep -Fq 'mouse_status_range' "$scripts_dir/bind-status.sh"
grep -Fq 'select-window -t "$pressed_window"' "$scripts_dir/status-action.sh"
if grep -Fq 'select-window \; run-shell -b' "$scripts_dir/bind-status.sh"; then
    printf 'Double-click handler must not chain select-window with the rename helper.\n' >&2
    exit 1
fi
grep -Fq 'rename-tab.sh #{client_name}' "$scripts_dir/bind-status.sh"
if grep -Fq 'command-prompt -t =' "$scripts_dir/bind-status.sh"; then
    printf 'Double-click rename must not target a client named =.\n' >&2
    exit 1
fi
grep -Fq -- '-x R -y S' "$menu"
grep -Fq 'Copy to clipboard' "$scripts_dir/notify.sh"
grep -Fq '× Close' "$scripts_dir/notify.sh"
grep -Fq 'notify.sh copy' "$scripts_dir/notify.sh"
grep -Fq 'notify.sh close' "$scripts_dir/notify.sh"
grep -Fq 'set-buffer -w -t "$client" -b tmux-notice-error' "$scripts_dir/notify.sh"
grep -Fq 'rename-window -t \"$window_id\" \"%%%\"' "$scripts_dir/rename-tab.sh"
grep -Fq 'select-pane -T "%%%"' "$scripts_dir/mode-action.sh" "$modes"
grep -Fq 'rename-session "%%%"' "$scripts_dir/mode-action.sh" "$modes"
grep -Fq 'send-keys -X search-forward "%%%"' "$scripts_dir/panel-action.sh"
grep -Fq 'send-keys -X search-backward "%%%"' "$scripts_dir/panel-action.sh"
if grep -Fq 'after-kill-window' "$tmux_config"; then
    printf 'tmux has no after-kill-window hook.\n' >&2
    exit 1
fi

grep -Fq 'bind-status.sh' "$tmux_config"
grep -Fq 'bg=#{@theme_surface_alt}#,bold]' "$status_mode"
grep -Fq 'range=user|tab-new' "$tmux_config"
grep -Fq 'menu-border-style "bg=#000000,fg=#47c2cc"' "$tmux_dir/theme.conf"
grep -Fq 'mode-panel.sh move' "$menu"
grep -Fq 'mode-panel.sh resize' "$menu"
grep -Fq 'move-left' "$scripts_dir/mode-panel.sh"
grep -Fq 'resize-right' "$scripts_dir/mode-panel.sh"
grep -Fq 'message-style "bg=#d94b6b,fg=#000000,fill=#d94b6b,bold"' "$tmux_dir/theme.conf"
grep -Fq 'message-command-style "bg=#000000,fg=#d94b6b,fill=#000000,bold"' "$tmux_dir/theme.conf"
if grep -Fq 'set-hook -g command-error' "$tmux_config"; then
    printf 'Custom command-error hook should use native tmux message styling.\n' >&2
    exit 1
fi
grep -Fq 'bind-key -T mode-locked MouseDown1Status' "$scripts_dir/bind-status.sh"
grep -Fq 'bind-key -T mode-locked MouseUp1Status' "$scripts_dir/bind-status.sh"
grep -Fq 'tab-new)' "$scripts_dir/status-action.sh"
grep -Fq 'prompt_command=' "$scripts_dir/rename-tab.sh"
grep -Fq ' -T $return_table' "$scripts_dir/rename-tab.sh"
grep -Fq 'rename-tab.sh "#{client_name}" mode-locked' "$modes"
grep -Fq 'rename-tab.sh #{client_name} mode-locked' "$scripts_dir/bind-status.sh"
grep -Fq "bind-key -T prefix ',' run-shell" "$modes"
grep -Fq 'return_table="${2:-root}"' "$scripts_dir/new-tab.sh"
grep -Fq 'mode-locked' "$scripts_dir/locked-status.sh"

if grep -Fq 'which-key-delay.sh' "$tmux_config" || grep -Fq 'switch-client -T which-root' "$tmux_config"; then
    printf 'Ctrl+B must use the native prefix and must not launch the F1 menu.
' >&2
    exit 1
fi

fake_dir=$(mktemp -d "${TMPDIR:-/tmp}/tmux-ui-test.XXXXXX")
trap 'rm -rf "$fake_dir"' EXIT HUP INT TERM
fake_tmux=$fake_dir/tmux
log=$fake_dir/tmux.log
cat > "$fake_tmux" <<'FAKE'
#!/bin/sh
set -eu
printf '%s\n' "$*" >> "$TMUX_TEST_LOG"
last=
for argument do
    last=$argument
done
case "$1" in
    list-clients)
        if [ "$last" = '#{client_name}' ]; then
            printf 'client\n'
        else
            printf 'client|%s|%s\n' \
                "${TMUX_TEST_CLIENT_PANE:-%7}" \
                "${TMUX_TEST_KEY_TABLE:-mode-scroll}"
        fi
        ;;
    new-window)
        printf '@5\n'
        ;;
    list-windows)
        printf '@1\n'
        ;;
    list-panes)
        if [ "${TMUX_TEST_FIRST_FLOATING:-0}" = 1 ]; then
            printf '%%3|1\n%%2|0\n'
        else
            printf '%%1|0\n%%2|0\n%%3|1\n'
        fi
        ;;
    list-commands)
        printf 'move-pane [-bdfhMv] [-D lines] [-l size] [-L columns] [-P position] [-R columns] [-s src-pane] [-t dst-pane] [-U lines] [-X x-position] [-Y y-position] [-z z-index]\n'
        ;;
    display-menu)
        if [ -n "${TMUX_FAIL_FIRST_MENU:-}" ] && [ ! -e "$TMUX_FAIL_FIRST_MENU" ]; then
            : > "$TMUX_FAIL_FIRST_MENU"
            printf 'test menu failure\n' >&2
            exit 1
        fi
        ;;
    display-message)
        case "$last" in
            *pane_id*pane_floating_flag*) printf '%%7|%s|%s|%s|%s|%s\n' \
                "${TMUX_TEST_FLOATING:-0}" \
                "${TMUX_TEST_AT_LEFT:-0}" \
                "${TMUX_TEST_AT_BOTTOM:-0}" \
                "${TMUX_TEST_AT_TOP:-0}" \
                "${TMUX_TEST_AT_RIGHT:-0}" ;;
            *pane_at_left*) printf '%s\n' "${TMUX_TEST_AT_LEFT:-0}" ;;
            *pane_at_bottom*) printf '%s\n' "${TMUX_TEST_AT_BOTTOM:-0}" ;;
            *pane_at_top*) printf '%s\n' "${TMUX_TEST_AT_TOP:-0}" ;;
            *pane_at_right*) printf '%s\n' "${TMUX_TEST_AT_RIGHT:-0}" ;;
            *session_name*) printf 'session\n' ;;
            *client_width*session_windows*) printf 'session|%s|3|10\n' "${TMUX_WIDTH:-80}" ;;
            *session_id*) printf 'session\n' ;;
            *session_windows*) printf '4\n' ;;
            *pane_current_path*) printf '%s\n' "${TMUX_TEST_PATH:-/tmp}" ;;
            *pane_id*pane_in_mode*) printf '%%7|0\n' ;;
            *pane_id*) printf '%%7\n' ;;
            *window_id*) printf '@5\n' ;;
            *window_index*) printf '4\n' ;;
            *window_name*) printf 'fish|custom\n' ;;
            *pane_current_command*) printf 'fish|custom\n' ;;
            *) printf 'client\n' ;;
        esac
        ;;
    show-options)
        case "$last" in
            @status-press-token) printf '%s\n' "${TMUX_TEST_PRESS_TOKEN:-0}" ;;
            @status-press-action) printf '%s\n' "${TMUX_TEST_PRESS_ACTION:-}" ;;
            @status-press-client) printf '%s\n' "${TMUX_TEST_PRESS_CLIENT:-}" ;;
            @status-press-id) printf '%s\n' "${TMUX_TEST_PRESS_ID:-}" ;;
            *) printf '1\n' ;;
        esac
        ;;
esac
FAKE
chmod 755 "$fake_tmux"

export TMUX_BIN=$fake_tmux
export TMUX_TEST_LOG=$log
export HOME=$fake_dir
mkdir -p "$HOME/.config/tmux/scripts"
cp "$scripts_dir"/*.sh "$HOME/.config/tmux/scripts/"

: > "$log"
"$HOME/.config/tmux/scripts/name-window.sh" @5
grep -Fq 'rename-window -t @5 Tab #4' "$log"

short_path="$("$HOME/.config/tmux/scripts/pwd.sh" "$HOME/Project Name/Sub Folder/file [1].txt")"
expected_path=$(printf '~')
expected_path="$expected_path/P/S/file [1].txt"
[ "$short_path" = "$expected_path" ] || {
    printf 'Unexpected shortened home path: %s\n' "$short_path" >&2
    exit 1
}
short_path="$("$HOME/.config/tmux/scripts/pwd.sh" '/tmp/with spaces/file * [1].txt')"
[ "$short_path" = '/t/w/file * [1].txt' ] || {
    printf 'Unexpected shortened absolute path: %s\n' "$short_path" >&2
    exit 1
}

: > "$log"
"$HOME/.config/tmux/scripts/pane-topbar.sh" @1
grep -Fq 'set-option -p -t %1 pane-border-status top' "$log"
grep -Fq 'set-option -p -t %2 pane-border-status top' "$log"
grep -Fq 'set-option -p -t %3 pane-border-status off' "$log"

: > "$log"
TMUX_TEST_FIRST_FLOATING=1 "$HOME/.config/tmux/scripts/pane-topbar.sh" @1
grep -Fq 'set-option -p -t %3 pane-border-status off' "$log"
grep -Fq 'set-option -p -t %2 pane-border-status top' "$log"

TMUX_WIDTH=51 "$HOME/.config/tmux/scripts/tab-page.sh" next client
grep -Fq 'set-option -t session @tab-page-size 3' "$log"
grep -Fq 'set-option -t session @tab-offset 2' "$log"
grep -Fq 'set-option -t session @tab-max-offset 8' "$log"
grep -Fq 'refresh-client -S -t client' "$log"

: > "$log"
TMUX_WIDTH=43 "$HOME/.config/tmux/scripts/tab-page.sh" sync client
grep -Fq 'set-option -t session @tab-page-size 2' "$log"

: > "$log"
TMUX_WIDTH=51 "$HOME/.config/tmux/scripts/tab-page.sh" sync-session session
grep -Fq 'list-clients -t session -F #{client_name}' "$log"
grep -Fq 'set-option -t session @tab-page-size 3' "$log"

: > "$log"
TMUX_WIDTH=51 TMUX_TEST_PATH='/tmp/path|with spaces' "$HOME/.config/tmux/scripts/new-tab.sh" client
grep -Fq 'new-window -d -a -P -F #{window_id} -n Tab #5 -c /tmp/path|with spaces -t session:4' "$log"
grep -Fq 'select-window -t @5' "$log"
grep -Fq 'switch-client -c client -T root' "$log"
grep -Fq 'set-option -t session @tab-page-size 3' "$log"
grep -Fq 'set-option -t session @tab-offset 2' "$log"

: > "$log"
TMUX_TEST_FLOATING=1 "$HOME/.config/tmux/scripts/move-pane.sh" left 1 client
grep -Fq 'move-pane -L 1 -t %7' "$log"

: > "$log"
TMUX_TEST_FLOATING=0 "$HOME/.config/tmux/scripts/move-pane.sh" right 1 client
grep -Fq 'swap-pane -s %7 -t {right-of}' "$log"

: > "$log"
TMUX_TEST_AT_BOTTOM=1 "$HOME/.config/tmux/scripts/move-pane.sh" down 1 client
if grep -Fq 'swap-pane' "$log"; then
    printf 'Moving toward the window edge should be a no-op.\n' >&2
    exit 1
fi

: > "$log"
TMUX_TEST_AT_LEFT=1 "$HOME/.config/tmux/scripts/panel-action.sh" resize-left client resize
if grep -Fq 'resize-pane' "$log"; then
    printf 'Resizing toward the window edge should be a no-op.\n' >&2
    exit 1
fi

: > "$log"
TMUX_TEST_AT_RIGHT=1 "$HOME/.config/tmux/scripts/panel-action.sh" shrink-right client resize
if ! grep -Fq 'resize-pane -R -1 -t %7' "$log"; then
    printf 'Expected the shrink-right action to resize pane %s. tmux log:\\n' '%7' >&2
    cat "$log" >&2
    exit 1
fi


: > "$log"
"$HOME/.config/tmux/scripts/mode-panel.sh" pane client
grep -Fq 'Focus left [h/←]' "$log"
grep -Fq 'Split pane right [m]' "$log"
grep -Fq 'Floating pane [,]' "$log"

: > "$log"
"$HOME/.config/tmux/scripts/panel-action.sh" floating client pane
grep -Fq 'new-pane -c /tmp -t %7' "$log"
grep -Fq 'switch-client -c client -T mode-pane' "$log"

: > "$log"
"$HOME/.config/tmux/scripts/panel-action.sh" choose-session client session
grep -Fq 'choose-tree -Zs -t %7' "$log"

: > "$log"
"$HOME/.config/tmux/scripts/panel-action.sh" rename-pane client rename-pane
grep -Fq 'command-prompt -t client -p Rename pane: select-pane -T "%%%" \; switch-client -T root' "$log"

: > "$log"
"$HOME/.config/tmux/scripts/panel-action.sh" rename-session client rename-session
grep -Fq 'command-prompt -t client -p Rename session: rename-session "%%%" \; switch-client -T root' "$log"

: > "$log"
"$HOME/.config/tmux/scripts/panel-action.sh" search-forward client search
grep -Fq 'command-prompt -t client -T search -p Search forward: send-keys -X search-forward "%%%"' "$log"
if grep -Fq 'display-menu' "$log"; then
    printf 'Search prompt must not be covered by the search menu.\n' >&2
    exit 1
fi

: > "$log"
"$HOME/.config/tmux/scripts/panel-action.sh" search-backward client search
grep -Fq 'command-prompt -t client -T search -p Search backward: send-keys -X search-backward "%%%"' "$log"
if grep -Fq 'display-menu' "$log"; then
    printf 'Search prompt must not be covered by the search menu.\n' >&2
    exit 1
fi

: > "$log"
"$HOME/.config/tmux/scripts/panel-action.sh" split-right client pane
grep -Fq 'split-window -h -t %7' "$log"
grep -Fq 'switch-client -c client -T mode-pane' "$log"

: > "$log"
"$HOME/.config/tmux/scripts/mode-panel.sh" move client
grep -Fq 'switch-client -c client -T mode-move' "$log"
grep -Fq 'display-menu -c client -M -x R -y S -T MOVE PANE' "$log"
grep -Fq 'set-option -g menu-style "bg=#1a1a1a,fg=#ffffff"' "$tmux_dir/theme.conf"
grep -Fq 'set-option -g menu-selected-style "bg=#47c2cc,fg=#000000,bold"' "$tmux_dir/theme.conf"

: > "$log"
"$HOME/.config/tmux/scripts/menu-action.sh" next client
grep -Fq 'next-window -t session' "$log"
grep -Fq 'switch-client -c client -T root' "$log"

: > "$log"
"$HOME/.config/tmux/scripts/locked-status.sh" tab-new client
grep -Fq 'switch-client -c client -T mode-locked' "$log"

: > "$log"
"$HOME/.config/tmux/scripts/rename-tab.sh" client mode-locked
grep -Fq 'switch-client -c client -T mode-rename-tab' "$log"
grep -Fq 'switch-client -c "client" -T mode-locked' "$log"
grep -Fq 'rename-window -t "@5" "%%%"' "$log"
grep -Fq 'command-prompt -t client -p Rename tab:' "$log"
grep -Fq 'rename-window -t "@5" "%%%" ; switch-client -c "client" -T mode-locked' "$log"

: > "$log"
"$HOME/.config/tmux/scripts/mode-action.sh" resize client
grep -Fq 'switch-client -c client -T mode-resize' "$log"

: > "$log"
TMUX_TEST_KEY_TABLE=mode-search "$HOME/.config/tmux/scripts/mode-action.sh" pane-mode-changed %7 0
grep -Fq 'list-clients -F #{client_name}|#{pane_id}|#{client_key_table}' "$log"
grep -Fq 'switch-client -c client -T root' "$log"

: > "$log"
TMUX_TEST_KEY_TABLE=mode-scroll TMUX_TEST_CLIENT_PANE=%8 "$HOME/.config/tmux/scripts/mode-action.sh" pane-mode-changed %7 0
if grep -Fq 'switch-client -c client -T root' "$log"; then
    printf 'A different pane must not reset this client key table.\n' >&2
    exit 1
fi

: > "$log"
TMUX_TEST_KEY_TABLE=mode-scroll "$HOME/.config/tmux/scripts/mode-action.sh" pane-mode-changed %7 1
if grep -Fq 'switch-client -c client -T root' "$log"; then
    printf 'Entering copy mode must not reset the client key table.\n' >&2
    exit 1
fi

: > "$log"
"$HOME/.config/tmux/scripts/mode-action.sh" rename-tab client
grep -Fq 'switch-client -c client -T mode-rename-tab' "$log"
grep -Fq 'rename-window -t "@5" "%%%"' "$log"
grep -Fq 'command-prompt -t client -p Rename tab:' "$log"
grep -Fq 'rename-window -t "@5" "%%%" ; switch-client -c "client" -T root' "$log"

: > "$log"
"$HOME/.config/tmux/scripts/status-action.sh" mode client
grep -Fq 'switch-client -c client -T root' "$log"

: > "$log"
"$HOME/.config/tmux/scripts/mode-menu.sh" modes client
grep -Fq 'display-menu -c client -M -x R -y S' "$log"
grep -Fq 'Rename Session' "$log"
grep -Fq 'Keybinds' "$log"

: > "$log"
"$HOME/.config/tmux/scripts/mode-menu.sh" keybinds client
grep -Fq 'TMUX KEYBINDS' "$log"
grep -Fq 'New tab  [C-b c]' "$log"
grep -Fq 'Modes' "$log"

: > "$log"
"$HOME/.config/tmux/scripts/mode-panel.sh" scroll client
grep -Fq 'copy-mode -t %7' "$log"
grep -Fq 'switch-client -c client -T mode-scroll' "$log"
grep -Fq 'display-menu -c client -M -x R -y S -T SCROLLBACK' "$log"

: > "$log"
"$HOME/.config/tmux/scripts/notify.sh" show client 'Command select-window: too many arguments'
grep -Fq 'set-option -t session @tmux-notice-message Command select-window: too many arguments' "$log"
grep -Fq 'display-menu -c client -M -x R -y 0' "$log"
grep -Fq 'Copy to clipboard' "$log"
grep -Fq '× Close' "$log"

: > "$log"
"$HOME/.config/tmux/scripts/notify.sh" copy client
grep -Fq 'set-buffer -w -t client -b tmux-notice-error' "$log"

: > "$log"
TMUX_FAIL_FIRST_MENU="$fake_dir/menu-failed" "$HOME/.config/tmux/scripts/status-action.sh" menu client
grep -Fq 'set-option -t session @tmux-notice-message test menu failure' "$log"
grep -Fq 'display-menu -c client -M -x R -y 0' "$log"

: > "$log"
"$HOME/.config/tmux/scripts/status-action.sh" clear client
grep -Fq 'set-option -u -q -t session @status-pressed' "$log"
grep -Fq 'set-option -u -q -t session @status-pressed-action' "$log"
grep -Fq 'refresh-client -S -t client' "$log"

: > "$log"
TMUX_TEST_PRESS_TOKEN=7 TMUX_STATUS_PRESS_TIMEOUT=0 \
    "$HOME/.config/tmux/scripts/status-action.sh" expire session client 7
grep -Fq 'show-options -qv -t session @status-press-token' "$log"
grep -Fq 'set-option -u -q -t session @status-pressed' "$log"
grep -Fq 'refresh-client -S -t client' "$log"

: > "$log"
TMUX_TEST_PRESS_TOKEN=8 TMUX_STATUS_PRESS_TIMEOUT=0 \
    "$HOME/.config/tmux/scripts/status-action.sh" expire session client 7
if grep -Fq 'set-option -u -q -t session @status-pressed' "$log"; then
    printf 'An old press timeout must not clear a newer press.\n' >&2
    exit 1
fi

: > "$log"
"$HOME/.config/tmux/scripts/status-action.sh" click client window @1 window:@1
grep -Fq 'select-window -t @1' "$log"

: > "$log"
"$HOME/.config/tmux/scripts/status-action.sh" click client menu @5 menu
grep -Fq 'display-menu -c client -M -x R -y S' "$log"

: > "$log"
TMUX_WIDTH=51 "$HOME/.config/tmux/scripts/status-action.sh" click client tab-next @5 tab-next
grep -Fq 'set-option -t session @tab-offset' "$log"

: > "$log"
"$HOME/.config/tmux/scripts/status-action.sh" click client tab-next @5 tab-prev
if grep -Fq 'set-option -t session @tab-offset' "$log"; then
    printf 'A status control must not activate when released over a different range.\n' >&2
    exit 1
fi

printf 'tmux UI tests passed.\n'
