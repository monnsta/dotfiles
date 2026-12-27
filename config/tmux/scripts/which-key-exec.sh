#!/bin/sh
set -eu

tmux_bin="${TMUX_BIN:-tmux}"

action="${1:?Missing action}"
pane_id="${2:-}"
session_name="${3:-}"
win_idx="${4:-}"
pane_idx="${5:-}"
pane_path="${6:-$HOME}"

if [ -n "$pane_id" ] && {
    [ -z "$session_name" ] ||
    [ -z "$win_idx" ] ||
    [ -z "$pane_idx" ] ||
    [ -z "$pane_path" ]
}; then
    context="$("$tmux_bin" display-message -p -t "$pane_id" \
        '#{session_name}|#{window_index}|#{pane_index}|#{pane_current_path}')"

    IFS='|' read -r detected_session detected_win detected_pane detected_path <<EOF
$context
EOF

    session_name="${session_name:-$detected_session}"
    win_idx="${win_idx:-$detected_win}"
    pane_idx="${pane_idx:-$detected_pane}"
    pane_path="${pane_path:-$detected_path}"
fi

window_target="${session_name}:${win_idx}"
pane_target="${window_target}.${pane_idx}"

run_tmux() {
    "$tmux_bin" "$@"
}

case "$action" in
	new-window)
		run_tmux new-window -a -c "$pane_path" -t "$window_target"
		;;

    split-vertical)
        run_tmux split-window -v -c "$pane_path" -t "$pane_target"
        ;;

    split-horizontal)
        run_tmux split-window -h -c "$pane_path" -t "$pane_target"
        ;;

    next-window)
        run_tmux next-window -t "$session_name"
        ;;

    previous-window)
        run_tmux previous-window -t "$session_name"
        ;;

    left)
        run_tmux select-pane -L -t "$pane_target"
        ;;

    down)
        run_tmux select-pane -D -t "$pane_target"
        ;;

    up)
        run_tmux select-pane -U -t "$pane_target"
        ;;

    right)
        run_tmux select-pane -R -t "$pane_target"
        ;;

    resize-left)
        run_tmux resize-pane -L 5 -t "$pane_target"
        ;;

    resize-down)
        run_tmux resize-pane -D 5 -t "$pane_target"
        ;;

    resize-up)
        run_tmux resize-pane -U 5 -t "$pane_target"
        ;;

    resize-right)
        run_tmux resize-pane -R 5 -t "$pane_target"
        ;;

    sync)
        current="$(run_tmux show-options -wqv -t "$window_target" synchronize-panes)"

        if [ "$current" = "on" ]; then
            run_tmux set-option -w -t "$window_target" synchronize-panes off
        else
            run_tmux set-option -w -t "$window_target" synchronize-panes on
        fi
        ;;

    pipe)
        run_tmux pipe-pane -t "$pane_target"
        ;;

    remain)
        current="$(run_tmux show-options -wqv -t "$window_target" remain-on-exit)"

        if [ "$current" = "on" ]; then
            run_tmux set-option -w -t "$window_target" remain-on-exit off
        else
            run_tmux set-option -w -t "$window_target" remain-on-exit on
        fi
        ;;

    respawn)
        run_tmux respawn-pane -k -t "$pane_target"
        ;;

    detach)
        run_tmux detach-client -t "$session_name"
        ;;

    scratch)
        run_tmux new-window -a -n scratch -c "$pane_path" -t "$session_name"
        ;;

    reload)
        run_tmux source-file "${TMUX_CONFIG:-$HOME/.config/tmux/tmux.conf}"
        ;;

    kill-session)
        run_tmux confirm-before -t "$session_name" kill-session
        ;;

    copy-mode)
        run_tmux copy-mode -t "$pane_target"
        ;;

    command-prompt)
        run_tmux command-prompt -t "$pane_target"
        ;;

    *)
        printf 'Unknown tmux action: %s\n' "$action" >&2
        exit 1
        ;;
esac
