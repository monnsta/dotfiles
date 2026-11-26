#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
source_installer=$script_dir/deploy-config.sh
source_ui=$script_dir/ui.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM

repo=$tmp/repo
home=$tmp/home
mkdir -p "$repo/install" "$repo/config/demo" "$repo/config/tmux" "$repo/config/fish" "$repo/platform/linux/config/demo" "$repo/home/.local/bin" "$home/Downloads"
# Match the installer, which canonicalizes its repository root with pwd -P.
repo=$(CDPATH= cd -- "$repo" && pwd -P)
cp "$source_installer" "$repo/install/install.sh"
cp "$source_ui" "$repo/install/ui.sh"

printf 'shared\n' > "$repo/config/demo/shared.conf"
printf 'tmux config\n' > "$repo/config/tmux/tmux.conf"
printf 'fish config\n' > "$repo/config/fish/config.fish"
printf 'linux override\n' > "$repo/platform/linux/config/demo/shared.conf"
printf 'overlay only\n' > "$repo/platform/linux/config/demo/linux.conf"
printf 'home file\n' > "$repo/home/.local/bin/demo"
printf 'keep me\n' > "$home/Downloads/keep.txt"

run_installer() {
	HOME=$home XDG_CONFIG_HOME=$home/config XDG_STATE_HOME=$home/state \
		PREFIX= sh "$repo/install/install.sh" --platform linux "$@"
}

run_installer --dry-run > "$tmp/dry-run.log"
[ ! -e "$home/config/demo/shared.conf" ]
[ ! -e "$home/state" ]
grep -q 'Dry run complete' "$tmp/dry-run.log"

run_installer --non-interactive > "$tmp/first-run.log"
[ "$(readlink "$home/config/demo/shared.conf")" = "$repo/platform/linux/config/demo/shared.conf" ]
[ "$(readlink "$home/config/demo/linux.conf")" = "$repo/platform/linux/config/demo/linux.conf" ]
[ "$(readlink "$home/.local/bin/demo")" = "$repo/home/.local/bin/demo" ]
[ "$(cat "$home/config/demo/shared.conf")" = 'linux override' ]

run_installer --non-interactive > "$tmp/second-run.log"
grep -q 'Already linked' "$tmp/second-run.log"

run_installer --component fish --non-interactive > "$tmp/fish-only.log"
[ -L "$home/config/fish/config.fish" ]
grep -q 'tmux/tmux.conf' "$home/state/dotfiles/managed-links"

run_installer --component demo --non-interactive > "$tmp/demo-only.log"
[ -L "$home/config/demo/shared.conf" ]
if run_installer --component missing --dry-run > "$tmp/missing-component.log" 2>&1; then
	printf 'An unknown configuration component should be rejected.\n' >&2
	exit 1
fi

for target_platform in macos freebsd openbsd; do
	HOME=$home XDG_CONFIG_HOME=$home/config XDG_STATE_HOME=$home/state PREFIX= \
		sh "$repo/install/install.sh" --platform "$target_platform" --task config.fish --dry-run > "$tmp/$target_platform.log"
	grep -q "Platform: $target_platform" "$tmp/$target_platform.log"
	grep -q 'Deploy Fish configuration' "$tmp/$target_platform.log"
done

printf 'user content\n' > "$home/config/demo/conflict.conf"
printf 'repo content\n' > "$repo/config/demo/conflict.conf"
printf 'new config\n' > "$repo/config/demo/new-file.conf"
if run_installer --non-interactive > "$tmp/conflict.log" 2>&1; then
	printf 'Expected an unmanaged conflict to stop deployment.\n' >&2
	exit 1
fi
[ "$(cat "$home/config/demo/conflict.conf")" = 'user content' ]
[ ! -e "$home/config/demo/new-file.conf" ]
grep -q 'no files were changed' "$tmp/conflict.log"

run_installer --non-interactive --backup-and-replace > "$tmp/backup.log"
[ -L "$home/config/demo/conflict.conf" ]
[ -L "$home/config/demo/new-file.conf" ]
[ "$(cat "$home/config/demo/conflict.conf")" = 'repo content' ]
[ "$(cat "$home/Downloads/keep.txt")" = 'keep me' ]
find "$home/state/dotfiles/backups" -type f -name conflict.conf | grep -q .


interactive_repo=$tmp/interactive-repo
interactive_home=$tmp/interactive-home
mkdir -p "$interactive_repo/install" "$interactive_repo/config/demo" "$interactive_home/config/demo"
interactive_repo=$(CDPATH= cd -- "$interactive_repo" && pwd -P)
cp "$source_installer" "$interactive_repo/install/install.sh"
cp "$source_ui" "$interactive_repo/install/ui.sh"
printf 'a config\n' > "$interactive_repo/config/demo/a.conf"
printf 'b config\n' > "$interactive_repo/config/demo/b.conf"
printf 'user a\n' > "$interactive_home/config/demo/a.conf"
printf 'user b\n' > "$interactive_home/config/demo/b.conf"

python3 - "$interactive_repo/install/install.sh" "$interactive_repo" "$interactive_home" <<'PY'
import errno
import os
import pty
import select
import subprocess
import sys

installer, repo, home = sys.argv[1:]
environment = os.environ.copy()
environment.update({
	"HOME": home,
	"XDG_CONFIG_HOME": os.path.join(home, "config"),
	"XDG_STATE_HOME": os.path.join(home, "state"),
	"PREFIX": "",
	"TERM": "xterm-256color",
})

master, slave = pty.openpty()
process = subprocess.Popen(
	["sh", installer, "--platform", "linux"],
	stdin=slave,
	stdout=slave,
	stderr=slave,
	env=environment,
)
os.close(slave)

output = bytearray()
answers = 0
prompt = b"Back up and replace? [y/N] "

try:
	while process.poll() is None:
		readable, _, _ = select.select([master], [], [], 0.1)
		if not readable:
			continue
		try:
			chunk = os.read(master, 4096)
		except OSError as error:
			if error.errno == errno.EIO:
				break
			raise
		if not chunk:
			break
		output.extend(chunk)
		prompt_count = output.count(prompt)
		while answers < prompt_count:
			os.write(master, b"y\n")
			answers += 1
	return_code = process.wait(timeout=5)
finally:
	os.close(master)

if return_code != 0 or answers != 2 or b"\x1b[" not in output:
	sys.stderr.write("Interactive installer did not prompt for both conflicts with terminal colors.\n")
	sys.stderr.buffer.write(output)
	sys.exit(1)

no_color_environment = environment.copy()
no_color_environment["NO_COLOR"] = "1"
master, slave = pty.openpty()
process = subprocess.Popen(
	["sh", "-c", '. "$1"; ui_init; ui_success "NO_COLOR test"', "sh", os.path.join(repo, "install", "ui.sh")],
	stdin=slave,
	stdout=slave,
	stderr=slave,
	env=no_color_environment,
)
os.close(slave)
no_color_output = bytearray()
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
		no_color_output.extend(chunk)
finally:
	os.close(master)
if process.wait(timeout=5) != 0 or b"\x1b[" in no_color_output:
	sys.stderr.write("NO_COLOR did not disable terminal colors.\n")
	sys.stderr.buffer.write(no_color_output)
	sys.exit(1)

for name in ("a.conf", "b.conf"):
	destination = os.path.join(home, "config", "demo", name)
	expected_source = os.path.join(repo, "config", "demo", name)
	if not os.path.islink(destination) or os.readlink(destination) != expected_source:
		sys.stderr.write("Interactive installer did not deploy " + name + ".\n")
		sys.stderr.buffer.write(output)
		sys.exit(1)
PY

backup_count=$(find "$interactive_home/state/dotfiles/backups" -type f | wc -l | tr -d ' ')
[ "$backup_count" -eq 2 ]

printf 'Installer tests passed.\n'
