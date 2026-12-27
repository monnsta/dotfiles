#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd -P)
. "$script_dir/lib/assertions.sh"
cli=$repo_root/dotfiles
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM

UI_WIDTH=40 COLUMNS=40 sh "$cli" list tests --test framework.quiet-output --show-cases y > "$tmp/list"
test_assert_contains "$tmp/list" 'framework.quiet-output'
if grep -q 'framework.assertion-library' "$tmp/list"; then
	printf 'Filtered test listing included another suite.\n' >&2
	exit 1
fi
if awk 'length($0) > 40 { exit 1 }' "$tmp/list"; then :; else
	printf 'Filtered test listing exceeded 40 columns.\n' >&2
	cat "$tmp/list" >&2
	exit 1
fi

sh "$cli" test --quiet framework.assertion-library > "$tmp/run"
test_assert_contains "$tmp/run" '·'
grep -q 'Tests: 1 passed, 0 failed, 0 skipped (1 total)' "$tmp/run"
if grep -q 'framework.assertion-library' "$tmp/run"; then
	printf 'Quiet test output should not print individual case IDs.\n' >&2
	exit 1
fi
python3 - "$cli" <<'PY'
import errno
import os
import pty
import subprocess
import sys

cli = sys.argv[1]
environment = os.environ.copy()
environment.pop("NO_COLOR", None)
environment.update({
	"COLUMNS": "40",
	"TERM": "xterm-256color",
	"UI_WIDTH": "40",
})
master, slave = pty.openpty()
process = subprocess.Popen(
	["sh", cli, "list", "tests", "--show-cases", "y"],
	stdin=slave,
	stdout=slave,
	stderr=slave,
	env=environment,
)
os.close(slave)
output = bytearray()
try:
	while True:
		try:
			chunk = os.read(master, 4096)
		except OSError as error:
			if error.errno == errno.EIO:
				break
			raise
		if not chunk:
			break
		output.extend(chunk)
finally:
	os.close(master)
if process.wait() != 0 or b"\x1b[" not in output:
	sys.stderr.write("Test listing did not render terminal colors.\n")
	sys.stderr.buffer.write(output)
	sys.exit(1)
if b"\r\n\r\n" not in output:
	sys.stderr.write("Test listing did not separate suite sections with blank lines.\n")
	sys.stderr.buffer.write(output)
	sys.exit(1)
PY
printf 'CLI test filtering tests passed.\n'
