#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
source_installer=$script_dir/deploy-config.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM

repo=$tmp/repo
home=$tmp/home
mkdir -p "$repo/install" "$repo/config/demo" "$repo/config/tmux" "$repo/config/fish" "$repo/platform/linux/config/demo" "$repo/home/.local/bin" "$home/Downloads" "$tmp/bin"
# Match the installer, which canonicalizes its repository root with pwd -P.
repo=$(CDPATH= cd -- "$repo" && pwd -P)
cp "$source_installer" "$repo/install/install.sh"

printf 'shared\n' > "$repo/config/demo/shared.conf"
printf 'tmux config\n' > "$repo/config/tmux/tmux.conf"
printf 'fish config\n' > "$repo/config/fish/config.fish"
cat > "$tmp/bin/git" <<'GIT'
#!/bin/sh
[ "$1" = clone ] || exit 2
mkdir -p "$5"
printf '#!/bin/sh\n' > "$5/tpm"
chmod +x "$5/tpm"
printf 'clone\n' >> "$TMP_GIT_LOG"
GIT
chmod +x "$tmp/bin/git"
export TMP_GIT_LOG=$tmp/git.log
printf 'linux override\n' > "$repo/platform/linux/config/demo/shared.conf"
printf 'overlay only\n' > "$repo/platform/linux/config/demo/linux.conf"
printf 'home file\n' > "$repo/home/.local/bin/demo"
printf 'keep me\n' > "$home/Downloads/keep.txt"

run_installer() {
	HOME=$home XDG_CONFIG_HOME=$home/config XDG_STATE_HOME=$home/state PATH=$tmp/bin:$PATH \
		PREFIX= sh "$repo/install/install.sh" --platform linux "$@"
}

run_installer --dry-run > "$tmp/dry-run.log"
[ ! -e "$home/config/demo/shared.conf" ]
[ ! -e "$home/state" ]
[ ! -e "$home/config/tmux/plugins/tpm" ]
grep -q 'INSTALL TPM' "$tmp/dry-run.log"
grep -q 'Dry run complete' "$tmp/dry-run.log"

run_installer --non-interactive > "$tmp/first-run.log"
[ "$(readlink "$home/config/demo/shared.conf")" = "$repo/platform/linux/config/demo/shared.conf" ]
[ "$(readlink "$home/config/demo/linux.conf")" = "$repo/platform/linux/config/demo/linux.conf" ]
[ "$(readlink "$home/.local/bin/demo")" = "$repo/home/.local/bin/demo" ]
[ "$(cat "$home/config/demo/shared.conf")" = 'linux override' ]
[ -x "$home/config/tmux/plugins/tpm/tpm" ]
[ "$(cat "$TMP_GIT_LOG")" = clone ]

run_installer --non-interactive > "$tmp/second-run.log"
grep -q 'OK link' "$tmp/second-run.log"
[ "$(wc -l < "$TMP_GIT_LOG" | tr -d ' ')" -eq 1 ]

run_installer --component fish --non-interactive > "$tmp/fish-only.log"
[ -L "$home/config/fish/config.fish" ]
grep -q "$(printf 'config\\ttmux/tmux.conf\\tconfig/tmux/tmux.conf')" "$home/state/dotfiles/managed-links"
[ "$(wc -l < "$TMP_GIT_LOG" | tr -d ' ')" -eq 1 ]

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

if return_code != 0 or answers != 2:
	sys.stderr.write("Interactive installer did not prompt for both conflicts.\n")
	sys.stderr.buffer.write(output)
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
