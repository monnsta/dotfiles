#!/bin/sh

test_fixture_create() {
	mktemp -d "${TMPDIR:-/tmp}/dotfiles-fixture.XXXXXX"
}

test_fixture_cleanup() {
	[ "$#" -gt 0 ] || return 0
	rm -rf "$1"
}
