#!/bin/sh
set -eu
script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
install_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
runner=$install_root/install.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
export HOME=$tmp/home
export UI_WIDTH=
export XDG_CONFIG_HOME=$tmp/config
export XDG_STATE_HOME=$tmp/state
mkdir -p "$HOME"
sh "$runner" --list > "$tmp/task-list"
repo_root=$(CDPATH= cd -- "$install_root/.." && pwd -P)
linux_fish=$(sh -c '. "$1"; repo_root=$2; platform=linux; package_catalog_lookup fish apt-get' sh "$install_root/lib/packages.sh" "$repo_root")
[ "$linux_fish" = fish ]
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
if ! awk -F '\t' '$1 == "tools.ranger" && $6 == "ranger" { found=1 } END { exit !found }' "$install_root/tasks/registry.tsv"; then
	printf 'The Ranger task must use the ranger package catalog identifier.\n' >&2
	exit 1
fi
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
grep -q '^  tools.firefox' "$tmp/task-list"
grep -q '^  tools.browsh' "$tmp/task-list"
if grep -q '^tools\.firefox\|^tools\.browsh' "$tmp/task-list"; then
	printf 'Firefox and Browsh tasks should be nested under the tools group.\n' >&2
	exit 1
fi


test_platform_detection() {
	system=$1
	expected=$2
	detected=$(sh -c 'repo_root=$2; expected_system=$3; . "$1"; platform=; PREFIX=; unset TERMUX_CHROOT TERMUX_PREFIX; uname() { printf "%s\n" "$expected_system"; }; detect_platform' sh "$install_root/tasks/handlers/environment.sh" "$repo_root" "$system")
	[ "$detected" = "$expected" ] || {
		printf 'Expected %s for %s, got %s.\n' "$expected" "$system" "$detected" >&2
		exit 1
	}
}

test_platform_detection Linux linux
test_platform_detection Darwin macos
test_platform_detection FreeBSD freebsd
test_platform_detection OpenBSD openbsd
termux_chroot_platform=$(sh -c 'repo_root=$2; . "$1"; platform=; PREFIX=; TERMUX_CHROOT=1; uname() { printf "Linux\\n"; }; detect_platform' sh "$install_root/tasks/handlers/environment.sh" "$repo_root")
[ "$termux_chroot_platform" = termux ]
chroot_shell_setup=$(sh -c '
	repo_root=$1
	. "$repo_root/install/lib/ui.sh"
	. "$repo_root/install/tasks/handlers/environment.sh"
	UI_WIDTH=80
	ui_init
	dry_run=0
	TERMUX_CHROOT=1
	chsh() { printf "chsh should not run inside chroot\\n" >&2; return 1; }
	task_environment_set_shell
' sh "$repo_root")
printf '%s\n' "$chroot_shell_setup" | tr -d '[:space:]' | grep -Fq 'leavingtheTermuxloginshellunchanged'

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
UI_WIDTH=80 sh "$runner" --help > "$tmp/help"
grep -q 'How task selection works' "$tmp/help"
grep -q 'Common workflows' "$tmp/help"
grep -q 'NO_COLOR=1' "$tmp/help"
grep -q '\[OPTIONS\]' "$tmp/help"
grep -q -- '--task \[ID\]' "$tmp/help"
grep -q -- '--platform \[NAME\]' "$tmp/help"
grep -q 'Alias for --task' "$tmp/help"
grep -q 'Alias for --help' "$tmp/help"
grep -q '^  --only \[ID\]' "$tmp/help"
grep -q '^  --task \[ID\]' "$tmp/help"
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
grep -q '^config *Set up application configurations' "$tmp/task-list"
grep -q '^  environment.preflight' "$tmp/task-list"
grep -q '^    config.tmux.config' "$tmp/task-list"
grep -q '^    config.tmux.tpm' "$tmp/task-list"
COLUMNS=60 sh "$runner" --list > "$tmp/task-list-narrow"
awk '
	/^  environment\.preflight/ { description_column = index($0, "Check prerequisites") }
	/the platform/ { continuation_column = index($0, "the platform") }
	END {
		if (description_column == 0 || continuation_column != description_column) {
			printf "Task list continuation alignment is incorrect (description=%d, continuation=%d).\n", description_column, continuation_column > "/dev/stderr"
			exit 1
		}
	}
' "$tmp/task-list-narrow"
sh "$runner" --task config.sdcv --dry-run > "$tmp/task-sdcv"
grep -q 'WordNet dictionary' "$tmp/task-sdcv"
grep -q 'stardict-dictd_www.dict.org_wn-2.4.2' "$tmp/task-sdcv"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 6 task actions' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -Eq '^[0-9]+\[[0-9]+/\]' "$tmp/task-fish"; then
	printf 'Task heading fields are not formatted correctly.\n' >&2
	exit 1
fi
grep -q '^\[1/6\] \[ENVIRONMENT\] Check prerequisites' "$tmp/task-fish"
grep -q '^  \[done\] config.fish' "$tmp/task-fish"
grep -q 'Install Termux chroot support' "$tmp/task-fish"
grep -q 'Deploy Termux chroot startup integration' "$tmp/task-fish"
grep -Fq 'Summary: 6 completed, 0 failed, 0 blocked' "$tmp/task-fish"
summary_line=$(grep -n '^Summary:' "$tmp/task-fish" | cut -d: -f1)
previous_line=$((summary_line - 1))
[ "$(sed -n "${previous_line}p" "$tmp/task-fish")" = "" ] || {
	printf 'Task summary should have a blank line before it.\n' >&2
	cat "$tmp/task-fish" >&2
	exit 1
}
grep -q '^  \[i\] Platform:' "$tmp/task-fish"
if grep -q '[│├╰╭]' "$tmp/task-fish"; then
	printf 'Task output should not use tree or box-drawing characters.\n' >&2
	exit 1
fi
if grep -q 'Set up tmux' "$tmp/task-fish"; then
	printf 'Fish task unexpectedly ran the tmux task.\n' >&2
	exit 1
fi
sh "$runner" --task config.fish --skip config.fish.chroot --dry-run > "$tmp/task-fish-no-chroot"
grep -q 'Deploy Fish configuration' "$tmp/task-fish-no-chroot"
if grep -q 'Termux chroot' "$tmp/task-fish-no-chroot"; then
	printf 'Skipped chroot tasks still appeared in Fish setup.\n' >&2
	exit 1
fi
grep -Fq 'Summary: 4 completed, 0 failed, 0 blocked' "$tmp/task-fish-no-chroot"
sh "$runner" --task tools --dry-run > "$tmp/tools-no-chroot"
if grep -q 'Install Termux chroot support' "$tmp/tools-no-chroot"; then
	printf 'Dependency-only chroot tool ran as part of the tools group.\\n' >&2
	exit 1
fi
sh "$runner" --task tools.chroot --dry-run > "$tmp/chroot-tool"
grep -q 'Install Termux chroot support' "$tmp/chroot-tool"
CALLS=$tmp/skipped-cleanup-calls sh -c '
	repo_root=$1
	. "$repo_root/install/tasks/registry.sh"
	. "$repo_root/install/lib/task-runner.sh"
	skip_list=" config.fish.config config.fish.chroot config.nvim "
	deploy_config() { printf "%s\\n" "$*" >> "$CALLS"; }
	cleanup_skipped_deployments
' sh "$repo_root"
grep -Fx 'fish --exclude fish/conf.d/00-termux-chroot.fish --remove-managed' "$tmp/skipped-cleanup-calls"
grep -Fx 'fish --include fish/conf.d/00-termux-chroot.fish --remove-managed' "$tmp/skipped-cleanup-calls"
grep -Fx 'nvim --remove-managed' "$tmp/skipped-cleanup-calls"

chroot_link=$XDG_CONFIG_HOME/fish/conf.d/00-termux-chroot.fish
chroot_source=$tmp/old-termux-home/platform/termux/config/fish/conf.d/00-termux-chroot.fish
mkdir -p "$(dirname "$chroot_link")" "$XDG_STATE_HOME/dotfiles" "$(dirname "$chroot_source")"
ln -s "$chroot_source" "$chroot_link"
printf 'config\tfish/conf.d/00-termux-chroot.fish\tplatform/termux/config/fish/conf.d/00-termux-chroot.fish\n' > "$XDG_STATE_HOME/dotfiles/managed-links"
sh "$runner" --task environment.preflight --skip config.fish.chroot --platform termux --dry-run > "$tmp/skipped-cleanup-dry-run"
grep -q 'Remove link: .*00-termux-chroot.fish' "$tmp/skipped-cleanup-dry-run"
[ -L "$chroot_link" ] || {
	printf 'Dry-run cleanup removed the existing chroot link.\n' >&2
	exit 1
}
sh "$runner" --task environment.preflight --skip config.fish.chroot --platform termux > "$tmp/skipped-cleanup-run"
[ ! -e "$chroot_link" ] && [ ! -L "$chroot_link" ] || {
	printf 'Skipping the chroot config task did not remove its managed link.\n' >&2
	exit 1
}
[ ! -s "$XDG_STATE_HOME/dotfiles/managed-links" ] || {
	printf 'Skipped config link remained in the ownership manifest.\n' >&2
	cat "$XDG_STATE_HOME/dotfiles/managed-links" >&2
	exit 1
}

cleanup_skipped_tasks() {
	SKIP_LIST=$1 DRY_RUN=$2 sh -c '
		repo_root=$1
		dry_run=$DRY_RUN
		skip_list=" $SKIP_LIST "
		. "$repo_root/install/tasks/registry.sh"
		. "$repo_root/install/lib/task-runner.sh"
		cleanup_skipped_deployments
	' sh "$repo_root"
}

tpm_dir=$XDG_CONFIG_HOME/tmux/plugins/tpm
mkdir -p "$tpm_dir"
git -C "$tpm_dir" init -q
git -C "$tpm_dir" remote add origin https://github.com/tmux-plugins/tpm
printf '#!/bin/sh\n' > "$tpm_dir/tpm"
chmod +x "$tpm_dir/tpm"
git -C "$tpm_dir" add tpm
git -C "$tpm_dir" -c user.name=dotfiles -c user.email=dotfiles@example.invalid commit -q -m fixture
cleanup_skipped_tasks 'config.tmux.tpm' 1 > "$tmp/tpm-cleanup-dry-run"
grep -q 'Remove managed TPM checkout' "$tmp/tpm-cleanup-dry-run"
[ -x "$tpm_dir/tpm" ] || {
	printf 'Dry-run cleanup removed TPM.\n' >&2
	exit 1
}
cleanup_skipped_tasks 'config.tmux.tpm' 0 > "$tmp/tpm-cleanup"
[ ! -e "$tpm_dir" ] || {
	printf 'Skipping the TPM task did not remove its managed checkout.\n' >&2
	exit 1
}

mkdir -p "$tpm_dir"
git -C "$tpm_dir" init -q
git -C "$tpm_dir" remote add origin https://github.com/tmux-plugins/tpm
printf '#!/bin/sh\n# user change\n' > "$tpm_dir/tpm"
chmod +x "$tpm_dir/tpm"
git -C "$tpm_dir" add tpm
git -C "$tpm_dir" -c user.name=dotfiles -c user.email=dotfiles@example.invalid commit -q -m fixture
printf '# local modification\n' >> "$tpm_dir/tpm"
cleanup_skipped_tasks 'config.tmux.tpm' 0 > "$tmp/tpm-cleanup-modified"
[ -f "$tpm_dir/tpm" ] || {
	printf 'Skipped TPM cleanup removed a modified checkout.\n' >&2
	exit 1
}
rm -rf "$tpm_dir"

dictionary_dir=$XDG_CONFIG_HOME/sdcv/dic/stardict-dictd_www.dict.org_wn-2.4.2
mkdir -p "$dictionary_dir"
for dictionary_file in dictd_www.dict.org_wn.dict.dz dictd_www.dict.org_wn.idx dictd_www.dict.org_wn.idx.oft dictd_www.dict.org_wn.ifo; do
	printf 'dictionary fixture\n' > "$dictionary_dir/$dictionary_file"
done
cleanup_skipped_tasks 'config.sdcv.dictionary' 1 > "$tmp/dictionary-cleanup-dry-run"
grep -q 'Remove managed WordNet dictionary' "$tmp/dictionary-cleanup-dry-run"
[ -d "$dictionary_dir" ] || {
	printf 'Dry-run cleanup removed WordNet data.\n' >&2
	exit 1
}
cleanup_skipped_tasks 'config.sdcv.dictionary' 0 > "$tmp/dictionary-cleanup"
[ ! -e "$dictionary_dir" ] || {
	printf 'Skipping the WordNet task did not remove its managed data.\n' >&2
	exit 1
}

mkdir -p "$dictionary_dir"
printf 'dictionary fixture\n' > "$dictionary_dir/dictd_www.dict.org_wn.ifo"
printf 'user dictionary\n' > "$dictionary_dir/custom.dict"
cleanup_skipped_tasks 'config.sdcv.dictionary' 0 > "$tmp/dictionary-cleanup-custom"
[ -f "$dictionary_dir/custom.dict" ] && [ -f "$dictionary_dir/dictd_www.dict.org_wn.ifo" ] || {
	printf 'Skipped WordNet cleanup removed user data.\n' >&2
	exit 1
}
rm -rf "$XDG_CONFIG_HOME/sdcv"

sh "$runner" --task config.tmux --dry-run > "$tmp/task-tmux"
if ! grep -q '^  \[i\] Platform:' "$tmp/task-tmux"; then
	printf 'Selected root task logs should use the same simple prefix.\n' >&2
	cat "$tmp/task-tmux" >&2
	exit 1
fi
if ! grep -q '^\[1/5\] \[ENVIRONMENT\] Check prerequisites' "$tmp/task-tmux"; then
	printf 'Selected tmux task dependencies should start at the output root.\n' >&2
	cat "$tmp/task-tmux" >&2
	exit 1
fi
if ! grep -q '^\[3/5\] \[CONFIG\] Set up tmux' "$tmp/task-tmux"; then
	printf 'Selected tmux parent task should not retain an ancestor guide.\n' >&2
	cat "$tmp/task-tmux" >&2
	exit 1
fi
if ! grep -q '^\[4/5\] \[CONFIG\] Install or verify TPM' "$tmp/task-tmux"; then
	printf 'Task headings should remain flush-left regardless of hierarchy.\n' >&2
	cat "$tmp/task-tmux" >&2
	exit 1
fi
grep -q 'Set up tmux' "$tmp/task-tmux"
grep -q 'Would install TPM' "$tmp/task-tmux"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux"
parent_status=$(grep -nFx '  [done] config.tmux' "$tmp/task-tmux" | cut -d: -f1)
child_status=$(grep -nF '  [done] config.tmux.config' "$tmp/task-tmux" | cut -d: -f1)
if [ -z "$parent_status" ] || [ -z "$child_status" ] || [ "$child_status" -ge "$parent_status" ]; then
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
grep -q 'Dry run:' "$tmp/task-shell"
grep -q 'login shell' "$tmp/task-shell"
grep -q 'Fish' "$tmp/task-shell"
if sh "$runner" --task config.fish --skip tools.fish --dry-run > /dev/null 2>&1; then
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
if HOME=$tmp/home XDG_CONFIG_HOME=relative sh "$install_root/actions/install-tpm.sh" --dry-run > "$tmp/tpm-relative.log" 2>&1; then
	printf 'TPM installer should reject a relative XDG_CONFIG_HOME.\n' >&2
	exit 1
fi
grep -q 'XDG_CONFIG_HOME must be an absolute path' "$tmp/tpm-relative.log"
if HOME= XDG_CONFIG_HOME= sh "$install_root/actions/install-tpm.sh" --dry-run > "$tmp/tpm-home.log" 2>&1; then
	printf 'TPM installer should reject an empty HOME.\n' >&2
	exit 1
fi
grep -q 'HOME is not set' "$tmp/tpm-home.log"
if HOME=$tmp/home XDG_CONFIG_HOME=$tmp/config sh "$install_root/actions/install-tpm.sh" --dryrun > "$tmp/tpm-argument.log" 2>&1; then
	printf 'TPM installer should reject unknown arguments.\n' >&2
	exit 1
fi
grep -q 'Usage:' "$tmp/tpm-argument.log"
printf 'Task runner tests passed.\n'
