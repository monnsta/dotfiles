#!/bin/sh
set -eu

scripts_dir="$HOME/.config/tmux/scripts"
registry="$scripts_dir/keybinds.conf"
output="${XDG_CACHE_HOME:-$HOME/.cache}/tmux/keybinds.generated.conf"

mkdir -p "${output%/*}"

[ -f "$registry" ] || {
    printf 'which-key: registry not found: %s\n' "$registry" >&2
    exit 1
}

awk \
    -F '|' \
    -v exec="$scripts_dir/which-key-exec.sh" \
    -v delay="$scripts_dir/which-key-delay.sh" '
    function quote(value) {
        gsub(/\\/, "\\\\\\\\", value)
        gsub(/"/, "\\\"", value)
        return "\"" value "\""
    }

    function emit(table, key, action, command) {
        if (action ~ /^@/) {
            group = substr(action, 2)
            next_table = "which-" group

            command = "switch-client -T " next_table \
                " \\; run-shell -b " \
                quote(delay " \"#{client_tty}\" \"#{pane_id}\" " next_table)

            printf "bind-key -T %s %s %s\n", \
                table, quote(key), command
        } else {
            command = "run-shell -b " \
                quote(exec " " action " \"#{pane_id}\"")

            printf "bind-key -T %s %s %s\n", \
                table, quote(key), command
        }
    }

    NF >= 5 && $1 !~ /^#/ {
        group = $1
        key = $2
        action = $5

        count++

        groups[count] = group
        keys[count] = key
        actions[count] = action

        if (group == "root") {
            root_keys[key] = 1
        } else {
            alias_actions[key SUBSEP action] = 1
            alias_keys[key] = 1
        }
    }

    END {
        for (i = 1; i <= count; i++) {
            emit("which-" groups[i], keys[i], actions[i])
        }

        for (key in alias_keys) {
            if (root_keys[key])
                continue

            found = ""
            ambiguous = 0

            for (i = 1; i <= count; i++) {
                if (groups[i] == "root" || keys[i] != key)
                    continue

                if (found == "")
                    found = actions[i]
                else if (found != actions[i])
                    ambiguous = 1
            }

            if (found != "" && !ambiguous)
                emit("which-root", key, found)
        }
    }
' "$registry" > "$output"

printf '%s\n' "$output"
