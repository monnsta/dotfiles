#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
source_installer=$script_dir/install.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM

repo=$tmp/repo
home=$tmp/home
mkdir -p "$repo/install" "$repo/config/demo" "$repo/platform/linux/config/demo" "$repo/home/.local/bin" "$home/Downloads"
# Match the installer, which canonicalizes its repository root with pwd -P.
repo=$(CDPATH= cd -- "$repo" && pwd -P)
cp "$source_installer" "$repo/install/install.sh"

printf 'shared\n' > "$repo/config/demo/shared.conf"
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
grep -q 'OK link' "$tmp/second-run.log"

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

printf 'Installer tests passed.\n'
