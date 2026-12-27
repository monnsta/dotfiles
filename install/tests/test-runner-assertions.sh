#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
. "$script_dir/lib/assertions.sh"
. "$script_dir/lib/fixtures.sh"
. "$script_dir/lib/commands.sh"
tmp=$(test_fixture_create)
trap 'test_fixture_cleanup "$tmp"' EXIT HUP INT TERM
mkdir -p "$tmp/fixture"
printf 'fixture marker\n' > "$tmp/fixture/output"
ln -s "$tmp/fixture/output" "$tmp/fixture/link"
test_run "$tmp/fixture/captured" printf 'captured output\n'

test_assert_equal expected expected 'equal values pass'
test_assert_contains "$tmp/fixture/output" 'fixture marker'
test_assert_not_contains "$tmp/fixture/output" 'missing marker'
test_assert_file "$tmp/fixture/output"
test_assert_directory "$tmp/fixture"
test_assert_symlink "$tmp/fixture/link"
test_assert_nonempty "$tmp/fixture/output"
test_assert_contains "$tmp/fixture/captured" 'captured output'
test_assert_success true
test_assert_failure false

if test_assert_equal expected different 'unequal values fail' >/dev/null 2>&1; then
	test_fail 'equality assertion accepted different values'
fi
if test_assert_contains "$tmp/fixture/output" 'missing marker' >/dev/null 2>&1; then
	test_fail 'contains assertion accepted a missing value'
fi
printf 'Test assertion library tests passed.\n'
