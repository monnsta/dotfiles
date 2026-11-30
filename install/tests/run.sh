#!/bin/sh
set -u

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
install_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
repo_root=$(CDPATH= cd -- "$install_root/.." && pwd -P)
registry=${DOTFILES_TEST_REGISTRY:-$script_dir/suites.tsv}
selected_test=all
quiet=0
verbose=${DOTFILES_TEST_VERBOSE:-0}
while [ "$#" -gt 0 ]; do
	case "$1" in
		--quiet|-q) quiet=1 ;;
		--verbose|-v) verbose=1 ;;
		--help|-h)
			printf 'Usage: dotfiles test [--quiet|-q] [--verbose|-v] [SUITE[.CASE]]\n'
			exit 0
			;;
		-*) printf 'Unknown test option: %s\n' "$1" >&2; exit 2 ;;
		*)
			[ "$selected_test" = all ] || { printf 'Only one suite or case may be selected.\n' >&2; exit 2; }
			selected_test=$1
			;;
	esac
	shift
done
skip_suites=${DOTFILES_TEST_SKIP:-}
passed=0
failed=0
skipped=0
total=0
keep_logs=0
failed_cases=
skipped_cases=

case "$selected_test" in
	-h|--help|help)
		printf 'Usage: dotfiles test [SUITE[.CASE]]\n\nAvailable suites:\n'
		awk -F '\t' 'NF >= 4 && $1 !~ /^#/ && !seen[$1]++ { printf "  %-12s %s\n", $1, $4 }' "$registry"
		exit 0
		;;
esac

if [ -n "${TEST_LOG_DIR:-}" ]; then
	log_dir=$TEST_LOG_DIR
	mkdir -p "$log_dir" || exit 1
	keep_logs=1
else
	log_dir=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-tests.XXXXXX") || exit 1
fi
: > "$log_dir/failures.tsv"

cleanup() {
	if [ "$keep_logs" -eq 0 ]; then
		rm -rf "$log_dir"
	fi
}
trap cleanup EXIT HUP INT TERM

is_skipped() {
	case " $skip_suites " in
		*" $1 "*) return 0 ;;
	esac
	return 1
}

print_case() {
	case_id=$1
	status_text=$2
	status_color=$3
	if [ "$quiet" -eq 1 ]; then
		printf '%s·%s' "$status_color" "$color_reset"
	else
		if [ "$UI_WIDTH" -lt 48 ]; then
			printf '  %s%s%s\n    %s%s%s\n' "$color_cyan" "$case_id" "$color_reset" "$status_color" "$status_text" "$color_reset"
		else
			printf '  %s%-28s%s %s%s%s\n' "$color_cyan" "$case_id" "$color_reset" "$status_color" "$status_text" "$color_reset"
		fi
	fi
}

print_failure_log() {
	log_file=$1
	tail -n 60 "$log_file" | awk \
		-v width="$UI_WIDTH" \
		-v command_color="$color_blue" \
		-v variable_color="$color_cyan" \
		-v string_color="$color_green" \
		-v option_color="$color_yellow" \
		-v path_color="$color_magenta" \
		-v operator_color="$color_red" \
		-v keyword_color="$color_purple" \
		-v number_color="$color_yellow" \
		-v reset="$color_reset" '
	function paint_value(value) {
		if (value == "") {
			return
		}
		if (value ~ /^\/|^\.\.?\/|^~\//) {
			printf "%s%s%s", path_color, value, reset
		} else if (value ~ /^[0-9]+$/) {
			printf "%s%s%s", number_color, value, reset
		} else {
			printf "%s%s%s", string_color, value, reset
		}
	}
	function paint_trace_token(token,    first, eq, key, value, path_token) {
		if (path_open) {
			printf "%s%s%s", path_color, token, reset
			if (!segment_continues) {
				path_open = 0
			}
			return
		}
		path_token = token
		if (substr(path_token, 1, 1) == "`") {
			path_token = substr(path_token, 2)
		}
		if (substr(path_token, 1, 1) == "/" || substr(path_token, 1, 2) == "./" || substr(path_token, 1, 3) == "../" || substr(path_token, 1, 2) == "~/") {
			printf "%s%s%s", path_color, token, reset
			path_open = segment_continues
			return
		}
		if (quote_open) {
			printf "%s%s%s", string_color, token, reset
			if (index(token, quote_char)) {
				quote_open = 0
			}
			return
		}

		first = substr(token, 1, 1)
		if (first == sq || first == dq) {
			quote_char = first
			printf "%s%s%s", string_color, token, reset
			if (index(substr(token, 2), quote_char) == 0) {
				quote_open = 1
			}
			return
		}

		if (token ~ /^[[:alpha:]_][[:alnum:]_]*=/) {
			eq = index(token, "=")
			key = substr(token, 1, eq - 1)
			value = substr(token, eq + 1)
			printf "%s%s%s%s=%s", variable_color, key, reset, operator_color, reset
			paint_value(value)
			return
		}

		if (token == "|" || token == "||" || token == "&&" ||
			token == ";" || token == ">" || token == ">>" ||
			token == "<" || token == "2>&1" || token == "=") {
			printf "%s%s%s", operator_color, token, reset
			return
		}

		if (token ~ /^(if|then|else|elif|fi|for|while|do|done|case|esac|in|function|return|exit)$/) {
			printf "%s%s%s", keyword_color, token, reset
			return
		}

		if (!command_seen) {
			command_seen = 1
			printf "%s%s%s", command_color, token, reset
			return
		}

		if (token ~ /^--?[[:alnum:]][[:alnum:]_-]*/) {
			printf "%s%s%s", option_color, token, reset
		} else if (token ~ /^\$[[:alnum:]_{]/) {
			printf "%s%s%s", variable_color, token, reset
		} else if (token ~ /^\/|^\.\.?\/|^~\// || token ~ /\/[^/]/) {
			printf "%s%s%s", path_color, token, reset
		} else if (token ~ /[\[\]\^*]/ || token ~ /^[0-9]+$/) {
			printf "%s%s%s", number_color, token, reset
		} else {
			printf "%s", token
		}
	}
	function paint_embedded_token(token,    eq, key, value) {
		if (regex_open) {
			printf "%s%s%s", path_color, token, reset
			if (index(token, "/")) {
				regex_open = 0
			}
			return
		}
		if (substr(token, 1, 1) == "/") {
			printf "%s%s%s", path_color, token, reset
			if (index(substr(token, 2), "/") == 0) {
				regex_open = 1
			}
			return
		}
		if (substr(token, 1, 1) == dq || substr(token, 1, 1) == sq) {
			printf "%s%s%s", string_color, token, reset
			return
		}
		if (token ~ /^(BEGIN|END|if|else|while|for|in|next|exit|print|printf|length|match|sub|split)$/) {
			printf "%s%s%s", command_color, token, reset
			return
		}
		if (token ~ /^[[:alpha:]_][[:alnum:]_]*=/) {
			eq = index(token, "=")
			key = substr(token, 1, eq - 1)
			value = substr(token, eq + 1)
			printf "%s%s%s%s=%s", variable_color, key, reset, operator_color, reset
			paint_value(value)
			return
		}
		if (token ~ /^\$/) {
			printf "%s%s%s", variable_color, token, reset
		} else if (token ~ /^[{}()[\],;=<>!]+$/) {
			printf "%s%s%s", operator_color, token, reset
		} else if (token ~ /^[0-9]+$/) {
			printf "%s%s%s", number_color, token, reset
		} else {
			printf "%s", token
		}
	}
	function print_segment(segment, mode,    count, tokens, i) {
		if (mode == "plain" || mode == "error") {
			if (mode == "error") {
				printf "%s%s%s\n", operator_color, segment, reset
			} else {
				printf "%s\n", segment
			}
			return
		}

		count = split(segment, tokens, /[[:space:]]+/)
		for (i = 1; i <= count; i++) {
			if (i > 1) {
				printf " "
			}
			if (mode == "trace") {
				paint_trace_token(tokens[i])
			} else {
				paint_embedded_token(tokens[i])
			}
		}
		printf "%s\n", reset
	}
	function wrap_and_print(line, mode,    break_at, i, segment) {
		if (mode == "plain" && tolower(line) ~ /(error|failed|not found|assertion|unterminated|syntax)/) {
			mode = "error"
		}
		while (length(line) > width) {
			break_at = 0
			for (i = width; i > 0; i--) {
				if (substr(line, i, 1) == " " || substr(line, i, 1) == "\t") {
					break_at = i
					break
				}
			}
			if (break_at) {
				segment = substr(line, 1, break_at - 1)
				line = substr(line, break_at + 1)
				segment_continues = 0
			} else {
				segment = substr(line, 1, width)
				line = substr(line, width + 1)
				segment_continues = 1
			}
			sub(/^[[:space:]]+/, "", line)
			print_segment(segment, mode)
		}
		segment_continues = 0
		print_segment(line, mode)
	}
	BEGIN {
		sq = sprintf("%c", 39)
		dq = sprintf("%c", 34)
		if (width < 20) {
			width = 20
		}
	}
	{
		line = $0
		if (line ~ /^([+][[:space:]]*)+/) {
			sub(/^([+][[:space:]]*)+/, "", line)
			command_seen = 0
			regex_open = 0
			wrap_and_print(line, "trace")
			next
		}

		if (quote_open) {
			first = match(line, /[^[:space:]]/)
			if (first && substr(line, first, 1) == sq) {
				line = substr(line, 1, first - 1) substr(line, first + 1)
				quote_open = 0
				wrap_and_print(line, "trace")
			} else {
				wrap_and_print(line, "embedded")
			}
			next
		}

		wrap_and_print(line, "plain")
	}
' 
}

run_case() {
	test_id=$1
	suite=$2
	test_script=$3
	log_file=$log_dir/$test_id.log
	started=$(date +%s)
	total=$((total + 1))

	if is_skipped "$suite"; then
		skipped=$((skipped + 1))
		skipped_cases="$skipped_cases $test_id"
		print_case "$test_id" "SKIP" "$color_yellow"
		if [ "$quiet" -eq 0 ]; then
			printf '    Reason: suite excluded by DOTFILES_TEST_SKIP\n'
		fi
		return
	fi

	if [ ! -f "$test_script" ]; then
		status=127
		printf 'Test script not found: %s\n' "$test_script" > "$log_file"
	else
		PS4='+ ${0##*/}: ' sh -x "$test_script" > "$log_file" 2>&1
		status=$?
	fi

	finished=$(date +%s)
	duration=$((finished - started))
	if [ "$status" -eq 0 ]; then
		passed=$((passed + 1))
		print_case "$test_id" "PASS (${duration}s)" "$color_green"
		if [ "$quiet" -eq 0 ] && [ "$verbose" = 1 ]; then
			cat "$log_file"
		fi
	else
		failed=$((failed + 1))
		print_case "$test_id" "FAIL (${duration}s)" "$color_red"
		failed_cases="$failed_cases $test_id"
		printf '%s\\t%s\\n' "$test_id" "$test_script" >> "$log_dir/failures.tsv"
		if [ "$quiet" -eq 0 ]; then
			printf '\nFailure: %s\nTest file: %s\nTraceback (shell execution trace):\n' "$test_id" "$test_script"
			print_failure_log "$log_file"
		fi
		keep_logs=1
	fi
}

if [ -t 1 ] && [ -z "${NO_COLOR:-}" ] && [ "${TERM:-dumb}" != dumb ]; then
	color_green=$(printf '\033[32m')
	color_red=$(printf '\033[31m')
	color_yellow=$(printf '\033[33m')
	color_cyan=$(printf '\033[36m')
	color_blue=$(printf '\033[1;34m')
	color_magenta=$(printf '\033[35m')
	color_purple=$(printf '\033[1;35m')
	color_reset=$(printf '\033[0m')
else
	color_green= color_red= color_yellow= color_cyan= color_blue= color_magenta= color_purple= color_reset=
fi

UI_WIDTH=${DOTFILES_TEST_WIDTH:-${COLUMNS:-80}}
if [ -t 1 ] && [ "${TERM:-dumb}" != dumb ] && command -v tput >/dev/null 2>&1; then
	detected_width=$(tput cols 2>/dev/null || true)
	case "$detected_width" in ''|*[!0-9]*) ;; *) UI_WIDTH=$detected_width ;; esac
fi
case "$UI_WIDTH" in ''|*[!0-9]*) UI_WIDTH=80 ;; esac
[ "$UI_WIDTH" -ge 20 ] || UI_WIDTH=20

case_count=$(awk -F '\t' -v selected="$selected_test" 'NF >= 4 && $1 !~ /^#/ { id=$1 "." $2; if (selected == "all" || selected == $1 || selected == id) count++ } END { print count + 0 }' "$registry")
run_started=$(date +%s)
if [ "$quiet" -eq 1 ]; then
	printf 'DOTFILES TESTS  '
else
	printf '\nDOTFILES TESTS\ncollected %s test cases\n\n' "$case_count"
fi

found=0
while IFS="$(printf '\t')" read -r suite case_id script description; do
	case "$suite" in ''|'#'*) continue ;;
	esac
	[ -n "$case_id" ] && [ -n "$script" ] && [ -n "$description" ] || continue
	test_id=$suite.$case_id
	if [ "$selected_test" = all ] || [ "$selected_test" = "$suite" ] || [ "$selected_test" = "$test_id" ]; then
		found=1
		case "$script" in
			/*) test_script=$script ;;
			*) test_script=$repo_root/$script ;;
		esac
		run_case "$test_id" "$suite" "$test_script"
	fi
done < "$registry"

if [ "$found" -eq 0 ]; then
	printf 'Unknown test suite or case: %s\n' "$selected_test" >&2
	printf 'Available suites: ' >&2
	awk -F '\t' 'NF >= 4 && $1 !~ /^#/ && !seen[$1]++ { printf "%s%s", separator, $1; separator=", " } END { print "" }' "$registry" >&2
	exit 2
fi

printf '\n'
for skipped_case in $skipped_cases; do
	if [ "$quiet" -eq 1 ]; then
		printf 'Skipped: %s (excluded by DOTFILES_TEST_SKIP)\n' "$skipped_case"
	fi
done
while IFS="$(printf '\t')" read -r failed_case failed_script; do
	if [ "$quiet" -eq 1 ]; then
		printf '\nFailure: %s\nTest file: %s\nTraceback (shell execution trace):\n' "$failed_case" "$failed_script"
		print_failure_log "$log_dir/$failed_case.log"
	fi
done < "$log_dir/failures.tsv"
run_finished=$(date +%s)
run_duration=$((run_finished - run_started))
printf '%sTests:%s %s%s%s passed, %s%s%s failed, %s%s%s skipped (%s%s%s total)\n' \
	"$color_blue" "$color_reset" \
	"$color_green" "$passed" "$color_reset" \
	"$color_red" "$failed" "$color_reset" \
	"$color_yellow" "$skipped" "$color_reset" \
	"$color_cyan" "$total" "$color_reset"
printf '%sDuration:%s %s%ss%s\n' "$color_blue" "$color_reset" "$color_cyan" "$run_duration" "$color_reset"
if [ "$keep_logs" -eq 1 ]; then
	printf '%sLogs:%s %s%s%s\n' "$color_blue" "$color_reset" "$color_magenta" "$log_dir" "$color_reset"
elif [ "$verbose" = 1 ]; then
	printf '%sLogs:%s removed. Set TEST_LOG_DIR to preserve them.\n' "$color_blue" "$color_reset"
fi
[ "$failed" -eq 0 ]
