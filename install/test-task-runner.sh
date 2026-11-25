#!/bin/sh
set -eu
script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
runner=$script_dir/install.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
export HOME=$tmp/home
export XDG_CONFIG_HOME=$tmp/config
export XDG_STATE_HOME=$tmp/state
mkdir -p "$HOME"
sh "$runner" --list > "$tmp/task-list"
python3 - "$runner" <<'PY'
import errno
import fcntl
import os
import pty
import select
import struct
import subprocess
import sys

runner = sys.argv[1]

def run_listing(width):
	master, slave = pty.openpty()
	fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack("HHHH", 24, width, 0, 0))
	environment = os.environ.copy()
	environment.update({"COLUMNS": "80", "TERM": "dumb"})

	def acquire_terminal():
		os.setsid()
		fcntl.ioctl(slave, termios.TIOCSCTTY, 0)
		fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack("HHHH", 24, width, 0, 0))

	process = subprocess.Popen(
		["sh", runner, "--list"],
		stdin=slave,
		stdout=slave,
		stderr=slave,
		env=environment,
		preexec_fn=acquire_terminal,
	)
	os.close(slave)
	output = bytearray()
	try:
		while True:
			readable, _, _ = select.select([master], [], [], 0.1)
			if readable:
				try:
					chunk = os.read(master, 4096)
				except OSError as error:
					if error.errno == errno.EIO:
						break
					raise
				if not chunk:
					break
				output.extend(chunk)
			elif process.poll() is not None:
				break
		return_code = process.wait(timeout=5)
	finally:
		os.close(master)
	if return_code != 0:
		raise SystemExit("PTY task listing failed at width " + str(width))
	lines = output.decode().replace("\r", "").splitlines()
	overlong = [line for line in lines if len(line) > width]
	if overlong:
		raise SystemExit(
			"Task listing exceeded PTY width "
			+ str(width)
			+ ": "
			+ repr(overlong[0])
		)
	return lines

import termios

narrow = run_listing(32)
wide = run_listing(52)
if "│" + " " * 27 + "environment" not in wide:
	raise SystemExit("Wrapped root description lost its continuing tree guide")
if "│" + " " * 27 + "configurations" not in wide:
	raise SystemExit("Wrapped second root description lost its continuing tree guide")
if max(map(len, narrow)) != 32 or max(map(len, wide)) != 52:
	raise SystemExit("Task listing did not adapt to the live PTY width")
PY
COLUMNS=32 sh "$runner" --list > "$tmp/narrow-task-list"
if awk 'length($0) > 32 { exit 1 }' "$tmp/narrow-task-list"; then :; else
	printf 'Task tree output exceeded the configured terminal width.\\n' >&2
	cat "$tmp/narrow-task-list" >&2
	exit 1
fi
COLUMNS=32 sh -c '. "$1"; ui_init; ui_success "This status message is intentionally long enough to wrap onto multiple lines without crossing the terminal edge or losing its indentation."', sh "$script_dir/ui.sh" > "$tmp/narrow-status"
if awk 'length($0) > 32 { exit 1 }' "$tmp/narrow-status"; then :; else
	printf 'Wrapped status output exceeded the configured terminal width.\\n' >&2
	cat "$tmp/narrow-status" >&2
	exit 1
fi
if ! sed -n '2p' "$tmp/narrow-status" | grep -q '^       '; then
	printf 'Wrapped status continuation did not align beneath its message.\\n' >&2
	cat "$tmp/narrow-status" >&2
	exit 1
fi
sh "$runner" --help > "$tmp/help"
COLUMNS=32 sh "$runner" --help > "$tmp/narrow-help"
if awk 'length($0) > 32 { exit 1 }' "$tmp/narrow-help"; then :; else
	printf 'Help output exceeded the configured terminal width.\\n' >&2
	cat "$tmp/narrow-help" >&2
	exit 1
fi
grep -q 'How task selection works' "$tmp/help"
grep -q 'Common workflows' "$tmp/help"
grep -q 'NO_COLOR=1' "$tmp/help"
grep -q '\[OPTIONS\]' "$tmp/help"
grep -q -- '--task \[ID\]' "$tmp/help"
grep -q -- '--platform \[NAME\]' "$tmp/help"
grep -q 'Alias for --task' "$tmp/help"
grep -q 'Alias for --help' "$tmp/help"
grep -q '^    --only \[ID\]' "$tmp/help"
grep -q '^    --task \[ID\]' "$tmp/help"
if ! grep -q '^$' "$tmp/task-list"; then
	printf 'Task tree root groups are missing a blank separator.\\n' >&2
	exit 1
fi
if grep -q "$(printf '\\033')" "$tmp/task-list"; then
	printf 'Non-interactive task listing unexpectedly contains ANSI colors.\\n' >&2
	exit 1
fi
grep -q '^environment *Prepare the operating environment' "$tmp/task-list"
grep -q 'environment.preflight' "$tmp/task-list"
grep -q '^config *Set up application configurations' "$tmp/task-list"
grep -q '^│                           environment
grep -q '╰── config.tmux.config' "$tmp/task-list"
grep -q '    ├── config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.config' "$tmp/task-list"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 3 task actions' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -q 'Set up tmux' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
grep -q 'Set up tmux' "$tmp/task-tmux"
grep -q 'Would install TPM' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
sh "$runner" --task config.tmux --skip config.tmux.tpm --dry-run > "$tmp/task-tmux-no-tpm"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-no-tpm"
if grep -q 'Would install TPM' "$tmp/task-tmux-no-tpm"; then
	printf 'Skipped TPM task was executed.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux.config --dry-run > "$tmp/task-tmux-config"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-config"
if grep -q 'Would install TPM' "$tmp/task-tmux-config"; then
	printf 'Selecting the config leaf unexpectedly ran TPM.\n' >&2
	exit 1
fi
sh "$runner" --task environment.set-shell --dry-run > "$tmp/task-shell"
grep -q 'Dry run: set the login shell to Fish' "$tmp/task-shell"
if sh "$runner" --task config.fish --skip environment.install-fish --dry-run > /dev/null 2>&1; then
	printf 'A task with an explicitly skipped dependency should fail.\n' >&2
	exit 1
fi
if sh "$runner" --group config > /dev/null 2>&1; then
	printf 'Removed --group option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --skip-tpm > /dev/null 2>&1; then
	printf 'Removed --skip-tpm option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi
printf 'Task runner tests passed.\n'
 "$tmp/task-list"
grep -q '^│                           configurations
grep -q '├── environment.preflight' "$tmp/task-list"
grep -q '╰── config.tmux.config' "$tmp/task-list"
grep -q '    ├── config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.config' "$tmp/task-list"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 3 task actions' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -q 'Set up tmux' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
grep -q 'Set up tmux' "$tmp/task-tmux"
grep -q 'Would install TPM' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
sh "$runner" --task config.tmux --skip config.tmux.tpm --dry-run > "$tmp/task-tmux-no-tpm"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-no-tpm"
if grep -q 'Would install TPM' "$tmp/task-tmux-no-tpm"; then
	printf 'Skipped TPM task was executed.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux.config --dry-run > "$tmp/task-tmux-config"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-config"
if grep -q 'Would install TPM' "$tmp/task-tmux-config"; then
	printf 'Selecting the config leaf unexpectedly ran TPM.\n' >&2
	exit 1
fi
sh "$runner" --task environment.set-shell --dry-run > "$tmp/task-shell"
grep -q 'Dry run: set the login shell to Fish' "$tmp/task-shell"
if sh "$runner" --task config.fish --skip environment.install-fish --dry-run > /dev/null 2>&1; then
	printf 'A task with an explicitly skipped dependency should fail.\n' >&2
	exit 1
fi
if sh "$runner" --group config > /dev/null 2>&1; then
	printf 'Removed --group option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --skip-tpm > /dev/null 2>&1; then
	printf 'Removed --skip-tpm option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi
printf 'Task runner tests passed.\n'
 "$tmp/task-list"
grep -q '├── environment.preflight' "$tmp/task-list"
grep -q '╰── config.tmux.config' "$tmp/task-list"
grep -q '    ├── config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.config' "$tmp/task-list"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 3 task actions' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -q 'Set up tmux' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
grep -q 'Set up tmux' "$tmp/task-tmux"
grep -q 'Would install TPM' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
sh "$runner" --task config.tmux --skip config.tmux.tpm --dry-run > "$tmp/task-tmux-no-tpm"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-no-tpm"
if grep -q 'Would install TPM' "$tmp/task-tmux-no-tpm"; then
	printf 'Skipped TPM task was executed.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux.config --dry-run > "$tmp/task-tmux-config"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-config"
if grep -q 'Would install TPM' "$tmp/task-tmux-config"; then
	printf 'Selecting the config leaf unexpectedly ran TPM.\n' >&2
	exit 1
fi
sh "$runner" --task environment.set-shell --dry-run > "$tmp/task-shell"
grep -q 'Dry run: set the login shell to Fish' "$tmp/task-shell"
if sh "$runner" --task config.fish --skip environment.install-fish --dry-run > /dev/null 2>&1; then
	printf 'A task with an explicitly skipped dependency should fail.\n' >&2
	exit 1
fi
if sh "$runner" --group config > /dev/null 2>&1; then
	printf 'Removed --group option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --skip-tpm > /dev/null 2>&1; then
	printf 'Removed --skip-tpm option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi
printf 'Task runner tests passed.\n'
 "$tmp/task-list"
grep -q '^│                           configurationsgrep -q '├── environment.preflight' "$tmp/task-list"
grep -q '╰── config.tmux.config' "$tmp/task-list"
grep -q '    ├── config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.config' "$tmp/task-list"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 3 task actions' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -q 'Set up tmux' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
grep -q 'Set up tmux' "$tmp/task-tmux"
grep -q 'Would install TPM' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
sh "$runner" --task config.tmux --skip config.tmux.tpm --dry-run > "$tmp/task-tmux-no-tpm"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-no-tpm"
if grep -q 'Would install TPM' "$tmp/task-tmux-no-tpm"; then
	printf 'Skipped TPM task was executed.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux.config --dry-run > "$tmp/task-tmux-config"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-config"
if grep -q 'Would install TPM' "$tmp/task-tmux-config"; then
	printf 'Selecting the config leaf unexpectedly ran TPM.\n' >&2
	exit 1
fi
sh "$runner" --task environment.set-shell --dry-run > "$tmp/task-shell"
grep -q 'Dry run: set the login shell to Fish' "$tmp/task-shell"
if sh "$runner" --task config.fish --skip environment.install-fish --dry-run > /dev/null 2>&1; then
	printf 'A task with an explicitly skipped dependency should fail.\n' >&2
	exit 1
fi
if sh "$runner" --group config > /dev/null 2>&1; then
	printf 'Removed --group option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --skip-tpm > /dev/null 2>&1; then
	printf 'Removed --skip-tpm option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi
printf 'Task runner tests passed.\n'
 "$tmp/task-list"
grep -q '^│                           configurations
grep -q '├── environment.preflight' "$tmp/task-list"
grep -q '╰── config.tmux.config' "$tmp/task-list"
grep -q '    ├── config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.config' "$tmp/task-list"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 3 task actions' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -q 'Set up tmux' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
grep -q 'Set up tmux' "$tmp/task-tmux"
grep -q 'Would install TPM' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
sh "$runner" --task config.tmux --skip config.tmux.tpm --dry-run > "$tmp/task-tmux-no-tpm"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-no-tpm"
if grep -q 'Would install TPM' "$tmp/task-tmux-no-tpm"; then
	printf 'Skipped TPM task was executed.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux.config --dry-run > "$tmp/task-tmux-config"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-config"
if grep -q 'Would install TPM' "$tmp/task-tmux-config"; then
	printf 'Selecting the config leaf unexpectedly ran TPM.\n' >&2
	exit 1
fi
sh "$runner" --task environment.set-shell --dry-run > "$tmp/task-shell"
grep -q 'Dry run: set the login shell to Fish' "$tmp/task-shell"
if sh "$runner" --task config.fish --skip environment.install-fish --dry-run > /dev/null 2>&1; then
	printf 'A task with an explicitly skipped dependency should fail.\n' >&2
	exit 1
fi
if sh "$runner" --group config > /dev/null 2>&1; then
	printf 'Removed --group option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --skip-tpm > /dev/null 2>&1; then
	printf 'Removed --skip-tpm option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi
printf 'Task runner tests passed.\n'
 "$tmp/task-list"
grep -q '├── environment.preflight' "$tmp/task-list"
grep -q '╰── config.tmux.config' "$tmp/task-list"
grep -q '    ├── config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.config' "$tmp/task-list"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 3 task actions' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -q 'Set up tmux' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
grep -q 'Set up tmux' "$tmp/task-tmux"
grep -q 'Would install TPM' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
sh "$runner" --task config.tmux --skip config.tmux.tpm --dry-run > "$tmp/task-tmux-no-tpm"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-no-tpm"
if grep -q 'Would install TPM' "$tmp/task-tmux-no-tpm"; then
	printf 'Skipped TPM task was executed.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux.config --dry-run > "$tmp/task-tmux-config"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-config"
if grep -q 'Would install TPM' "$tmp/task-tmux-config"; then
	printf 'Selecting the config leaf unexpectedly ran TPM.\n' >&2
	exit 1
fi
sh "$runner" --task environment.set-shell --dry-run > "$tmp/task-shell"
grep -q 'Dry run: set the login shell to Fish' "$tmp/task-shell"
if sh "$runner" --task config.fish --skip environment.install-fish --dry-run > /dev/null 2>&1; then
	printf 'A task with an explicitly skipped dependency should fail.\n' >&2
	exit 1
fi
if sh "$runner" --group config > /dev/null 2>&1; then
	printf 'Removed --group option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --skip-tpm > /dev/null 2>&1; then
	printf 'Removed --skip-tpm option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi
printf 'Task runner tests passed.\n'
 "$tmp/task-list"
grep -q '├── environment.preflight' "$tmp/task-list"
grep -q '╰── config.tmux.config' "$tmp/task-list"
grep -q '    ├── config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.config' "$tmp/task-list"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 3 task actions' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -q 'Set up tmux' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
grep -q 'Set up tmux' "$tmp/task-tmux"
grep -q 'Would install TPM' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
sh "$runner" --task config.tmux --skip config.tmux.tpm --dry-run > "$tmp/task-tmux-no-tpm"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-no-tpm"
if grep -q 'Would install TPM' "$tmp/task-tmux-no-tpm"; then
	printf 'Skipped TPM task was executed.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux.config --dry-run > "$tmp/task-tmux-config"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-config"
if grep -q 'Would install TPM' "$tmp/task-tmux-config"; then
	printf 'Selecting the config leaf unexpectedly ran TPM.\n' >&2
	exit 1
fi
sh "$runner" --task environment.set-shell --dry-run > "$tmp/task-shell"
grep -q 'Dry run: set the login shell to Fish' "$tmp/task-shell"
if sh "$runner" --task config.fish --skip environment.install-fish --dry-run > /dev/null 2>&1; then
	printf 'A task with an explicitly skipped dependency should fail.\n' >&2
	exit 1
fi
if sh "$runner" --group config > /dev/null 2>&1; then
	printf 'Removed --group option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --skip-tpm > /dev/null 2>&1; then
	printf 'Removed --skip-tpm option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi
printf 'Task runner tests passed.\n'
 "$tmp/task-list"
grep -q '^│                           configurations
grep -q '├── environment.preflight' "$tmp/task-list"
grep -q '╰── config.tmux.config' "$tmp/task-list"
grep -q '    ├── config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.config' "$tmp/task-list"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 3 task actions' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -q 'Set up tmux' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
grep -q 'Set up tmux' "$tmp/task-tmux"
grep -q 'Would install TPM' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
sh "$runner" --task config.tmux --skip config.tmux.tpm --dry-run > "$tmp/task-tmux-no-tpm"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-no-tpm"
if grep -q 'Would install TPM' "$tmp/task-tmux-no-tpm"; then
	printf 'Skipped TPM task was executed.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux.config --dry-run > "$tmp/task-tmux-config"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-config"
if grep -q 'Would install TPM' "$tmp/task-tmux-config"; then
	printf 'Selecting the config leaf unexpectedly ran TPM.\n' >&2
	exit 1
fi
sh "$runner" --task environment.set-shell --dry-run > "$tmp/task-shell"
grep -q 'Dry run: set the login shell to Fish' "$tmp/task-shell"
if sh "$runner" --task config.fish --skip environment.install-fish --dry-run > /dev/null 2>&1; then
	printf 'A task with an explicitly skipped dependency should fail.\n' >&2
	exit 1
fi
if sh "$runner" --group config > /dev/null 2>&1; then
	printf 'Removed --group option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --skip-tpm > /dev/null 2>&1; then
	printf 'Removed --skip-tpm option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi
printf 'Task runner tests passed.\n'
 "$tmp/task-list"
grep -q '├── environment.preflight' "$tmp/task-list"
grep -q '╰── config.tmux.config' "$tmp/task-list"
grep -q '    ├── config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.config' "$tmp/task-list"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 3 task actions' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -q 'Set up tmux' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
grep -q 'Set up tmux' "$tmp/task-tmux"
grep -q 'Would install TPM' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
sh "$runner" --task config.tmux --skip config.tmux.tpm --dry-run > "$tmp/task-tmux-no-tpm"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-no-tpm"
if grep -q 'Would install TPM' "$tmp/task-tmux-no-tpm"; then
	printf 'Skipped TPM task was executed.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux.config --dry-run > "$tmp/task-tmux-config"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-config"
if grep -q 'Would install TPM' "$tmp/task-tmux-config"; then
	printf 'Selecting the config leaf unexpectedly ran TPM.\n' >&2
	exit 1
fi
sh "$runner" --task environment.set-shell --dry-run > "$tmp/task-shell"
grep -q 'Dry run: set the login shell to Fish' "$tmp/task-shell"
if sh "$runner" --task config.fish --skip environment.install-fish --dry-run > /dev/null 2>&1; then
	printf 'A task with an explicitly skipped dependency should fail.\n' >&2
	exit 1
fi
if sh "$runner" --group config > /dev/null 2>&1; then
	printf 'Removed --group option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --skip-tpm > /dev/null 2>&1; then
	printf 'Removed --skip-tpm option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi
printf 'Task runner tests passed.\n'
 "$tmp/task-list"
grep -q '^│                           configurations
grep -q '╰── config.tmux.config' "$tmp/task-list"
grep -q '    ├── config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.config' "$tmp/task-list"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 3 task actions' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -q 'Set up tmux' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
grep -q 'Set up tmux' "$tmp/task-tmux"
grep -q 'Would install TPM' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
sh "$runner" --task config.tmux --skip config.tmux.tpm --dry-run > "$tmp/task-tmux-no-tpm"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-no-tpm"
if grep -q 'Would install TPM' "$tmp/task-tmux-no-tpm"; then
	printf 'Skipped TPM task was executed.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux.config --dry-run > "$tmp/task-tmux-config"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-config"
if grep -q 'Would install TPM' "$tmp/task-tmux-config"; then
	printf 'Selecting the config leaf unexpectedly ran TPM.\n' >&2
	exit 1
fi
sh "$runner" --task environment.set-shell --dry-run > "$tmp/task-shell"
grep -q 'Dry run: set the login shell to Fish' "$tmp/task-shell"
if sh "$runner" --task config.fish --skip environment.install-fish --dry-run > /dev/null 2>&1; then
	printf 'A task with an explicitly skipped dependency should fail.\n' >&2
	exit 1
fi
if sh "$runner" --group config > /dev/null 2>&1; then
	printf 'Removed --group option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --skip-tpm > /dev/null 2>&1; then
	printf 'Removed --skip-tpm option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi
printf 'Task runner tests passed.\n'
 "$tmp/task-list"
grep -q '^│                           configurations
grep -q '├── environment.preflight' "$tmp/task-list"
grep -q '╰── config.tmux.config' "$tmp/task-list"
grep -q '    ├── config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.config' "$tmp/task-list"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 3 task actions' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -q 'Set up tmux' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
grep -q 'Set up tmux' "$tmp/task-tmux"
grep -q 'Would install TPM' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
sh "$runner" --task config.tmux --skip config.tmux.tpm --dry-run > "$tmp/task-tmux-no-tpm"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-no-tpm"
if grep -q 'Would install TPM' "$tmp/task-tmux-no-tpm"; then
	printf 'Skipped TPM task was executed.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux.config --dry-run > "$tmp/task-tmux-config"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-config"
if grep -q 'Would install TPM' "$tmp/task-tmux-config"; then
	printf 'Selecting the config leaf unexpectedly ran TPM.\n' >&2
	exit 1
fi
sh "$runner" --task environment.set-shell --dry-run > "$tmp/task-shell"
grep -q 'Dry run: set the login shell to Fish' "$tmp/task-shell"
if sh "$runner" --task config.fish --skip environment.install-fish --dry-run > /dev/null 2>&1; then
	printf 'A task with an explicitly skipped dependency should fail.\n' >&2
	exit 1
fi
if sh "$runner" --group config > /dev/null 2>&1; then
	printf 'Removed --group option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --skip-tpm > /dev/null 2>&1; then
	printf 'Removed --skip-tpm option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi
printf 'Task runner tests passed.\n'
 "$tmp/task-list"
grep -q '├── environment.preflight' "$tmp/task-list"
grep -q '╰── config.tmux.config' "$tmp/task-list"
grep -q '    ├── config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.config' "$tmp/task-list"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 3 task actions' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -q 'Set up tmux' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
grep -q 'Set up tmux' "$tmp/task-tmux"
grep -q 'Would install TPM' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
sh "$runner" --task config.tmux --skip config.tmux.tpm --dry-run > "$tmp/task-tmux-no-tpm"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-no-tpm"
if grep -q 'Would install TPM' "$tmp/task-tmux-no-tpm"; then
	printf 'Skipped TPM task was executed.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux.config --dry-run > "$tmp/task-tmux-config"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-config"
if grep -q 'Would install TPM' "$tmp/task-tmux-config"; then
	printf 'Selecting the config leaf unexpectedly ran TPM.\n' >&2
	exit 1
fi
sh "$runner" --task environment.set-shell --dry-run > "$tmp/task-shell"
grep -q 'Dry run: set the login shell to Fish' "$tmp/task-shell"
if sh "$runner" --task config.fish --skip environment.install-fish --dry-run > /dev/null 2>&1; then
	printf 'A task with an explicitly skipped dependency should fail.\n' >&2
	exit 1
fi
if sh "$runner" --group config > /dev/null 2>&1; then
	printf 'Removed --group option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --skip-tpm > /dev/null 2>&1; then
	printf 'Removed --skip-tpm option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi
printf 'Task runner tests passed.\n'
 "$tmp/task-list"
grep -q '^│                           configurationsgrep -q '├── environment.preflight' "$tmp/task-list"
grep -q '╰── config.tmux.config' "$tmp/task-list"
grep -q '    ├── config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.config' "$tmp/task-list"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 3 task actions' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -q 'Set up tmux' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
grep -q 'Set up tmux' "$tmp/task-tmux"
grep -q 'Would install TPM' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
sh "$runner" --task config.tmux --skip config.tmux.tpm --dry-run > "$tmp/task-tmux-no-tpm"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-no-tpm"
if grep -q 'Would install TPM' "$tmp/task-tmux-no-tpm"; then
	printf 'Skipped TPM task was executed.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux.config --dry-run > "$tmp/task-tmux-config"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-config"
if grep -q 'Would install TPM' "$tmp/task-tmux-config"; then
	printf 'Selecting the config leaf unexpectedly ran TPM.\n' >&2
	exit 1
fi
sh "$runner" --task environment.set-shell --dry-run > "$tmp/task-shell"
grep -q 'Dry run: set the login shell to Fish' "$tmp/task-shell"
if sh "$runner" --task config.fish --skip environment.install-fish --dry-run > /dev/null 2>&1; then
	printf 'A task with an explicitly skipped dependency should fail.\n' >&2
	exit 1
fi
if sh "$runner" --group config > /dev/null 2>&1; then
	printf 'Removed --group option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --skip-tpm > /dev/null 2>&1; then
	printf 'Removed --skip-tpm option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi
printf 'Task runner tests passed.\n'
 "$tmp/task-list"
grep -q '^│                           configurations
grep -q '├── environment.preflight' "$tmp/task-list"
grep -q '╰── config.tmux.config' "$tmp/task-list"
grep -q '    ├── config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.config' "$tmp/task-list"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 3 task actions' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -q 'Set up tmux' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
grep -q 'Set up tmux' "$tmp/task-tmux"
grep -q 'Would install TPM' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
sh "$runner" --task config.tmux --skip config.tmux.tpm --dry-run > "$tmp/task-tmux-no-tpm"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-no-tpm"
if grep -q 'Would install TPM' "$tmp/task-tmux-no-tpm"; then
	printf 'Skipped TPM task was executed.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux.config --dry-run > "$tmp/task-tmux-config"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-config"
if grep -q 'Would install TPM' "$tmp/task-tmux-config"; then
	printf 'Selecting the config leaf unexpectedly ran TPM.\n' >&2
	exit 1
fi
sh "$runner" --task environment.set-shell --dry-run > "$tmp/task-shell"
grep -q 'Dry run: set the login shell to Fish' "$tmp/task-shell"
if sh "$runner" --task config.fish --skip environment.install-fish --dry-run > /dev/null 2>&1; then
	printf 'A task with an explicitly skipped dependency should fail.\n' >&2
	exit 1
fi
if sh "$runner" --group config > /dev/null 2>&1; then
	printf 'Removed --group option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --skip-tpm > /dev/null 2>&1; then
	printf 'Removed --skip-tpm option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi
printf 'Task runner tests passed.\n'
 "$tmp/task-list"
grep -q '├── environment.preflight' "$tmp/task-list"
grep -q '╰── config.tmux.config' "$tmp/task-list"
grep -q '    ├── config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.config' "$tmp/task-list"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 3 task actions' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -q 'Set up tmux' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
grep -q 'Set up tmux' "$tmp/task-tmux"
grep -q 'Would install TPM' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
sh "$runner" --task config.tmux --skip config.tmux.tpm --dry-run > "$tmp/task-tmux-no-tpm"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-no-tpm"
if grep -q 'Would install TPM' "$tmp/task-tmux-no-tpm"; then
	printf 'Skipped TPM task was executed.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux.config --dry-run > "$tmp/task-tmux-config"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-config"
if grep -q 'Would install TPM' "$tmp/task-tmux-config"; then
	printf 'Selecting the config leaf unexpectedly ran TPM.\n' >&2
	exit 1
fi
sh "$runner" --task environment.set-shell --dry-run > "$tmp/task-shell"
grep -q 'Dry run: set the login shell to Fish' "$tmp/task-shell"
if sh "$runner" --task config.fish --skip environment.install-fish --dry-run > /dev/null 2>&1; then
	printf 'A task with an explicitly skipped dependency should fail.\n' >&2
	exit 1
fi
if sh "$runner" --group config > /dev/null 2>&1; then
	printf 'Removed --group option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --skip-tpm > /dev/null 2>&1; then
	printf 'Removed --skip-tpm option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi
printf 'Task runner tests passed.\n'
 "$tmp/task-list"
grep -q '├── environment.preflight' "$tmp/task-list"
grep -q '╰── config.tmux.config' "$tmp/task-list"
grep -q '    ├── config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.config' "$tmp/task-list"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 3 task actions' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -q 'Set up tmux' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
grep -q 'Set up tmux' "$tmp/task-tmux"
grep -q 'Would install TPM' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
sh "$runner" --task config.tmux --skip config.tmux.tpm --dry-run > "$tmp/task-tmux-no-tpm"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-no-tpm"
if grep -q 'Would install TPM' "$tmp/task-tmux-no-tpm"; then
	printf 'Skipped TPM task was executed.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux.config --dry-run > "$tmp/task-tmux-config"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-config"
if grep -q 'Would install TPM' "$tmp/task-tmux-config"; then
	printf 'Selecting the config leaf unexpectedly ran TPM.\n' >&2
	exit 1
fi
sh "$runner" --task environment.set-shell --dry-run > "$tmp/task-shell"
grep -q 'Dry run: set the login shell to Fish' "$tmp/task-shell"
if sh "$runner" --task config.fish --skip environment.install-fish --dry-run > /dev/null 2>&1; then
	printf 'A task with an explicitly skipped dependency should fail.\n' >&2
	exit 1
fi
if sh "$runner" --group config > /dev/null 2>&1; then
	printf 'Removed --group option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --skip-tpm > /dev/null 2>&1; then
	printf 'Removed --skip-tpm option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi
printf 'Task runner tests passed.\n'
 "$tmp/task-list"
grep -q '^│                           configurations
grep -q '├── environment.preflight' "$tmp/task-list"
grep -q '╰── config.tmux.config' "$tmp/task-list"
grep -q '    ├── config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.config' "$tmp/task-list"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 3 task actions' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -q 'Set up tmux' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
grep -q 'Set up tmux' "$tmp/task-tmux"
grep -q 'Would install TPM' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
sh "$runner" --task config.tmux --skip config.tmux.tpm --dry-run > "$tmp/task-tmux-no-tpm"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-no-tpm"
if grep -q 'Would install TPM' "$tmp/task-tmux-no-tpm"; then
	printf 'Skipped TPM task was executed.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux.config --dry-run > "$tmp/task-tmux-config"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-config"
if grep -q 'Would install TPM' "$tmp/task-tmux-config"; then
	printf 'Selecting the config leaf unexpectedly ran TPM.\n' >&2
	exit 1
fi
sh "$runner" --task environment.set-shell --dry-run > "$tmp/task-shell"
grep -q 'Dry run: set the login shell to Fish' "$tmp/task-shell"
if sh "$runner" --task config.fish --skip environment.install-fish --dry-run > /dev/null 2>&1; then
	printf 'A task with an explicitly skipped dependency should fail.\n' >&2
	exit 1
fi
if sh "$runner" --group config > /dev/null 2>&1; then
	printf 'Removed --group option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --skip-tpm > /dev/null 2>&1; then
	printf 'Removed --skip-tpm option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi
printf 'Task runner tests passed.\n'
 "$tmp/task-list"
grep -q '├── environment.preflight' "$tmp/task-list"
grep -q '╰── config.tmux.config' "$tmp/task-list"
grep -q '    ├── config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.config' "$tmp/task-list"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 3 task actions' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -q 'Set up tmux' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
grep -q 'Set up tmux' "$tmp/task-tmux"
grep -q 'Would install TPM' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
sh "$runner" --task config.tmux --skip config.tmux.tpm --dry-run > "$tmp/task-tmux-no-tpm"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-no-tpm"
if grep -q 'Would install TPM' "$tmp/task-tmux-no-tpm"; then
	printf 'Skipped TPM task was executed.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux.config --dry-run > "$tmp/task-tmux-config"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-config"
if grep -q 'Would install TPM' "$tmp/task-tmux-config"; then
	printf 'Selecting the config leaf unexpectedly ran TPM.\n' >&2
	exit 1
fi
sh "$runner" --task environment.set-shell --dry-run > "$tmp/task-shell"
grep -q 'Dry run: set the login shell to Fish' "$tmp/task-shell"
if sh "$runner" --task config.fish --skip environment.install-fish --dry-run > /dev/null 2>&1; then
	printf 'A task with an explicitly skipped dependency should fail.\n' >&2
	exit 1
fi
if sh "$runner" --group config > /dev/null 2>&1; then
	printf 'Removed --group option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --skip-tpm > /dev/null 2>&1; then
	printf 'Removed --skip-tpm option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi
printf 'Task runner tests passed.\n'
 "$tmp/task-list"
grep -q '├── environment.preflight' "$tmp/task-list"
grep -q '╰── config.tmux.config' "$tmp/task-list"
grep -q '    ├── config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.config' "$tmp/task-list"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 3 task actions' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -q 'Set up tmux' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
grep -q 'Set up tmux' "$tmp/task-tmux"
grep -q 'Would install TPM' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
sh "$runner" --task config.tmux --skip config.tmux.tpm --dry-run > "$tmp/task-tmux-no-tpm"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-no-tpm"
if grep -q 'Would install TPM' "$tmp/task-tmux-no-tpm"; then
	printf 'Skipped TPM task was executed.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux.config --dry-run > "$tmp/task-tmux-config"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-config"
if grep -q 'Would install TPM' "$tmp/task-tmux-config"; then
	printf 'Selecting the config leaf unexpectedly ran TPM.\n' >&2
	exit 1
fi
sh "$runner" --task environment.set-shell --dry-run > "$tmp/task-shell"
grep -q 'Dry run: set the login shell to Fish' "$tmp/task-shell"
if sh "$runner" --task config.fish --skip environment.install-fish --dry-run > /dev/null 2>&1; then
	printf 'A task with an explicitly skipped dependency should fail.\n' >&2
	exit 1
fi
if sh "$runner" --group config > /dev/null 2>&1; then
	printf 'Removed --group option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --skip-tpm > /dev/null 2>&1; then
	printf 'Removed --skip-tpm option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi
printf 'Task runner tests passed.\n'
 "$tmp/task-list"
grep -q '^│                           configurations
grep -q '├── environment.preflight' "$tmp/task-list"
grep -q '╰── config.tmux.config' "$tmp/task-list"
grep -q '    ├── config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.config' "$tmp/task-list"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 3 task actions' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -q 'Set up tmux' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
grep -q 'Set up tmux' "$tmp/task-tmux"
grep -q 'Would install TPM' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
sh "$runner" --task config.tmux --skip config.tmux.tpm --dry-run > "$tmp/task-tmux-no-tpm"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-no-tpm"
if grep -q 'Would install TPM' "$tmp/task-tmux-no-tpm"; then
	printf 'Skipped TPM task was executed.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux.config --dry-run > "$tmp/task-tmux-config"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-config"
if grep -q 'Would install TPM' "$tmp/task-tmux-config"; then
	printf 'Selecting the config leaf unexpectedly ran TPM.\n' >&2
	exit 1
fi
sh "$runner" --task environment.set-shell --dry-run > "$tmp/task-shell"
grep -q 'Dry run: set the login shell to Fish' "$tmp/task-shell"
if sh "$runner" --task config.fish --skip environment.install-fish --dry-run > /dev/null 2>&1; then
	printf 'A task with an explicitly skipped dependency should fail.\n' >&2
	exit 1
fi
if sh "$runner" --group config > /dev/null 2>&1; then
	printf 'Removed --group option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --skip-tpm > /dev/null 2>&1; then
	printf 'Removed --skip-tpm option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi
printf 'Task runner tests passed.\n'
 "$tmp/task-list"
grep -q '├── environment.preflight' "$tmp/task-list"
grep -q '╰── config.tmux.config' "$tmp/task-list"
grep -q '    ├── config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.config' "$tmp/task-list"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 3 task actions' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -q 'Set up tmux' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
grep -q 'Set up tmux' "$tmp/task-tmux"
grep -q 'Would install TPM' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
sh "$runner" --task config.tmux --skip config.tmux.tpm --dry-run > "$tmp/task-tmux-no-tpm"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-no-tpm"
if grep -q 'Would install TPM' "$tmp/task-tmux-no-tpm"; then
	printf 'Skipped TPM task was executed.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux.config --dry-run > "$tmp/task-tmux-config"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-config"
if grep -q 'Would install TPM' "$tmp/task-tmux-config"; then
	printf 'Selecting the config leaf unexpectedly ran TPM.\n' >&2
	exit 1
fi
sh "$runner" --task environment.set-shell --dry-run > "$tmp/task-shell"
grep -q 'Dry run: set the login shell to Fish' "$tmp/task-shell"
if sh "$runner" --task config.fish --skip environment.install-fish --dry-run > /dev/null 2>&1; then
	printf 'A task with an explicitly skipped dependency should fail.\n' >&2
	exit 1
fi
if sh "$runner" --group config > /dev/null 2>&1; then
	printf 'Removed --group option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --skip-tpm > /dev/null 2>&1; then
	printf 'Removed --skip-tpm option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi
printf 'Task runner tests passed.\n'
 "$tmp/task-list"
grep -q '^│                           configurationsgrep -q '├── environment.preflight' "$tmp/task-list"
grep -q '╰── config.tmux.config' "$tmp/task-list"
grep -q '    ├── config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.config' "$tmp/task-list"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 3 task actions' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -q 'Set up tmux' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
grep -q 'Set up tmux' "$tmp/task-tmux"
grep -q 'Would install TPM' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
sh "$runner" --task config.tmux --skip config.tmux.tpm --dry-run > "$tmp/task-tmux-no-tpm"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-no-tpm"
if grep -q 'Would install TPM' "$tmp/task-tmux-no-tpm"; then
	printf 'Skipped TPM task was executed.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux.config --dry-run > "$tmp/task-tmux-config"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-config"
if grep -q 'Would install TPM' "$tmp/task-tmux-config"; then
	printf 'Selecting the config leaf unexpectedly ran TPM.\n' >&2
	exit 1
fi
sh "$runner" --task environment.set-shell --dry-run > "$tmp/task-shell"
grep -q 'Dry run: set the login shell to Fish' "$tmp/task-shell"
if sh "$runner" --task config.fish --skip environment.install-fish --dry-run > /dev/null 2>&1; then
	printf 'A task with an explicitly skipped dependency should fail.\n' >&2
	exit 1
fi
if sh "$runner" --group config > /dev/null 2>&1; then
	printf 'Removed --group option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --skip-tpm > /dev/null 2>&1; then
	printf 'Removed --skip-tpm option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi
printf 'Task runner tests passed.\n'
 "$tmp/task-list"
grep -q '^│                           configurations
grep -q '├── environment.preflight' "$tmp/task-list"
grep -q '╰── config.tmux.config' "$tmp/task-list"
grep -q '    ├── config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.config' "$tmp/task-list"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 3 task actions' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -q 'Set up tmux' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
grep -q 'Set up tmux' "$tmp/task-tmux"
grep -q 'Would install TPM' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
sh "$runner" --task config.tmux --skip config.tmux.tpm --dry-run > "$tmp/task-tmux-no-tpm"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-no-tpm"
if grep -q 'Would install TPM' "$tmp/task-tmux-no-tpm"; then
	printf 'Skipped TPM task was executed.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux.config --dry-run > "$tmp/task-tmux-config"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-config"
if grep -q 'Would install TPM' "$tmp/task-tmux-config"; then
	printf 'Selecting the config leaf unexpectedly ran TPM.\n' >&2
	exit 1
fi
sh "$runner" --task environment.set-shell --dry-run > "$tmp/task-shell"
grep -q 'Dry run: set the login shell to Fish' "$tmp/task-shell"
if sh "$runner" --task config.fish --skip environment.install-fish --dry-run > /dev/null 2>&1; then
	printf 'A task with an explicitly skipped dependency should fail.\n' >&2
	exit 1
fi
if sh "$runner" --group config > /dev/null 2>&1; then
	printf 'Removed --group option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --skip-tpm > /dev/null 2>&1; then
	printf 'Removed --skip-tpm option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi
printf 'Task runner tests passed.\n'
 "$tmp/task-list"
grep -q '├── environment.preflight' "$tmp/task-list"
grep -q '╰── config.tmux.config' "$tmp/task-list"
grep -q '    ├── config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.config' "$tmp/task-list"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 3 task actions' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -q 'Set up tmux' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
grep -q 'Set up tmux' "$tmp/task-tmux"
grep -q 'Would install TPM' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
sh "$runner" --task config.tmux --skip config.tmux.tpm --dry-run > "$tmp/task-tmux-no-tpm"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-no-tpm"
if grep -q 'Would install TPM' "$tmp/task-tmux-no-tpm"; then
	printf 'Skipped TPM task was executed.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux.config --dry-run > "$tmp/task-tmux-config"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-config"
if grep -q 'Would install TPM' "$tmp/task-tmux-config"; then
	printf 'Selecting the config leaf unexpectedly ran TPM.\n' >&2
	exit 1
fi
sh "$runner" --task environment.set-shell --dry-run > "$tmp/task-shell"
grep -q 'Dry run: set the login shell to Fish' "$tmp/task-shell"
if sh "$runner" --task config.fish --skip environment.install-fish --dry-run > /dev/null 2>&1; then
	printf 'A task with an explicitly skipped dependency should fail.\n' >&2
	exit 1
fi
if sh "$runner" --group config > /dev/null 2>&1; then
	printf 'Removed --group option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --skip-tpm > /dev/null 2>&1; then
	printf 'Removed --skip-tpm option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi
printf 'Task runner tests passed.\n'
 "$tmp/task-list"
grep -q '├── environment.preflight' "$tmp/task-list"
grep -q '╰── config.tmux.config' "$tmp/task-list"
grep -q '    ├── config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.config' "$tmp/task-list"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 3 task actions' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -q 'Set up tmux' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
grep -q 'Set up tmux' "$tmp/task-tmux"
grep -q 'Would install TPM' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
sh "$runner" --task config.tmux --skip config.tmux.tpm --dry-run > "$tmp/task-tmux-no-tpm"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-no-tpm"
if grep -q 'Would install TPM' "$tmp/task-tmux-no-tpm"; then
	printf 'Skipped TPM task was executed.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux.config --dry-run > "$tmp/task-tmux-config"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-config"
if grep -q 'Would install TPM' "$tmp/task-tmux-config"; then
	printf 'Selecting the config leaf unexpectedly ran TPM.\n' >&2
	exit 1
fi
sh "$runner" --task environment.set-shell --dry-run > "$tmp/task-shell"
grep -q 'Dry run: set the login shell to Fish' "$tmp/task-shell"
if sh "$runner" --task config.fish --skip environment.install-fish --dry-run > /dev/null 2>&1; then
	printf 'A task with an explicitly skipped dependency should fail.\n' >&2
	exit 1
fi
if sh "$runner" --group config > /dev/null 2>&1; then
	printf 'Removed --group option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --skip-tpm > /dev/null 2>&1; then
	printf 'Removed --skip-tpm option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi
printf 'Task runner tests passed.\n'
 "$tmp/task-list"
grep -q '^│                           configurations
grep -q '├── environment.preflight' "$tmp/task-list"
grep -q '╰── config.tmux.config' "$tmp/task-list"
grep -q '    ├── config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.config' "$tmp/task-list"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 3 task actions' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -q 'Set up tmux' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
grep -q 'Set up tmux' "$tmp/task-tmux"
grep -q 'Would install TPM' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
sh "$runner" --task config.tmux --skip config.tmux.tpm --dry-run > "$tmp/task-tmux-no-tpm"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-no-tpm"
if grep -q 'Would install TPM' "$tmp/task-tmux-no-tpm"; then
	printf 'Skipped TPM task was executed.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux.config --dry-run > "$tmp/task-tmux-config"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-config"
if grep -q 'Would install TPM' "$tmp/task-tmux-config"; then
	printf 'Selecting the config leaf unexpectedly ran TPM.\n' >&2
	exit 1
fi
sh "$runner" --task environment.set-shell --dry-run > "$tmp/task-shell"
grep -q 'Dry run: set the login shell to Fish' "$tmp/task-shell"
if sh "$runner" --task config.fish --skip environment.install-fish --dry-run > /dev/null 2>&1; then
	printf 'A task with an explicitly skipped dependency should fail.\n' >&2
	exit 1
fi
if sh "$runner" --group config > /dev/null 2>&1; then
	printf 'Removed --group option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --skip-tpm > /dev/null 2>&1; then
	printf 'Removed --skip-tpm option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi
printf 'Task runner tests passed.\n'
 "$tmp/task-list"
grep -q '├── environment.preflight' "$tmp/task-list"
grep -q '╰── config.tmux.config' "$tmp/task-list"
grep -q '    ├── config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.tpm' "$tmp/task-list"
grep -q 'config.tmux.config' "$tmp/task-list"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 3 task actions' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -q 'Set up tmux' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
grep -q 'Set up tmux' "$tmp/task-tmux"
grep -q 'Would install TPM' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
sh "$runner" --task config.tmux --skip config.tmux.tpm --dry-run > "$tmp/task-tmux-no-tpm"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-no-tpm"
if grep -q 'Would install TPM' "$tmp/task-tmux-no-tpm"; then
	printf 'Skipped TPM task was executed.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux.config --dry-run > "$tmp/task-tmux-config"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-config"
if grep -q 'Would install TPM' "$tmp/task-tmux-config"; then
	printf 'Selecting the config leaf unexpectedly ran TPM.\n' >&2
	exit 1
fi
sh "$runner" --task environment.set-shell --dry-run > "$tmp/task-shell"
grep -q 'Dry run: set the login shell to Fish' "$tmp/task-shell"
if sh "$runner" --task config.fish --skip environment.install-fish --dry-run > /dev/null 2>&1; then
	printf 'A task with an explicitly skipped dependency should fail.\n' >&2
	exit 1
fi
if sh "$runner" --group config > /dev/null 2>&1; then
	printf 'Removed --group option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --skip-tpm > /dev/null 2>&1; then
	printf 'Removed --skip-tpm option should be rejected.\n' >&2
	exit 1
fi
if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi
printf 'Task runner tests passed.\n'
