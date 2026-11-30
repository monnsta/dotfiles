#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
install_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
source_installer=$install_root/actions/deploy-config.sh
source_ui=$install_root/lib/ui.sh
source_backup=$install_root/lib/backup.sh
tmp=$(mktemp -d)
phase=initialization
cleanup_test() {
	status=$?
	if [ "$status" -ne 0 ]; then
		printf 'Installer test failed during: %s\n' "$phase" >&2
	fi
	rm -rf "$tmp"
	exit "$status"
}
trap cleanup_test EXIT
trap 'exit 1' HUP INT TERM

phase=installer-ui
sh "$install_root/tests/test-ui.sh"

repo=$tmp/repo
home=$tmp/home
mkdir -p "$repo/install/actions" "$repo/install/lib" "$repo/config/demo" "$repo/config/tmux" "$repo/config/fish" "$repo/config/fish/conf.d" "$repo/platform/linux/config/demo" "$repo/platform/termux/config/fish/conf.d" "$repo/home/.local/bin" "$home/Downloads"
# Match the installer, which canonicalizes its repository root with pwd -P.
repo=$(CDPATH= cd -- "$repo" && pwd -P)
cp "$source_installer" "$repo/install/actions/deploy-config.sh"
cp "$source_ui" "$repo/install/lib/ui.sh"
cp "$source_backup" "$repo/install/lib/backup.sh"

printf 'shared\n' > "$repo/config/demo/shared.conf"
printf 'tmux config\n' > "$repo/config/tmux/tmux.conf"
printf 'fish config\n' > "$repo/config/fish/config.fish"
printf 'chroot startup\n' > "$repo/config/fish/conf.d/00-termux-chroot.fish"
printf 'termux chroot startup\n' > "$repo/platform/termux/config/fish/conf.d/00-termux-chroot.fish"
printf 'stale config\n' > "$repo/config/demo/stale.conf"
printf 'linux override\n' > "$repo/platform/linux/config/demo/shared.conf"
printf 'overlay only\n' > "$repo/platform/linux/config/demo/linux.conf"
printf 'home file\n' > "$repo/home/.local/bin/demo"
printf 'keep me\n' > "$home/Downloads/keep.txt"

run_installer() {
	HOME=$home XDG_CONFIG_HOME=$home/config XDG_STATE_HOME=$home/state \
		PREFIX= sh "$repo/install/actions/deploy-config.sh" --platform linux "$@"
}

assert_relative_link() {
	case "$(readlink "$1")" in
		/*)
			printf 'Expected a relative symlink target: %s -> %s\n' "$1" "$(readlink "$1")" >&2
			exit 1
			;;
	esac
}

phase=initial-deployment
run_installer --dry-run > "$tmp/dry-run.log"
[ ! -e "$home/config/demo/shared.conf" ]
[ ! -e "$home/state/dotfiles/managed-links" ]
if ! grep -q 'Dry run' "$tmp/dry-run.log" || ! grep -q 'complete\.' "$tmp/dry-run.log"; then
	printf 'Dry-run completion message was missing. Output follows:\n' >&2
	cat "$tmp/dry-run.log" >&2
	exit 1
fi

run_installer --non-interactive > "$tmp/first-run.log"
assert_relative_link "$home/config/demo/shared.conf"
[ "$(cat "$home/config/demo/shared.conf")" = 'linux override' ]
assert_relative_link "$home/config/demo/linux.conf"
[ "$(cat "$home/config/demo/linux.conf")" = 'overlay only' ]
assert_relative_link "$home/.local/bin/demo"
[ "$(cat "$home/.local/bin/demo")" = 'home file' ]
[ "$(cat "$home/config/demo/shared.conf")" = 'linux override' ]
[ -L "$home/config/fish/conf.d/00-termux-chroot.fish" ]

run_installer --non-interactive > "$tmp/second-run.log"
grep -q 'Already linked' "$tmp/second-run.log"
[ -L "$home/config/demo/stale.conf" ]

printf 'updated linux override\n' > "$repo/platform/linux/config/demo/shared.conf"
[ "$(cat "$home/config/demo/shared.conf")" = 'updated linux override' ]
printf 'new config\n' > "$repo/config/demo/added.conf"
phase=component-reconciliation
run_installer --component demo --non-interactive > "$tmp/demo-add.log"
[ -L "$home/config/demo/added.conf" ] || {
	printf 'Adding a repo config file did not create its managed symlink.\n' >&2
	exit 1
}

rm "$repo/config/demo/stale.conf"
run_installer --component demo --dry-run > "$tmp/demo-delete-dry-run.log"
grep -q 'Remove stale managed link:' "$tmp/demo-delete-dry-run.log"
grep -q 'stale.conf' "$tmp/demo-delete-dry-run.log"
[ -L "$home/config/demo/stale.conf" ] || {
	printf 'Dry-run refresh removed a stale link.\n' >&2
	exit 1
}
run_installer --component demo --non-interactive > "$tmp/demo-refresh.log"
[ ! -e "$home/config/demo/stale.conf" ] && [ ! -L "$home/config/demo/stale.conf" ] || {
	printf 'Deleting a repo config file did not remove its managed symlink.\n' >&2
	exit 1
}

if ! awk -F "\t" '$2 == "demo/shared.conf" { found=1 } END { exit !found }' "$home/state/dotfiles/managed-links"; then
	printf "Demo deployment did not record its managed link. Manifest follows:\\n" >&2
	cat "$home/state/dotfiles/managed-links" >&2
	exit 1
fi

run_installer --component fish --non-interactive > "$tmp/fish-only.log"
[ -L "$home/config/fish/config.fish" ]
if ! awk -F "\t" '$2 == "demo/shared.conf" { found=1 } END { exit !found }' "$home/state/dotfiles/managed-links"; then
	printf "Fish-only deployment discarded an unrelated managed entry. Manifest follows:\\n" >&2
	cat "$home/state/dotfiles/managed-links" >&2
	exit 1
fi

run_installer --component demo --non-interactive > "$tmp/demo-only.log"
[ -L "$home/config/demo/shared.conf" ]
run_installer --component fish --include fish/conf.d/00-termux-chroot.fish --remove-managed --dry-run > "$tmp/remove-chroot-dry-run.log"
grep -q 'Remove managed link:' "$tmp/remove-chroot-dry-run.log"
[ -L "$home/config/fish/conf.d/00-termux-chroot.fish" ]
run_installer --component fish --include fish/conf.d/00-termux-chroot.fish --remove-managed > "$tmp/remove-chroot.log"
[ ! -e "$home/config/fish/conf.d/00-termux-chroot.fish" ]
[ -L "$home/config/fish/config.fish" ]
grep -q 'demo/shared.conf' "$home/state/dotfiles/managed-links"

phase=legacy-chroot-cleanup
legacy_chroot_link=$home/config/fish/conf.d/00-termux-chroot.fish
legacy_chroot_target=/home/Projects/0/dotfiles/platform/termux/config/fish/conf.d/00-termux-chroot.fish
ln -s "$legacy_chroot_target" "$legacy_chroot_link"
run_termux_chroot_cleanup() {
	HOME=$home XDG_CONFIG_HOME=$home/config XDG_STATE_HOME=$home/state \
		PREFIX= sh "$repo/install/actions/deploy-config.sh" --platform termux \
		--component fish --include fish/conf.d/00-termux-chroot.fish --remove-managed "$@"
}
run_termux_chroot_cleanup --dry-run > "$tmp/remove-legacy-chroot-dry-run.log"
grep -q 'Remove legacy chroot link:' "$tmp/remove-legacy-chroot-dry-run.log"
[ -L "$legacy_chroot_link" ] || {
	printf 'Dry-run legacy chroot cleanup removed the link.\n' >&2
	exit 1
}
run_termux_chroot_cleanup > "$tmp/remove-legacy-chroot.log"
[ ! -e "$legacy_chroot_link" ] && [ ! -L "$legacy_chroot_link" ] || {
	printf 'Cleanup did not remove the untracked legacy chroot link.\n' >&2
	exit 1
}

printf 'custom config\n' > "$tmp/custom-chroot.fish"
ln -s "$tmp/custom-chroot.fish" "$legacy_chroot_link"
run_termux_chroot_cleanup > "$tmp/preserve-custom-chroot.log" 2>&1
[ -L "$legacy_chroot_link" ] || {
	printf 'Cleanup removed a changed chroot symlink.\n' >&2
	exit 1
}
grep -q 'Kept changed symlink:' "$tmp/preserve-custom-chroot.log"
rm "$legacy_chroot_link"

phase=relative-link-migration
migration_home=$tmp/migration-home
migration_home_physical=$tmp/migration-home-physical
migration_repo=$migration_home/Projects/0/dotfiles
mkdir -p "$migration_home_physical/Projects/0/dotfiles/install/actions" "$migration_home_physical/Projects/0/dotfiles/install/lib" "$migration_home_physical/Projects/0/dotfiles/config/fish" "$migration_home_physical/.config/fish"
ln -s "$migration_home_physical" "$migration_home"
migration_repo=$(CDPATH= cd -- "$migration_repo" && pwd -P)
cp "$source_installer" "$migration_repo/install/actions/deploy-config.sh"
cp "$source_ui" "$migration_repo/install/lib/ui.sh"
cp "$source_backup" "$migration_repo/install/lib/backup.sh"
printf 'fish config\n' > "$migration_repo/config/fish/config.fish"
ln -s /home/Projects/0/dotfiles/config/fish/config.fish "$migration_home/.config/fish/config.fish"
mkdir -p "$migration_home/.local/state/dotfiles"
printf 'config\tfish/config.fish\tconfig/fish/config.fish\n' > "$migration_home/.local/state/dotfiles/managed-links"
if ! HOME=$migration_home XDG_CONFIG_HOME=$migration_home/.config XDG_STATE_HOME=$migration_home/.local/state PREFIX= \
	sh "$migration_repo/install/actions/deploy-config.sh" --platform termux --component fish --non-interactive > "$tmp/migrate-chroot-links.log" 2>&1; then
	cat "$tmp/migrate-chroot-links.log" >&2
	exit 1
fi
[ -L "$migration_home/.config/fish/config.fish" ]
assert_relative_link "$migration_home/.config/fish/config.fish"
[ "$(cat "$migration_home/.config/fish/config.fish")" = 'fish config' ] || {
	printf 'A legacy chroot link was not migrated to a working relative link.\n' >&2
	exit 1
}

malformed_target=$(readlink "$migration_home/.config/fish/config.fish")
rm "$migration_home/.config/fish/config.fish"
ln -s "${malformed_target}\n" "$migration_home/.config/fish/config.fish"
HOME=$migration_home XDG_CONFIG_HOME=$migration_home/.config XDG_STATE_HOME=$migration_home/.local/state PREFIX= \
	sh "$migration_repo/install/actions/deploy-config.sh" --platform termux --component fish --non-interactive > "$tmp/repair-malformed-link.log"
assert_relative_link "$migration_home/.config/fish/config.fish"
[ "$(cat "$migration_home/.config/fish/config.fish")" = 'fish config' ] || {
	printf 'A malformed relative link was not repaired.\n' >&2
	exit 1
}

printf 'replace me\n' > "$repo/config/fish/conf.d/replaced.fish"
run_installer --component fish --non-interactive > "$tmp/fish-redeploy.log"
rm "$home/config/fish/conf.d/replaced.fish"
printf 'user replacement\n' > "$home/config/fish/conf.d/replaced.fish"
run_installer --component fish --remove-managed > "$tmp/remove-fish.log" 2>&1
[ "$(cat "$home/config/fish/conf.d/replaced.fish")" = 'user replacement' ]
[ ! -L "$home/config/fish/config.fish" ]
if run_installer --component missing --dry-run > "$tmp/missing-component.log" 2>&1; then
	printf 'An unknown configuration component should be rejected.\n' >&2
	exit 1
fi

phase=conflict-handling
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

phase=backup-directory-collisions
. "$source_backup"
backup_collision_root=$tmp/backup-collisions
backup_first=$(backup_next_directory "$backup_collision_root")
mkdir -p "$backup_first"
backup_second=$(backup_next_directory "$backup_collision_root")
[ "$backup_first" != "$backup_second" ] || {
	printf 'Backups created within the same timestamp collided.\n' >&2
	exit 1
}


phase=interactive-installer
interactive_repo=$tmp/interactive-repo
interactive_home=$tmp/interactive-home
mkdir -p "$interactive_repo/install/actions" "$interactive_repo/install/lib" "$interactive_repo/config/demo" "$interactive_home/config/demo"
interactive_repo=$(CDPATH= cd -- "$interactive_repo" && pwd -P)
cp "$source_installer" "$interactive_repo/install/actions/deploy-config.sh"
cp "$source_ui" "$interactive_repo/install/lib/ui.sh"
cp "$source_backup" "$interactive_repo/install/lib/backup.sh"
printf 'a config\n' > "$interactive_repo/config/demo/a.conf"
printf 'b config\n' > "$interactive_repo/config/demo/b.conf"
printf 'user a\n' > "$interactive_home/config/demo/a.conf"
printf 'user b\n' > "$interactive_home/config/demo/b.conf"

python3 - "$interactive_repo/install/actions/deploy-config.sh" "$interactive_repo" "$interactive_home" <<'PY'
import errno
import fcntl
import os
import pty
import select
import struct
import subprocess
import sys
import termios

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
	["sh", "-c", '. "$1"; ui_init; ui_success "NO_COLOR test"', "sh", os.path.join(repo, "install", "lib", "ui.sh")],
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

if subprocess.call(["sh", "-c", "command -v tput >/dev/null 2>&1"]) == 0:
	width_environment = environment.copy()
	width_environment.pop("COLUMNS", None)
	width_environment.pop("UI_WIDTH", None)
	master, slave = pty.openpty()
	fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack("HHHH", 24, 40, 0, 0))
	process = subprocess.Popen(
		["sh", "-c", '. "$1"; ui_init; printf "%s\\n" "$UI_WIDTH"', "sh", os.path.join(repo, "install", "lib", "ui.sh")],
		stdin=slave,
		stdout=slave,
		stderr=slave,
		env=width_environment,
	)
	os.close(slave)
	width_output = bytearray()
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
			width_output.extend(chunk)
	finally:
		os.close(master)
	if process.wait(timeout=5) != 0 or not width_output.strip().endswith(b"40"):
		sys.stderr.write("UI width detection did not use the PTY terminal width reported by tput.\n")
		sys.stderr.buffer.write(width_output)
		sys.exit(1)

for name in ("a.conf", "b.conf"):
	destination = os.path.join(home, "config", "demo", name)
	expected_source = os.path.join(repo, "config", "demo", name)
	if not os.path.islink(destination) or os.path.isabs(os.readlink(destination)) or os.path.realpath(destination) != expected_source:
		sys.stderr.write("Interactive installer did not deploy " + name + ".\n")
		sys.stderr.buffer.write(output)
		sys.exit(1)
PY

backup_count=$(find "$interactive_home/state/dotfiles/backups" -type f | wc -l | tr -d ' ')
[ "$backup_count" -eq 2 ]

phase=macos-overlay
macos_repo=$tmp/macos-repo
macos_home=$tmp/macos-home
mkdir -p "$macos_repo/install/actions" "$macos_repo/install/lib" "$macos_repo/config/demo" "$macos_repo/platform/macos/config/demo" "$macos_home"
macos_repo=$(CDPATH= cd -- "$macos_repo" && pwd -P)
cp "$source_installer" "$macos_repo/install/actions/deploy-config.sh"
cp "$source_ui" "$macos_repo/install/lib/ui.sh"
cp "$source_backup" "$macos_repo/install/lib/backup.sh"
printf 'shared config\n' > "$macos_repo/config/demo/shared.conf"
printf 'macOS override\n' > "$macos_repo/platform/macos/config/demo/shared.conf"
HOME=$macos_home XDG_CONFIG_HOME=$macos_home/config XDG_STATE_HOME=$macos_home/state PREFIX= \
	sh "$macos_repo/install/actions/deploy-config.sh" --platform macos --component demo --non-interactive > "$tmp/macos-run.log"
assert_relative_link "$macos_home/config/demo/shared.conf"
[ "$(cat "$macos_home/config/demo/shared.conf")" = 'macOS override' ]
[ "$(cat "$macos_home/config/demo/shared.conf")" = 'macOS override' ]

printf 'Installer tests passed.\n'
