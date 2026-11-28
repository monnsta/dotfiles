#!/bin/sh
set -u

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
install_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
repo_root=$(CDPATH= cd -- "$install_root/.." && pwd -P)
registry=${DOTFILES_TEST_REGISTRY:-$script_dir/suites.tsv}
selected_test=${1:-all}
verbose=${DOTFILES_TEST_VERBOSE:-0}
skip_suites=${DOTFILES_TEST_SKIP:-}
passed=0
failed=0
skipped=0
total=0
keep_logs=0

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
	description=$2
	status_text=$3
	status_color=$4
	prefix="$case_id  "
	prefix_width=${#prefix}
	status_width=${#status_text}
	description_width=$((UI_WIDTH - prefix_width - status_width - 2))
	[ "$description_width" -ge 1 ] || description_width=1

	case "$-" in
		*f*) restore_glob=0 ;;
		*) restore_glob=1; set -f ;;
	esac
	set -- $description
	line=
	first=1
	while [ "$#" -gt 0 ]; do
		word=$1
		shift
		if [ -n "$line" ] && [ $((${#line} + 1 + ${#word})) -gt "$description_width" ]; then
			if [ "$first" -eq 1 ]; then
				printf '%s%s\n' "$prefix" "$line"
				first=0
			else
				printf '%*s%s\n' "$prefix_width" '' "$line"
			fi
			line=
		fi
		if [ -n "$line" ]; then
			line="$line $word"
		else
			line=$word
		fi
	done

	if [ "$first" -eq 1 ]; then
		printf '%s%s  %s%s%s\n' "$prefix" "$line" "$status_color" "$status_text" "$color_reset"
	else
		printf '%*s%s  %s%s%s\n' "$prefix_width" '' "$line" "$status_color" "$status_text" "$color_reset"
	fi
	[ "$restore_glob" -eq 0 ] || set +f
}

run_case() {
	test_id=$1
	suite=$2
	test_script=$3
	description=$4
	log_file=$log_dir/$test_id.log
	started=$(date +%s)

	total=$((total + 1))

	if is_skipped "$suite"; then
		skipped=$((skipped + 1))
		print_case "$test_id" "$description" "SKIP" "$color_yellow"
		return
	fi

	if [ ! -f "$test_script" ]; then
		status=127
		printf 'Test script not found: %s\n' "$test_script" > "$log_file"
	else
		sh -x "$test_script" > "$log_file" 2>&1
		status=$?
	fi

	finished=$(date +%s)
	duration=$((finished - started))
	if [ "$status" -eq 0 ]; then
		passed=$((passed + 1))
		print_case "$test_id" "$description" "PASS (${duration}s)" "$color_green"
		if [ "$verbose" = 1 ]; then
			cat "$log_file"
		fi
	else
		failed=$((failed + 1))
		print_case "$test_id" "$description" "FAIL (${duration}s, exit $status)" "$color_red"
		printf '\nFailure details: %s\n' "$log_file"
		printf '%s\n' '--- last 35 log lines ---'
		tail -n 35 "$log_file"
		printf '%s\n' '--- end failure details ---'
		keep_logs=1
	fi
}

if [ -t 1 ] && [ -z "${NO_COLOR:-}" ] && [ "${TERM:-dumb}" != dumb ]; then
	color_green=$(printf '\033[32m')
	color_red=$(printf '\033[31m')
	color_yellow=$(printf '\033[33m')
	color_reset=$(printf '\033[0m')
else
	color_green= color_red= color_yellow= color_reset=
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
printf '\nDOTFILES TESTS\ncollected %s test cases\n\n' "$case_count"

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
		run_case "$test_id" "$suite" "$test_script" "$description"
	fi
done < "$registry"

if [ "$found" -eq 0 ]; then
	printf 'Unknown test suite or case: %s\n' "$selected_test" >&2
	printf 'Available suites: ' >&2
	awk -F '\t' 'NF >= 4 && $1 !~ /^#/ && !seen[$1]++ { printf "%s%s", separator, $1; separator=", " } END { print "" }' "$registry" >&2
	exit 2
fi

printf '\n========================================\n'
run_finished=$(date +%s)
run_duration=$((run_finished - run_started))
printf 'Tests: %s passed, %s failed, %s skipped (%s total)\n' "$passed" "$failed" "$skipped" "$total"
printf 'Duration: %ss\n' "$run_duration"
if [ "$keep_logs" -eq 1 ]; then
	printf 'Logs: %s\n' "$log_dir"
elif [ "$verbose" = 1 ]; then
	printf 'Logs removed. Set TEST_LOG_DIR to preserve them.\n'
fi
[ "$failed" -eq 0 ]
