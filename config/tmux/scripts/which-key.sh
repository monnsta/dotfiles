#!/bin/sh
set -u

tmux_bin="${TMUX_BIN:-tmux}"
registry="$HOME/.config/tmux/scripts/keybinds.conf"

target="${1:-}"
pane_id="${2:-}"
session_name="${3:-}"
win_idx="${4:-}"
pane_idx="${5:-}"
pane_path="${6:-$HOME}"
client_width="${7:-80}"
client_height="${8:-24}"
view="${9:-root}"

window_target="${session_name}:${win_idx}"
scroll=0

if [ ! -f "$registry" ]; then
	printf 'which-key: registry not found: %s\n' "$registry" >&2
	exit 1
fi

render_items() {
	awk -F '|' -v view="$1" '
		NF >= 5 && $1 == view {
			printf "%s\t%s\t%s\t%s\n", $2, $3, $4, $5
		}
	' "$registry"
}

calculate_width() {
	awk -F '|' -v view="$1" '
		NF >= 5 && $1 !~ /^#/ && (view == "all" || $1 == view) {
			width = length($2) + length($3) + length($4) + 12
			if (width > max)
				max = width
		}
		END {
			if (max < 40)
				max = 40
			print max
		}
	' "$registry"
}

calculate_height() {
	max_height="$2"
	count="$(awk -F '|' -v view="$1" '
		NF >= 5 && $1 !~ /^#/ {
			if (view == "max") {
				counts[$1]++
				if (counts[$1] > max)
					max = counts[$1]
			} else if ($1 == view) {
				count++
			}
		}
		END {
			if (view == "max")
				print max + 0
			else
				print count + 0
		}
	' "$registry")"

	height=$((count + 2))
	limit=$((max_height - 2))
	[ "$limit" -lt 5 ] && limit=5
	[ "$height" -gt "$limit" ] && height="$limit"
	[ "$height" -lt 5 ] && height=5
	printf '%s\n' "$height"
}

if [ "${1:-}" = "--width" ]; then
	calculate_width "${2:-all}"
	exit 0
fi

if [ "${1:-}" = "--height" ]; then
	calculate_height "${2:-max}" "${3:-24}"
	exit 0
fi

orig_stty="$(stty -g 2>/dev/null || true)"

cleanup() {
    printf '\033[?25h'
    [ -n "$orig_stty" ] && stty "$orig_stty" 2>/dev/null || true
}

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP

set_raw_mode() {
	stty -echo -icanon min 1 time 0 2>/dev/null || true
}

read_key() {
	esc="$(printf '\033')"
	key="$(dd bs=1 count=1 2>/dev/null)" || return 1
	[ -z "$key" ] && return 1

	if [ "$key" = "$esc" ]; then
		stty -echo -icanon min 0 time 1 2>/dev/null || true
		sequence="$(dd bs=1 count=2 2>/dev/null || true)"
		set_raw_mode
		printf '%s%s' "$key" "$sequence"
	else
		printf '%s' "$key"
	fi
}

get_view_label() {
	awk -F '|' -v wanted="@$1" '$1 == "root" && $5 == wanted { print $4; exit }' "$registry"
}

get_action() {
	found="$(awk -F '|' -v view="$1" -v key="$2" '
		$1 == view && $2 == key {
			print $5
			exit
		}
	' "$registry")"

	if [ -n "$found" ]; then
		printf '%s\n' "$found"
		return 0
	fi

	if [ "$1" = root ]; then
		result="$(awk -F '|' -v key="$2" '
			$1 != "root" && $2 == key {
				if (found == "")
					found = $5
				else if (found != $5)
					ambiguous = 1
			}
			END {
				if (found != "" && !ambiguous)
					print found
			}
		' "$registry")"

		printf '%s\n' "$result"
	fi
}

show_menu() {
    printf '\033[?25l'

    terminal_size="$(stty size 2>/dev/null || printf '24 80')"
	set -- $terminal_size
	rows="${1:-24}"
	cols="${2:-80}"

	available=$((rows - 2))
	[ "$available" -lt 1 ] && available=1

	rendered="$(render_items "$view" | awk -F '\t' -v width="$cols" '
		BEGIN {
			blue = "\033[38;2;122;162;247m"
			muted = "\033[2;38;2;145;150;165m"
			normal = "\033[38;2;205;214;244m"
			folder = "\033[38;2;187;154;247m"
			reset = "\033[0m"
		}
		{
			key = $1
			icon = $2
			label = $3
			action = $4
			is_folder = (action ~ /^@/)

			prefix_plain = "  " key "  ➜  " icon " "
			if (is_folder)
				prefix_plain = prefix_plain "+ "

			room = width - length(prefix_plain) - 1
			if (room < 0)
				room = 0
			label = substr(label, 1, room)

			if (is_folder) {
				printf "  %s%s%s  %s➜%s  %s%s%s %s+ %s%s\n", blue, key, reset, muted, reset, muted, icon, reset, folder, label, reset
			} else {
				printf "  %s%s%s  %s➜%s  %s%s%s %s%s%s\n", blue, key, reset, muted, reset, muted, icon, reset, normal, label, reset
			}
		}
	' )"

	if [ -n "$rendered" ]; then
		total_lines="$(printf '%s\n' "$rendered" | awk 'END { print NR }')"
	else
		total_lines=0
	fi

	max_scroll=$((total_lines - available))
	[ "$max_scroll" -lt 0 ] && max_scroll=0
	[ "$scroll" -gt "$max_scroll" ] && scroll="$max_scroll"
	[ "$scroll" -lt 0 ] && scroll=0

	if [ "$view" = root ]; then
		heading=' 󱁐  root'
	else
		view_label="$(get_view_label "$view")"
		heading=" 󱁐  root / $view_label"
	fi

	printf '\033[H\033[2J'
	printf '\033[1;38;2;205;214;244m%s\033[0m\n' "$heading"

	if [ -n "$rendered" ]; then
		visible="$(printf '%s\n' "$rendered" | sed -n "$((scroll + 1)),$((scroll + available))p")"
		printf '%s\n' "$visible"
		visible_lines="$(printf '%s\n' "$visible" | awk 'END { print NR }')"
	else
		visible_lines=0
	fi

	while [ "$visible_lines" -lt "$available" ]; do
		printf '\n'
		visible_lines=$((visible_lines + 1))
	done

	blue='\033[38;2;122;162;247m'
	muted='\033[2;38;2;145;150;165m'
	reset='\033[0m'
	printf ' %bq%b  %bclose%b  %b󱊷%b %bback%b  %b󰘴D/󰘴U%b %bscroll%b' \
		"$blue" "$reset" "$muted" "$reset" \
		"$blue" "$reset" "$muted" "$reset" \
		"$blue" "$reset" "$muted" "$reset"
}

shell_quote() {
	printf "'"
	printf '%s' "$1" | sed "s/'/'\\\\''/g"
	printf "'"
}

run_action() {
	"$HOME/.config/tmux/scripts/which-key-exec.sh" \
		"$1" "$pane_id" "$session_name" "$win_idx" "$pane_idx" "$pane_path"
}

show_error() {
	printf '\033[H\033[2J'
	printf '\033[1;38;2;247;118;142mAction failed.\033[0m\n\n'
	printf 'View: %s\n' "$view"
	printf 'Key: %s\n\n' "$1"
	printf '\033[2mPress any key to return.\033[0m'
	read_key >/dev/null || true
}

set_raw_mode
page_up="$(printf '\025')"
page_down="$(printf '\004')"
esc="$(printf '\033')"

while :; do
	show_menu
	key="$(read_key)" || exit 0

	case "$key" in
		"$esc")
			if [ "$view" = root ]; then
				exit 0
			fi
			view=root
			scroll=0
			continue
			;;

		q)
			exit 0
			;;

		"$page_up"|"${esc}[A"|"${esc}OA")
			scroll=$((scroll - 10))
			[ "$scroll" -lt 0 ] && scroll=0
			continue
			;;

		"$page_down"|"${esc}[B"|"${esc}OB")
			scroll=$((scroll + 10))
			continue
			;;
	esac

	action="$(get_action "$view" "$key")"
	if [ -z "$action" ]; then
		show_error "$key"
		continue
	fi

	case "$action" in
		@*)
			view="${action#@}"
			scroll=0
			continue
			;;
	esac

	if run_action "$action"; then
		case "$action" in
			resize-left|resize-down|resize-up|resize-right)
				continue
				;;
		esac
		exit 0
	fi
	show_error "$key"
done
