#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
. "$script_dir/lib/assertions.sh"
. "$script_dir/lib/fixtures.sh"
runner=$script_dir/run.sh
tmp=$(test_fixture_create)
trap 'test_fixture_cleanup "$tmp"' EXIT HUP INT TERM
mkdir -p "$tmp/tests"
cat > "$tmp/tests/pass.sh" <<'EOF'
#!/bin/sh
printf 'quiet fixture\n'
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
grep -q '^··
test_assert_contains "$tmp/quiet" '··'
test_assert_contains "$tmp/quiet" 'Tests: 2 passed, 0 failed, 0 skipped (2 total)'
test_assert_not_contains "$tmp/quiet" 'quiet.one'

DOTFILES_TEST_REGISTRY=$tmp/suites.tsv sh "$runner" -q quiet.one > "$tmp/quiet-single"
test_assert_contains "$tmp/quiet-single" '·'
test_assert_contains "$tmp/quiet-single" 'Tests: 1 passed, 0 failed, 0 skipped (1 total)'
mkdir -p "$tmp/tests"
cat > "$tmp/tests/fail.sh" <<'EOF'
#!/bin/sh
exit 1
EOF
cat > "$tmp/failing-suites.tsv" <<EOF
quiet	pass	$tmp/tests/pass.sh	Passing case
quiet	fail	$tmp/tests/fail.sh	Failing case
EOF
python3 - "$runner" "$tmp/failing-suites.tsv" <<'PY'
import errno
import os
import pty
import subprocess
import sys

runner, registry = sys.argv[1:]
environment = os.environ.copy()
environment.update({
	"DOTFILES_TEST_REGISTRY": registry,
	"TERM": "xterm-256color",
})
environment.pop("NO_COLOR", None)
master, slave = pty.openpty()
process = subprocess.Popen(
	["sh", runner, "--quiet"],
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
status = process.wait()
if status == 0:
	sys.stderr.write("Quiet runner should fail when a case fails.\n")
	sys.stderr.buffer.write(output)
	sys.exit(1)
if b"\x1b[32m\xc2\xb7\x1b[0m" not in output:
	sys.stderr.write("Passing quiet case did not print a green middle dot.\n")
	sys.stderr.buffer.write(output)
	sys.exit(1)
if b"\x1b[31m\xc2\xb7\x1b[0m" not in output:
	sys.stderr.write("Failing quiet case did not print a red middle dot.\n")
	sys.stderr.buffer.write(output)
	sys.exit(1)
if b"Failure: quiet.fail" not in output:
	sys.stderr.write("Quiet failure diagnostics did not identify the case.\n")
	sys.stderr.buffer.write(output)
	sys.exit(1)
PY
printf 'Quiet output tests passed.\n'
 "$tmp/quiet" || test_fail 'quiet mode prints only the case progress dots'
test_assert_contains "$tmp/quiet" '··'
test_assert_contains "$tmp/quiet" 'Tests: 2 passed, 0 failed, 0 skipped (2 total)'
test_assert_not_contains "$tmp/quiet" 'quiet.one'

DOTFILES_TEST_REGISTRY=$tmp/suites.tsv sh "$runner" -q quiet.one > "$tmp/quiet-single"
test_assert_contains "$tmp/quiet-single" '·'
test_assert_contains "$tmp/quiet-single" 'Tests: 1 passed, 0 failed, 0 skipped (1 total)'
mkdir -p "$tmp/tests"
cat > "$tmp/tests/fail.sh" <<'EOF'
#!/bin/sh
exit 1
EOF
cat > "$tmp/failing-suites.tsv" <<EOF
quiet	pass	$tmp/tests/pass.sh	Passing case
quiet	fail	$tmp/tests/fail.sh	Failing case
EOF
python3 - "$runner" "$tmp/failing-suites.tsv" <<'PY'
import errno
import os
import pty
import subprocess
import sys

runner, registry = sys.argv[1:]
environment = os.environ.copy()
environment.update({
	"DOTFILES_TEST_REGISTRY": registry,
	"TERM": "xterm-256color",
})
environment.pop("NO_COLOR", None)
master, slave = pty.openpty()
process = subprocess.Popen(
	["sh", runner, "--quiet"],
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
status = process.wait()
if status == 0:
	sys.stderr.write("Quiet runner should fail when a case fails.\n")
	sys.stderr.buffer.write(output)
	sys.exit(1)
if b"\x1b[32m\xc2\xb7\x1b[0m" not in output:
	sys.stderr.write("Passing quiet case did not print a green middle dot.\n")
	sys.stderr.buffer.write(output)
	sys.exit(1)
if b"\x1b[31m\xc2\xb7\x1b[0m" not in output:
	sys.stderr.write("Failing quiet case did not print a red middle dot.\n")
	sys.stderr.buffer.write(output)
	sys.exit(1)
if b"Failure: quiet.fail" not in output:
	sys.stderr.write("Quiet failure diagnostics did not identify the case.\n")
	sys.stderr.buffer.write(output)
	sys.exit(1)
PY
printf 'Quiet output tests passed.\n'
