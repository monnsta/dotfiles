set -eu
#!/bin/sh
set -eu
script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
install_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
runner=$install_root/install.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
export HOME=$tmp/home
export XDG_CONFIG_HOME=$tmp/config
export XDG_STATE_HOME=$tmp/state
mkdir -p "$HOME"
sh "$runner" --list > "$tmp/task-list"
repo_root=$(CDPATH= cd -- "$install_root/.." && pwd -P)
termux_proot=$(sh -c '. "$1"; repo_root=$2; platform=termux; package_catalog_lookup proot pkg' sh "$install_root/lib/packages.sh" "$repo_root")
linux_fish=$(sh -c '. "$1"; repo_root=$2; platform=linux; package_catalog_lookup fish apt-get' sh "$install_root/lib/packages.sh" "$repo_root")
termux_chroot=$(sh -c '. "$1"; repo_root=$2; platform=termux; package_catalog_command proot pkg' sh "$install_root/lib/packages.sh" "$repo_root")
[ "$termux_proot" = proot ]
[ "$linux_fish" = fish ]
[ "$termux_chroot" = termux-chroot ]
termux_neovim=$(sh -c '. "$1"; repo_root=$2; platform=termux; package_catalog_lookup neovim pkg' sh "$install_root/lib/packages.sh" "$repo_root")
linux_neovim=$(sh -c '. "$1"; repo_root=$2; platform=linux; package_catalog_lookup neovim apt-get' sh "$install_root/lib/packages.sh" "$repo_root")
macos_neovim=$(sh -c '. "$1"; repo_root=$2; platform=macos; package_catalog_lookup neovim brew' sh "$install_root/lib/packages.sh" "$repo_root")
freebsd_neovim=$(sh -c '. "$1"; repo_root=$2; platform=freebsd; package_catalog_lookup neovim pkg' sh "$install_root/lib/packages.sh" "$repo_root")
openbsd_neovim=$(sh -c '. "$1"; repo_root=$2; platform=openbsd; package_catalog_lookup neovim pkg_add' sh "$install_root/lib/packages.sh" "$repo_root")
[ "$termux_neovim" = neovim ]
[ "$linux_neovim" = neovim ]
[ "$macos_neovim" = neovim ]
[ "$freebsd_neovim" = neovim ]
[ "$openbsd_neovim" = neovim ]
termux_kew=$(sh -c '. "$1"; repo_root=$2; platform=termux; package_catalog_lookup kew pkg' sh "$install_root/lib/packages.sh" "$repo_root")
termux_ranger=$(sh -c '. "$1"; repo_root=$2; platform=termux; package_catalog_lookup ranger pkg' sh "$install_root/lib/packages.sh" "$repo_root")
termux_qalculate=$(sh -c '. "$1"; repo_root=$2; platform=termux; package_catalog_lookup qalculate pkg' sh "$install_root/lib/packages.sh" "$repo_root")
termux_sdcv=$(sh -c '. "$1"; repo_root=$2; platform=termux; package_catalog_lookup sdcv pkg' sh "$install_root/lib/packages.sh" "$repo_root")
linux_qalc=$(sh -c '. "$1"; repo_root=$2; platform=linux; package_catalog_lookup qalculate apt-get' sh "$install_root/lib/packages.sh" "$repo_root")
linux_pacman_qalc=$(sh -c '. "$1"; repo_root=$2; platform=linux; package_catalog_lookup qalculate pacman' sh "$install_root/lib/packages.sh" "$repo_root")
freebsd_kew=$(sh -c '. "$1"; repo_root=$2; platform=freebsd; package_catalog_lookup kew pkg' sh "$install_root/lib/packages.sh" "$repo_root")
[ "$termux_kew" = kew ]
[ "$termux_ranger" = ranger ]
[ "$termux_qalculate" = qalculate ]
[ "$termux_sdcv" = sdcv ]
[ "$linux_qalc" = qalc ]
[ "$linux_pacman_qalc" = libqalculate ]
[ "$freebsd_kew" = multimedia/kew ]
grep -q "tools.kew" "$tmp/task-list"
grep -q "tools.ranger" "$tmp/task-list"
grep -q "tools.qalc" "$tmp/task-list"
grep -q "tools.sdcv" "$tmp/task-list"
grep -q "config.sdcv.dictionary" "$tmp/task-list"
grep -q "tools.neovim" "$tmp/task-list"
grep -q "config.nvim" "$tmp/task-list"
macos_fish=$(sh -c '. "$1"; repo_root=$2; platform=macos; package_catalog_lookup fish brew' sh "$install_root/lib/packages.sh" "$repo_root")
freebsd_tmux=$(sh -c '. "$1"; repo_root=$2; platform=freebsd; package_catalog_lookup tmux pkg' sh "$install_root/lib/packages.sh" "$repo_root")
openbsd_fish=$(sh -c '. "$1"; repo_root=$2; platform=openbsd; package_catalog_lookup fish pkg_add' sh "$install_root/lib/packages.sh" "$repo_root")
linux_emerge_fish=$(sh -c '. "$1"; repo_root=$2; platform=linux; package_catalog_lookup fish emerge' sh "$install_root/lib/packages.sh" "$repo_root")
[ "$macos_fish" = fish ]
[ "$freebsd_tmux" = tmux ]
[ "$openbsd_fish" = fish ]
[ "$linux_emerge_fish" = app-shells/fish ]

test_manager_detection() {
	manager=$1
	test_platform=$2
	manager_dir=$tmp/manager-$manager
	mkdir -p "$manager_dir"
	printf '#!/bin/sh\nexit 0\n' > "$manager_dir/$manager"
	chmod +x "$manager_dir/$manager"
	detected=$(sh -c '. "$1"; platform=$2; PATH=$3; detect_package_manager' sh "$install_root/lib/packages.sh" "$test_platform" "$manager_dir")
	[ "$detected" = "$manager" ] || {
		printf 'Expected %s detection on %s, got %s.\n' "$manager" "$test_platform" "$detected" >&2
		exit 1
	}
}

test_manager_detection brew macos
test_manager_detection port macos
test_manager_detection pkg freebsd
test_manager_detection pkg_add openbsd
test_manager_detection apt-get linux
test_manager_detection dnf linux
test_manager_detection pacman linux
test_manager_detection zypper linux
test_manager_detection apk linux
test_manager_detection xbps-install linux
test_manager_detection emerge linux
test_manager_detection brew linux

termux_firefox=$(sh -c '. "$1"; repo_root=$2; platform=termux; package_catalog_lookup firefox pkg' sh "$install_root/lib/packages.sh" "$repo_root")
linux_firefox=$(sh -c '. "$1"; repo_root=$2; platform=linux; package_catalog_lookup firefox apt-get' sh "$install_root/lib/packages.sh" "$repo_root")
macos_firefox=$(sh -c '. "$1"; repo_root=$2; platform=macos; package_catalog_lookup firefox brew' sh "$install_root/lib/packages.sh" "$repo_root")
freebsd_firefox=$(sh -c '. "$1"; repo_root=$2; platform=freebsd; package_catalog_lookup firefox pkg' sh "$install_root/lib/packages.sh" "$repo_root")
openbsd_firefox=$(sh -c '. "$1"; repo_root=$2; platform=openbsd; package_catalog_lookup firefox pkg_add' sh "$install_root/lib/packages.sh" "$repo_root")
termux_browsh=$(sh -c '. "$1"; repo_root=$2; platform=termux; package_catalog_lookup browsh pkg' sh "$install_root/lib/packages.sh" "$repo_root")
macos_browsh=$(sh -c '. "$1"; repo_root=$2; platform=macos; package_catalog_lookup browsh brew' sh "$install_root/lib/packages.sh" "$repo_root")
[ "$termux_firefox" = firefox ]
[ "$linux_firefox" = firefox ]
[ "$macos_firefox" = "--cask firefox" ]
[ "$freebsd_firefox" = firefox ]
[ "$openbsd_firefox" = firefox ]
[ "$termux_browsh" = browsh ]
[ "$macos_browsh" = browsh ]
if sh -c '. "$1"; repo_root=$2; platform=linux; package_catalog_lookup browsh apt-get' sh "$install_root/lib/packages.sh" "$repo_root"; then
	printf "Browsh should not claim native apt support without a package mapping.\n" >&2
	exit 1
fi
if sh -c '. "$1"; repo_root=$2; platform=linux; package_catalog_lookup browsh brew' sh "$install_root/lib/packages.sh" "$repo_root"; then
	printf "Browsh should not claim Linuxbrew support.\n" >&2
	exit 1
fi
grep -q "tools.firefox" "$tmp/task-list"
grep -q "tools.browsh" "$tmp/task-list"
grep -q "config.browsh" "$tmp/task-list"
grep -q '^├── tools.firefox' "$tmp/task-list"
grep -q '^╰── tools.browsh' "$tmp/task-list"
if grep -q '^tools\.firefox\|^tools\.browsh' "$tmp/task-list"; then
	printf 'Firefox and Browsh tasks should be nested under the tools group.\n' >&2
	exit 1
fi


test_platform_detection() {
	system=$1
	expected=$2
	detected=$(sh -c 'repo_root=$2; expected_system=$3; . "$1"; platform=; PREFIX=; uname() { printf "%s\n" "$expected_system"; }; detect_platform' sh "$install_root/tasks/handlers/environment.sh" "$repo_root" "$system")
	[ "$detected" = "$expected" ] || {
		printf 'Expected %s for %s, got %s.\n' "$expected" "$system" "$detected" >&2
		exit 1
	}
}

test_platform_detection Linux linux
test_platform_detection Darwin macos
test_platform_detection FreeBSD freebsd
test_platform_detection OpenBSD openbsd

termux_bin=$tmp/termux-bin
mkdir -p "$termux_bin"
printf '#!/bin/sh\nexit 0\n' > "$termux_bin/pkg"
chmod +x "$termux_bin/pkg"
termux_platform=$(sh -c 'repo_root=$2; . "$1"; platform=; PREFIX=/data/data/com.termux/files/usr; PATH=$3; uname() { printf "Linux\n"; }; detect_platform' sh "$install_root/tasks/handlers/environment.sh" "$repo_root" "$termux_bin")
[ "$termux_platform" = termux ]

if sh -c '. "$1"; repo_root=$2; platform=linux; package_catalog_lookup unknown-tool apt-get' sh "$install_root/lib/packages.sh" "$repo_root"; then
	printf 'Unknown package mapping should fail.\n' >&2
	exit 1
fi
python3 - "$runner" <<'PY'
import errno
import fcntl
import os
import pty
import re
import select
import struct
import subprocess
import sys
import termios

runner = sys.argv[1]

def run_listing(width, term="dumb"):
	master, slave = pty.openpty()
	fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack("HHHH", 24, width, 0, 0))
	environment = os.environ.copy()
	environment.update({"COLUMNS": "80", "TERM": term})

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
	raw = output.decode().replace("\r", "")
	plain = re.sub(r"\x1b\[[0-9;]*m", "", raw)
	lines = plain.splitlines()
	overlong = [line for line in lines if len(line) > width]
	if overlong:
		raise SystemExit(
			"Task listing exceeded PTY width "
			+ str(width)
			+ ": "
			+ repr(overlong[0])
		)
	return raw, lines

narrow_raw, narrow = run_listing(32)
wide_raw, wide = run_listing(52)
colored_raw, _ = run_listing(52, "xterm")
if max(map(len, narrow)) != 32 or max(map(len, wide)) != 52:
	raise SystemExit("Task listing did not adapt to the live PTY width")
if not any(re.match(r"^│\s+environment$", line) for line in wide):
	raise SystemExit("Wrapped environment description lost its continuing tree guide: " + repr(wide))
if not any(re.match(r"^│\s+configurations$", line) for line in wide):
	raise SystemExit("Wrapped config description lost its continuing tree guide")
if "\x1b[2m\x1b[36m│\x1b[0m" not in colored_raw:
	raise SystemExit("Wrapped tree guides should use the same dim cyan styling as tree branches")
PY
assert_output_width() {
	file=$1
	width=$2
	python3 - "$file" "$width" <<'PY'
import re
import sys
import unicodedata

path, maximum = sys.argv[1], int(sys.argv[2])
with open(path, encoding="utf-8") as output:
	for number, line in enumerate(output, 1):
		line = line.rstrip("\r\n")
		columns = sum(
			0 if unicodedata.combining(character)
			else 2 if unicodedata.east_asian_width(character) in ("W", "F")
			else 1
			for character in line
		)
		if columns > maximum:
			raise SystemExit(
				f"Output line {number} uses {columns} columns; maximum is {maximum}: {line!r}"
			)
PY
}

COLUMNS=32 sh "$runner" --list > "$tmp/narrow-task-list"
assert_output_width "$tmp/narrow-task-list" 32
COLUMNS=32 sh -c '. "$1"; ui_init; ui_success "This status message is intentionally long enough to wrap onto multiple lines without crossing the terminal edge or losing its indentation."', sh "$install_root/lib/ui.sh" > "$tmp/narrow-status"
assert_output_width "$tmp/narrow-status" 32
if ! sed -n '2p' "$tmp/narrow-status" | grep -q '^    '; then
	printf 'Wrapped status continuation did not align beneath its message.\n' >&2
	cat "$tmp/narrow-status" >&2
	exit 1
fi
sh "$runner" --help > "$tmp/help"
COLUMNS=32 sh "$runner" --help > "$tmp/narrow-help"
assert_output_width "$tmp/narrow-help" 32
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
	printf 'Task tree root groups are missing a blank separator.\n' >&2
	exit 1
fi
if grep -q "$(printf '\033')" "$tmp/task-list"; then
	printf 'Non-interactive task listing unexpectedly contains ANSI colors.\n' >&2
	exit 1
fi
grep -q '^environment *Prepare the operating environment' "$tmp/task-list"
grep -q 'environment.preflight' "$tmp/task-list"
grep -q 'environment.termux-chroot' "$tmp/task-list"
grep -q '^config *Set up application configurations' "$tmp/task-list"
grep -q '├── environment.preflight' "$tmp/task-list"
grep -q '╰── config.tmux.config' "$tmp/task-list"
grep -q '│   ├── config.tmux.tpm' "$tmp/task-list"
sh "$runner" --task config.sdcv --dry-run > "$tmp/task-sdcv"
grep -q 'WordNet dictionary' "$tmp/task-sdcv"
grep -q 'stardict-dictd_www.dict.org_wn-2.4.2' "$tmp/task-sdcv"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 4 task actions' "$tmp/task-fish"
grep -Fq '│  ' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
grep -q '\[1/4\] Check prerequisites' "$tmp/task-fish"
grep -q '\[complete\] config.fish' "$tmp/task-fish"
grep -Fq '[completed 4]  [failed 0]  [blocked 0]' "$tmp/task-fish"
grep -q '│  \[i\]' "$tmp/task-fish"
if grep -q '╭─ \[' "$tmp/task-fish" || grep -q '╰─ \[ok\]' "$tmp/task-fish"; then
	printf 'Task progress still uses the old box-style connectors.\n' >&2
	exit 1
fi
if grep -q 'Set up tmux' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi
sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
if ! grep -q '^│  \[i\] Platform:' "$tmp/task-tmux"; then
	printf 'Selected root task logs should retain their own vertical guide.\n' >&2
	cat "$tmp/task-tmux" >&2
	exit 1
fi
if ! grep -q '^\[1/5\] Check prerequisites' "$tmp/task-tmux"; then
	printf 'Selected tmux task dependencies should start at the output root.\n' >&2
	cat "$tmp/task-tmux" >&2
	exit 1
fi
if ! grep -q '^\[3/5\] Set up tmux' "$tmp/task-tmux"; then
	printf 'Selected tmux parent task should not retain an ancestor guide.\n' >&2
	cat "$tmp/task-tmux" >&2
	exit 1
fi
if ! grep -q '^│  \[4/5\] Install or verify TPM' "$tmp/task-tmux"; then
	printf 'Selected tmux child tasks should remain nested one level beneath their parent.\n' >&2
	cat "$tmp/task-tmux" >&2
	exit 1
fi
grep -q 'Set up tmux' "$tmp/task-tmux"
grep -q 'Would install TPM' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
parent_status=$(grep -nE '^\[complete\] config\.tmux$' "$tmp/task-tmux" | cut -d: -f1)
child_status=$(grep -nF '[complete] config.tmux.config' "$tmp/task-tmux" | cut -d: -f1)
if [ -z "$parent_status" ] || [ -z "$child_status" ] || [ "$parent_status" -le "$child_status" ]; then
	printf 'Parent task status should appear after its child task status.\n' >&2
	cat "$tmp/task-tmux" >&2
	exit 1
fi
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
