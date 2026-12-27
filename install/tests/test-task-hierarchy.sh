#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
install_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
repo_root=$(CDPATH= cd -- "$install_root/.." && pwd -P)
task_list=$(mktemp)
trap 'rm -f "$task_list"' EXIT HUP INT TERM

sh "$install_root/install.sh" --list > "$task_list"

grep -qE '^tools[[:space:]]+Install command-line tools' "$task_list"
grep -qE '^projects[[:space:]]+Clone personal Git projects' "$task_list"
grep -qE '^  tools\.fish[[:space:]]+Install Fish shell' "$task_list"
grep -qE '^  tools\.tmux[[:space:]]+Install tmux' "$task_list"
grep -qE '^  tools\.termux-api[[:space:]]+Install Termux:API command-line tools' "$task_list"
grep -qE '^  tools\.gh[[:space:]]+Install GitHub CLI' "$task_list"
grep -qE '^  tools\.fzf[[:space:]]+Install fzf' "$task_list"
grep -qE '^  tools\.fd[[:space:]]+Install fd' "$task_list"
grep -qE '^  tools\.jq[[:space:]]+Install jq' "$task_list"
grep -qE '^  tools\.ripgrep[[:space:]]+Install ripgrep' "$task_list"
grep -qE '^  tools\.rsync[[:space:]]+Install rsync' "$task_list"
grep -qE '^  tools\.lazygit[[:space:]]+Install lazygit' "$task_list"
grep -qE '^  tools\.lsd[[:space:]]+Install lsd' "$task_list"
grep -qE '^  tools\.android-sdk[[:space:]]+Install Android SDK' "$task_list"
grep -qE '^  tools\.firefox[[:space:]]+Install Firefox' "$task_list"
grep -qE '^  tools\.browsh[[:space:]]+Install Browsh' "$task_list"
grep -qE '^  tools\.chroot[[:space:]]+Install Termux chroot' "$task_list"
grep -qE '^    config\.fish\.chroot([[:space:]]|$)' "$task_list"
if ! awk -F '\t' '$1 == "tools.chroot" && $7 == "dependency" { found=1 } END { exit !found }' "$install_root/tasks/registry.tsv"; then
	printf 'Chroot tool installation must be dependency-only under tools.\n' >&2
	exit 1
fi
if ! awk -F '\t' '$1 == "config.fish.chroot" && $4 == "tools.chroot" { found=1 } END { exit !found }' "$install_root/tasks/registry.tsv"; then
	printf 'Fish chroot config must depend on tools.chroot.\n' >&2
	exit 1
fi
if ! awk -F '\t' '$1 == "config.fish" && $4 == "tools.fish tools.termux-api" { found=1 } END { exit !found }' "$install_root/tasks/registry.tsv"; then
	printf 'Fish setup must depend on Fish and Termux:API installation.\n' >&2
	exit 1
fi

assert_cleanup_handler() {
	task_id=$1
	expected_handler=$2
	if ! awk -F '\t' -v task_id="$task_id" -v expected_handler="$expected_handler" '$1 == task_id && $8 == expected_handler { found=1 } END { exit !found }' "$install_root/tasks/registry.tsv"; then
		printf 'Task %s must declare cleanup handler %s.\n' "$task_id" "$expected_handler" >&2
		exit 1
	fi
}

assert_cleanup_handler config.fish.config task_cleanup_fish_config
assert_cleanup_handler config.fish.chroot task_cleanup_termux_chroot_config
assert_cleanup_handler config.nvim task_cleanup_config
assert_cleanup_handler config.sdcv.dictionary task_cleanup_sdcv_dictionary
assert_cleanup_handler config.tmux.tpm task_cleanup_tpm
assert_cleanup_handler config.tmux.config task_cleanup_config
assert_cleanup_handler config.browsh task_cleanup_config
assert_cleanup_handler config.kew.config task_cleanup_config
assert_cleanup_handler config.qalculate.config task_cleanup_config
assert_cleanup_handler config.gh task_cleanup_config
assert_cleanup_handler config.termux task_cleanup_termux_home_config
assert_cleanup_handler config.termux.font task_cleanup_termux_font
assert_cleanup_handler config.concord task_cleanup_config
assert_cleanup_handler tools.android-sdk task_cleanup_android_sdk

grep -q 'config.kew' "$task_list"
grep -q 'config.qalculate' "$task_list"
grep -q 'config.gh' "$task_list"
grep -q 'config.termux' "$task_list"
grep -q 'config.termux.font' "$task_list"
grep -q 'config.concord' "$task_list"
grep -q 'tools.concord' "$task_list"
if ! awk -F '\t' '$1 == "config.concord" && $4 == "tools.concord" { found=1 } END { exit !found }' "$install_root/tasks/registry.tsv"; then
	printf 'Concord configuration must depend on its Termux build task.\n' >&2
	exit 1
fi
if ! awk -F '\t' '$1 == "config.qalculate.config" && $4 == "tools.qalc" { found=1 } END { exit !found }' "$install_root/tasks/registry.tsv"; then
	printf 'Qalculate configuration must depend on the Qalculate installation task.\n' >&2
	exit 1
fi
if ! awk -F '\t' '$1 == "config.gh" && $4 == "tools.gh" { found=1 } END { exit !found }' "$install_root/tasks/registry.tsv"; then
	printf 'GitHub CLI configuration must depend on the GitHub CLI installation task.\n' >&2
	exit 1
fi
if ! awk -F '\t' '$1 == "config.kew.config" && $4 == "tools.kew" { found=1 } END { exit !found }' "$install_root/tasks/registry.tsv"; then
	printf 'Kew configuration must depend on the Kew installation task.\n' >&2
	exit 1
fi

UI_WIDTH=52 sh "$install_root/install.sh" --list > "$task_list"
if ! awk '($0 == sprintf("%28s", "") "environment") { found=1 } END { exit !found }' "$task_list"; then
	printf 'Wrapped task descriptions must align with the first description column.\n' >&2
	cat "$task_list" >&2
	exit 1
fi

sh "$install_root/install.sh" --list > "$task_list"

if grep -q '^tools\.\(fish\|tmux\|firefox\|browsh\) ' "$task_list"; then
	printf 'Fish, tmux, Firefox, and Browsh must be children of the tools task.\n' >&2
	cat "$task_list" >&2
	exit 1
fi

if ! awk -F '\t' '$1 == "config.browsh" && $4 == "tools.browsh" { found=1 } END { exit !found }' "$install_root/tasks/registry.tsv"; then
	printf 'Browsh configuration must depend on the Browsh installation task.\n' >&2
	exit 1
fi
grep -Fq "if-shell '[ -x \"\$HOME/.config/tmux/plugins/tpm/tpm\" ]' \\" "$repo_root/config/tmux/tmux.conf" &&
	grep -Fq "'run-shell \"\$HOME/.config/tmux/plugins/tpm/tpm\"'" "$repo_root/config/tmux/tmux.conf" || {
	printf 'The tmux config must tolerate TPM being skipped.\n' >&2
	exit 1
}

printf 'Task hierarchy tests passed.\n'
