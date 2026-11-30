#!/bin/sh
set -eu
unset DOTFILES_TEST_WIDTH

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
runner=$script_dir/run.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
mkdir -p "$tmp/tests" "$tmp/logs"

cat > "$tmp/tests/pass.sh" <<'EOF'
#!/bin/sh
printf 'passing fixture\n'
EOF
cat > "$tmp/tests/fail.sh" <<'EOF'
#!/bin/sh
set -eu
printf 'FIXTURE_FAILURE_MARKER this deliberately long message must wrap within the configured terminal width\n'
false
EOF
cat > "$tmp/tests/second.sh" <<'EOF'
#!/bin/sh
printf 'second fixture\n'
EOF
cat > "$tmp/suites.tsv" <<EOF
pass	first	$tmp/tests/pass.sh	First passing case
pass	second	$tmp/tests/second.sh	Second passing case
fail	failure-reporting	$tmp/tests/fail.sh	Failing case
EOF

if TEST_LOG_DIR="$tmp/logs" DOTFILES_TEST_WIDTH=40 DOTFILES_TEST_REGISTRY="$tmp/suites.tsv" sh "$runner" all > "$tmp/output" 2>&1; then
	printf 'A failing fixture should make the runner fail.\n' >&2
	exit 1
fi
awk '
	/pass[.]first$/ { case_id="pass.first"; next }
	case_id == "pass.first" && /PASS [(][0-9]+s[)]/ { first=1; case_id="" }
	/pass[.]second$/ { case_id="pass.second"; next }
	case_id == "pass.second" && /PASS [(][0-9]+s[)]/ { second=1; case_id="" }
	/fail[.]failure-reporting$/ { case_id="fail.failure-reporting"; next }
	case_id == "fail.failure-reporting" && /FAIL [(][0-9]+s[)]/ { failure=1; case_id="" }
	END { exit !(first && second && failure) }
' "$tmp/output"
grep -q 'Tests: 2 passed, 1 failed, 0 skipped (3 total)' "$tmp/output"
grep -q 'FIXTURE_FAILURE_MARKER' "$tmp/output"
awk '
	/FIXTURE_FAILURE_MARKER/ {
		seen_fixture=1
		in_fixture=1
	}
	in_fixture && $0 ~ /^Tests:/ { in_fixture=0 }
	in_fixture && length($0) > 40 {
		printf "Fixture line too wide (%d): %s\n", length($0), $0 > "/dev/stderr"
		failed=1
	}
	in_fixture && $0 == "false" { in_fixture=0 }
	END {
		if (!seen_fixture) {
			print "Failure fixture marker was not found." > "/dev/stderr"
			failed=1
		}
		exit failed
	}
' "$tmp/output"
[ -s "$tmp/logs/fail.failure-reporting.log" ]
grep -q 'FIXTURE_FAILURE_MARKER' "$tmp/logs/fail.failure-reporting.log"

DOTFILES_TEST_REGISTRY="$tmp/suites.tsv" DOTFILES_TEST_SKIP=fail sh "$runner" all > "$tmp/skip-output"
grep -q 'fail.failure-reporting .*SKIP' "$tmp/skip-output"
grep -q 'Tests: 2 passed, 0 failed, 1 skipped (3 total)' "$tmp/skip-output"

DOTFILES_TEST_REGISTRY="$tmp/suites.tsv" sh "$runner" pass > "$tmp/suite-output"
grep -q 'Tests: 2 passed, 0 failed, 0 skipped (2 total)' "$tmp/suite-output"

DOTFILES_TEST_REGISTRY="$tmp/suites.tsv" sh "$runner" pass.first > "$tmp/case-output"
grep -q 'Tests: 1 passed, 0 failed, 0 skipped (1 total)' "$tmp/case-output"
grep -q 'pass.first .*PASS' "$tmp/case-output"

if DOTFILES_TEST_REGISTRY="$tmp/suites.tsv" sh "$runner" missing > "$tmp/unknown-output" 2>&1; then
	printf 'Unknown suites should be rejected.\n' >&2
	exit 1
fi
grep -q 'Unknown test suite or case: missing' "$tmp/unknown-output"


cat > "$tmp/wrap.tsv" <<EOF
wrap	long	$tmp/tests/pass.sh	A deliberately long description that must not appear during execution
EOF
DOTFILES_TEST_WIDTH=80 DOTFILES_TEST_REGISTRY="$tmp/wrap.tsv" sh "$runner" wrap.long > "$tmp/wrap-output"
grep -Eq '^[[:space:]]*wrap\.long[[:space:]]+PASS \([0-9]+s\)$' "$tmp/wrap-output"
if grep -q 'A deliberately long description' "$tmp/wrap-output"; then
	printf 'Test descriptions should not appear during execution.\n' >&2
	exit 1
fi

printf 'Test runner tests passed.\n'
