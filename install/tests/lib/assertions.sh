#!/bin/sh

test_fail() {
	printf 'FAIL: %s\\n' "$*" >&2
	exit 1
}

test_assert() {
	test_description=$1
	shift
	"$@" || test_fail "$test_description"
}

test_assert_equal() {
	test_expected=$1
	test_actual=$2
	test_description=${3:-values differ}
	[ "$test_actual" = "$test_expected" ] || test_fail "$test_description (expected: $test_expected; actual: $test_actual)"
}

test_assert_contains() {
	test_file=$1
	test_pattern=$2
	grep -Fq -- "$test_pattern" "$test_file" || test_fail "expected '$test_pattern' in $test_file"
}

test_assert_not_contains() {
	test_file=$1
	test_pattern=$2
	if grep -Fq -- "$test_pattern" "$test_file"; then
		test_fail "did not expect '$test_pattern' in $test_file"
	fi
}

test_assert_file() {
	test_path=$1
	[ -f "$test_path" ] || test_fail "expected file: $test_path"
}

test_assert_directory() {
	test_path=$1
	[ -d "$test_path" ] || test_fail "expected directory: $test_path"
}

test_fixture_create() {
	test_fixture_root=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-fixture.XXXXXX") || exit 1
	printf '%s\\n' "$test_fixture_root"
}

test_fixture_cleanup() {
	[ -z "${test_fixture_root:-}" ] || rm -rf "$test_fixture_root"
}
