#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
. "$script_dir/lib/assertions.sh"
runner=$script_dir/run.sh
tmp=$(test_fixture_create)
trap 'test_fixture_cleanup "$tmp"' EXIT HUP INT TERM
mkdir -p "$tmp/tests"
cat > "$tmp/tests/pass.sh" <<'EOF'
#!/bin/sh
printf 'quiet fixture\\n'
EOF
cat > "$tmp/suites.tsv" <<EOF
quiet	one	$tmp/tests/pass.sh	Quiet output case
quiet	two	$tmp/tests/pass.sh	Second quiet output case
EOF

DOTFILES_TEST_REGISTRY=$tmp/suites.tsv sh "$runner" quiet > "$tmp/normal"
test_assert_contains "$tmp/normal" 'quiet.one'
test_assert_contains "$tmp/normal" 'quiet.two'
test_assert_contains "$tmp/normal" 'Tests: 2 passed, 0 failed, 0 skipped (2 total)'

DOTFILES_TEST_REGISTRY=$tmp/suites.tsv sh "$runner" --quiet quiet > "$tmp/quiet"
test_assert_contains "$tmp/quiet" 'DOTFILES TESTS'
test_assert_contains "$tmp/quiet" '··'
test_assert_contains "$tmp/quiet" 'Tests: 2 passed, 0 failed, 0 skipped (2 total)'
test_assert_not_contains "$tmp/quiet" 'quiet.one'
test_assert_not_contains "$tmp/quiet" '..'

DOTFILES_TEST_REGISTRY=$tmp/suites.tsv sh "$runner" -q quiet.one > "$tmp/quiet-single"
test_assert_contains "$tmp/quiet-single" '·'
test_assert_contains "$tmp/quiet-single" 'Tests: 1 passed, 0 failed, 0 skipped (1 total)'
printf 'Quiet output tests passed.\n'
