if status is-interactive
	set -q __termux_done_min_cmd_duration; or set -g __termux_done_min_cmd_duration 60000
	set -q __termux_done_exclude; or set -g __termux_done_exclude '^git (?!push|pull|fetch)'

	function __termux_done_started --on-event fish_preexec
		set -g __termux_done_initial_command $argv[1]
	end

	function __termux_done_finished --on-event fish_postexec
		set -l exit_status $status
		set -l duration $CMD_DURATION

		if test "$duration" -lt "$__termux_done_min_cmd_duration"
			return
		end

		for pattern in $__termux_done_exclude
			if string match -qr -- "$pattern" "$argv[1]"
				return
			end
		end

		set -l elapsed (math --scale=0 "$duration / 1000")
		set -l seconds (math "$elapsed % 60")
		set -l minutes (math --scale=0 "$elapsed / 60 % 60")
		set -l hours (math --scale=0 "$elapsed / 3600")

		set -l parts

		if test "$hours" -gt 0
			set -a parts "$hours"h
		end
		if test "$minutes" -gt 0
			set -a parts "$minutes"m
		end
		if test "$seconds" -gt 0
			set -a parts "$seconds"s
		end

		set -l humanized_duration (string join ' ' $parts)
		set -l title "Finished in $humanized_duration"

		if test "$exit_status" -ne 0
			set title "Failed ($exit_status) after $humanized_duration"
		end

		set -l directory (string replace --regex "^$HOME" '~' (pwd))
		set -l command (string sub --length 240 -- "$argv[1]")
		set -l message "$directory/ $command"

		termux-notification \
			--title "$title" \
			--content "$message" \
			--priority default \
			--alert-once
	end
end
