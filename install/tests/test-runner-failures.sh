#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
. "$script_dir/lib/assertions.sh"
runner=$script_dir/run.sh
tmp=$(test_fixture_create)
trap 'test_fixture_cleanup "$tmp"' EXIT HUP INT TERM
mkdir -p "$tmp/tests" "$tmp/logs"
cat > "$tmp/tests/fail.sh" <<'EOF'
#!/bin/sh
set -eu
false
EOF
cat > "$tmp/tests/pass.sh" <<'EOF'
#!/bin/sh
exit 0
EOF
cat > "$tmp/suites.tsv" <<EOF
diagnostics	assertion	$tmp/tests/fail.sh	Failing assertion fixture
diagnostics	continues	$tmp/tests/pass.sh	Following case still runs
EOF

if TEST_LOG_DIR=$tmp/logs DOTFILES_TEST_REGISTRY=$tmp/suites.tsv sh "$runner" diagnostics > "$tmp/output" 2>&1; then
	test_fail 'failing case returned success'
fi
test_assert_contains "$tmp/output" 'Failure: diagnostics.assertion'
test_assert_contains "$tmp/output" 'Traceback (shell execution trace)'
test_assert_contains "$tmp/output" '+ fail.sh:'
grep -Eq 'fail.sh:[0-9]+: false' "$tmp/output" || test_fail 'failure trace includes the failing source line'
test_assert_contains "$tmp/output" '+ fail.sh:'
grep -Eq 'fail.sh:[0-9]+: false' "$tmp/output" || test_fail 'failure trace includes the failing source line'
test_assert_contains "$tmp/output" '+ false'
test_assert_contains "$tmp/output" 'diagnostics.continues'
test_assert_contains "$tmp/output" 'Tests: 1 passed, 1 failed, 0 skipped (2 total)'
test_assert_file "$tmp/logs/diagnostics.assertion.log"
test_assert_contains "$tmp/logs/diagnostics.assertion.log" '+ false'
printf 'Failure diagnostic tests passed.\n'
