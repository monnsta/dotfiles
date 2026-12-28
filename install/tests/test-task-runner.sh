#!/bin/sh
set -eu
script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
install_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
runner=$install_root/install.sh
tmp=$(mktemp -d)
phase=initialization
cleanup_test() {
	status=$?
	if [ "$status" -ne 0 ]; then
		printf 'Task runner test failed during: %s\n' "$phase" >&2
	fi
	rm -rf "$tmp"
	exit "$status"
}
trap cleanup_test EXIT
trap 'exit 1' HUP INT TERM
export HOME=$tmp/home
export UI_WIDTH=
export XDG_CONFIG_HOME=$tmp/config
export XDG_STATE_HOME=$tmp/state
mkdir -p "$HOME" "$tmp/prefix" "$tmp/bin"
printf '#!/bin/sh\\nexit 0\\n' > "$tmp/bin/pkg"
printf '#!/bin/sh\\nexit 0\\n' > "$tmp/bin/apt-get"
chmod 755 "$tmp/bin/pkg" "$tmp/bin/apt-get"
export PREFIX=$tmp/prefix
export PATH="$tmp/bin:$PATH"
sh "$runner" --list > "$tmp/task-list"
repo_root=$(CDPATH= cd -- "$install_root/.." && pwd -P)
. "$install_root/tasks/registry.sh"
. "$install_root/lib/backup.sh"

phase=registry-helper-scope
registry_lookup_id=outer-lookup
registry_field_number=outer-field
registry_id=outer-id
registry_parent=outer-parent
registry_parent_id=outer-parent-id
task_field config.tmux.config 1 >/dev/null
[ "$registry_lookup_id" = outer-lookup ]
[ "$registry_field_number" = outer-field ]
[ "$registry_id" = outer-id ]
[ "$registry_parent" = outer-parent ]
task_children config.tmux >/dev/null
[ "$registry_parent_id" = outer-parent-id ]
[ "$registry_id" = outer-id ]
selected_task=outer-selection
max_depth=outer-depth
UI_WIDTH=80
UI_BOLD=
UI_CYAN=
UI_RESET=
print_task_tree config.tmux 0 >/dev/null
[ "$selected_task" = outer-selection ]
[ "$max_depth" = outer-depth ]

phase=backup-directory-collision
backup_collision_root=$tmp/backup-collision
mkdir -p "$backup_collision_root/20261130-120000"
ln -s "$tmp/missing-backup-target" "$backup_collision_root/20261130-120000-1"
backup_collision=$(
	date() { printf '20261130-120000\n'; }
	backup_next_directory "$backup_collision_root"
)
[ "$backup_collision" = "$backup_collision_root/20261130-120000-2" ]

registry_roots=$(task_roots | tr '\n' ' ')
[ "$registry_roots" = "environment config tools projects " ] || {
	printf 'Task registry roots were parsed incorrectly: %s\n' "$registry_roots" >&2
	exit 1
}
registry_children=$(task_children config.tmux | tr '\n' ' ')
[ "$registry_children" = "config.tmux.tpm config.tmux.config " ] || {
	printf 'Task registry children were parsed incorrectly: %s\n' "$registry_children" >&2
	exit 1
}
[ "$(task_field config.tmux.config 6)" = tmux ]
[ "$(task_field config.tmux.config 8)" = task_cleanup_config ]
task_exists config.tmux.config
[ "$(task_category config.tmux.tpm)" = CONFIG ]

lookup_package() (
	platform=$1
	manager=$2
	tool=$3
	package_catalog_lookup "$tool" "$manager"
)

phase=package-mappings
linux_fish=$(lookup_package linux apt-get fish)
[ "$linux_fish" = fish ]
termux_gh=$(lookup_package termux pkg gh)
linux_gh=$(lookup_package linux apt-get gh)
linux_pacman_gh=$(lookup_package linux pacman gh)
linux_apk_gh=$(lookup_package linux apk gh)
linux_emerge_gh=$(lookup_package linux emerge gh)
linux_dnf_gh=$(lookup_package linux dnf gh)
linux_zypper_gh=$(lookup_package linux zypper gh)
linux_brew_gh=$(lookup_package linux brew gh)
macos_brew_gh=$(lookup_package macos brew gh)
freebsd_gh=$(lookup_package freebsd pkg gh)
openbsd_gh=$(lookup_package openbsd pkg_add gh)
[ "$termux_gh" = gh ]
[ "$linux_gh" = gh ]
[ "$linux_pacman_gh" = github-cli ]
[ "$linux_apk_gh" = github-cli ]
[ "$linux_emerge_gh" = dev-util/github-cli ]
[ "$linux_dnf_gh" = gh ]
[ "$linux_zypper_gh" = gh ]
[ "$linux_brew_gh" = gh ]
[ "$macos_brew_gh" = gh ]
[ "$freebsd_gh" = gh ]
[ "$openbsd_gh" = github-cli ]
termux_neovim=$(lookup_package termux pkg neovim)
linux_neovim=$(lookup_package linux apt-get neovim)
macos_neovim=$(lookup_package macos brew neovim)
freebsd_neovim=$(lookup_package freebsd pkg neovim)
openbsd_neovim=$(lookup_package openbsd pkg_add neovim)
[ "$termux_neovim" = neovim ]
[ "$linux_neovim" = neovim ]
[ "$macos_neovim" = neovim ]
[ "$freebsd_neovim" = neovim ]
[ "$openbsd_neovim" = neovim ]
termux_kew=$(lookup_package termux pkg kew)
termux_ranger=$(lookup_package termux pkg ranger)
termux_qalculate=$(lookup_package termux pkg qalculate)
termux_sdcv=$(lookup_package termux pkg sdcv)
linux_qalc=$(lookup_package linux apt-get qalculate)
linux_pacman_qalc=$(lookup_package linux pacman qalculate)
freebsd_kew=$(lookup_package freebsd pkg kew)
[ "$termux_kew" = kew ]
[ "$termux_ranger" = ranger ]
[ "$termux_qalculate" = qalc ]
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
grep -q "tools.gh" "$tmp/task-list"
grep -q "tools.concord" "$tmp/task-list"
sh "$runner" --task config.gh --dry-run > "$tmp/task-gh"
grep -q 'Deploy GitHub CLI configuration' "$tmp/task-gh"
sh "$runner" --task config.concord --dry-run > "$tmp/task-concord"
grep -q 'Install Concord (prebuilt where available; source build on Termux)' "$tmp/task-concord"
grep -q 'Deploy Concord configuration' "$tmp/task-concord"
sh "$runner" --task tools.concord --platform linux --dry-run > "$tmp/task-concord-linux"
grep -q 'Would install the verified Concord v2.7.0 prebuilt' "$tmp/task-concord-linux"
if grep -q 'cargo build' "$tmp/task-concord-linux"; then
	printf 'Generic Linux must not fall back to a source build.\\n' >&2
	exit 1
fi
grep -Fq 'ANDROID_NDK_HOME=${ANDROID_NDK_HOME:-$PREFIX}' "$repo_root/install/actions/install-concord.sh"
grep -Fq 'BINDGEN_EXTRA_CLANG_ARGS_aarch64_linux_android' "$repo_root/install/actions/install-concord.sh"
grep -Fq 'sha256sum' "$repo_root/install/actions/install-concord.sh"
grep -Fq 'x86_64-unknown-linux-gnu' "$repo_root/install/actions/install-concord.sh"
grep -Fq 'diff --git a/src/discord/voice/capture/encoder.rs' "$repo_root/patches/concord/termux.patch"
grep -Fq 'diff --git a/src/discord/voice/system_audio.rs' "$repo_root/patches/concord/termux.patch"
grep -Fq 'diff --git a/src/tui/clipboard.rs' "$repo_root/patches/concord/termux.patch"
grep -Fq 'default-features = false' "$repo_root/patches/concord/termux.patch"
PREFIX=$tmp/prefix CONCORD_SOURCE_DIR=$tmp/concord-source sh "$repo_root/install/actions/install-concord.sh" --platform termux --dry-run > "$tmp/task-concord-termux"
grep -q 'Would clone chojs23/concord at tag v2.7.0' "$tmp/task-concord-termux"
grep -q 'Would run cargo rustc' "$tmp/task-concord-termux"
grep -Fq 'cargo rustc --release --no-default-features --locked --bin concord -- -C link-arg=-lc++_shared' "$repo_root/install/actions/install-concord.sh"
tr '\n' ' ' < "$tmp/task-concord-termux" | sed 's/  */ /g' | grep -Fq 'Would install Termux build dependencies: rust, rust-std-aarch64-linux-android, cmake, clang, make, pkg-config, libopus.'
grep -Fq 'pkg install -y rust rust-std-aarch64-linux-android cmake clang make pkg-config libopus' "$repo_root/install/actions/install-concord.sh"
grep -Fq 'rustc --print target-libdir' "$repo_root/install/actions/install-concord.sh"
grep -Fq 'libstd-*.rlib' "$repo_root/install/actions/install-concord.sh"
if grep -Eq 'pkg install.*(libclang| opus)' "$repo_root/install/actions/install-concord.sh"; then
	printf 'Concord installer must use current Termux package names.\n' >&2
	exit 1
fi
grep -q "tools.sdcv" "$tmp/task-list"
grep -q "config.sdcv.dictionary" "$tmp/task-list"
grep -q "tools.neovim" "$tmp/task-list"
grep -q "config.nvim" "$tmp/task-list"
macos_fish=$(lookup_package macos brew fish)
freebsd_tmux=$(lookup_package freebsd pkg tmux)
openbsd_fish=$(lookup_package openbsd pkg_add fish)
linux_emerge_fish=$(lookup_package linux emerge fish)
[ "$macos_fish" = fish ]
[ "$freebsd_tmux" = tmux ]
[ "$openbsd_fish" = fish ]
[ "$linux_emerge_fish" = app-shells/fish ]

phase=package-manager-detection
detect_test_manager() (
	platform=$1
	PATH=$2
	printf() {
		echo "$2"
	}
	detect_package_manager
)

test_manager_detection() {
	manager=$1
	test_platform=$2
	manager_dir=$tmp/manager-$manager
	mkdir -p "$manager_dir"
	printf '#!/bin/sh\nexit 0\n' > "$manager_dir/$manager"
	chmod +x "$manager_dir/$manager"
	detected=$(detect_test_manager "$test_platform" "$manager_dir")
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

termux_firefox=$(lookup_package termux pkg firefox)
linux_firefox=$(lookup_package linux apt-get firefox)
macos_firefox=$(lookup_package macos brew firefox)
freebsd_firefox=$(lookup_package freebsd pkg firefox)
openbsd_firefox=$(lookup_package openbsd pkg_add firefox)
termux_browsh=$(lookup_package termux pkg browsh)
macos_browsh=$(lookup_package macos brew browsh)
[ "$termux_firefox" = firefox ]
[ "$linux_firefox" = firefox ]
[ "$macos_firefox" = "--cask,firefox" ]
[ "$freebsd_firefox" = firefox ]
[ "$openbsd_firefox" = firefox ]
[ "$termux_browsh" = browsh ]
[ "$macos_browsh" = browsh ]

phase=package-argument-parsing
package_argument_output=$(
	detect_package_manager() { printf 'mock-manager\n'; }
	package_catalog_lookup() { printf '%s\n' 'package with spaces,glob*'; }
	install_packages_with_manager() {
		printf 'manager=%s\n' "$1"
		shift
		for package do printf 'package=%s\n' "$package"; done
	}
	mkdir -p "$tmp/package-glob"
	: > "$tmp/package-glob/glob-expanded"
	cd "$tmp/package-glob"
	install_tool fixture
)
printf '%s\n' "$package_argument_output" > "$tmp/package-arguments"
grep -Fq 'manager=mock-manager' "$tmp/package-arguments"
grep -Fq 'package=package with spaces' "$tmp/package-arguments"
grep -Fq 'package=glob*' "$tmp/package-arguments"
if grep -Fq 'package=glob-expanded' "$tmp/package-arguments"; then
	printf 'A package catalog glob was expanded against the working directory.\n' >&2
	exit 1
fi

platform=linux
if package_catalog_lookup browsh apt-get; then
	printf "Browsh should not claim native apt support without a package mapping.\n" >&2
	exit 1
fi
if package_catalog_lookup browsh brew; then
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


phase=platform-detection
detect_platform_for_test() (
	system_override=$1
	platform=
	PREFIX=
	unset TERMUX_CHROOT TERMUX_PREFIX
	uname() { printf '%s\n' "$system_override"; }
	detect_platform
)

test_platform_detection() {
	system=$1
	expected=$2
	detected=$(detect_platform_for_test "$system")
	[ "$detected" = "$expected" ] || {
		printf 'Expected %s for %s, got %s.\n' "$expected" "$system" "$detected" >&2
		exit 1
	}
}

test_platform_detection Linux linux
test_platform_detection Darwin macos
test_platform_detection FreeBSD freebsd
test_platform_detection OpenBSD openbsd
termux_chroot_platform=$(
	platform=
	PREFIX=
	TERMUX_CHROOT=1
	uname() { echo Linux; }
	detect_platform
)
[ "$termux_chroot_platform" = termux ]
chroot_shell_setup=$(sh -c '
	repo_root=$1
	. "$repo_root/install/lib/ui.sh"
	. "$repo_root/install/tasks/handlers/environment.sh"
	UI_WIDTH=80
	ui_init
	dry_run=0
	TERMUX_CHROOT=1
	chsh() { printf "chsh should not run inside chroot\n" >&2; return 1; }
	task_environment_set_shell
' sh "$repo_root")
printf '%s\n' "$chroot_shell_setup" | tr -d '[:space:]' | grep -Fq 'leavingtheTermuxloginshellunchanged'

termux_bin=$tmp/termux-bin
mkdir -p "$termux_bin"
printf '#!/bin/sh\nexit 0\n' > "$termux_bin/pkg"
chmod +x "$termux_bin/pkg"
termux_platform=$(
	platform=
	PREFIX=/data/data/com.termux/files/usr
	PATH=$termux_bin
	printf() { echo "$2"; }
	uname() { echo Linux; }
	detect_platform
)
[ "$termux_platform" = termux ]

platform=linux
if package_catalog_lookup unknown-tool apt-get; then
	printf 'Unknown package mapping should fail.\n' >&2
	exit 1
fi
phase=deploy-config-argument-preservation
sed -n '/^deploy_config() {/,/^}/p' "$install_root/install.sh" > "$tmp/deploy-config-function.sh"
mkdir -p "$tmp/deploy-config-cwd/fish/conf.d"
: > "$tmp/deploy-config-cwd/fish/conf.d/with-glob.fish"
(
	repo_root=$repo_root
	dry_run=1
	platform=linux
	backup_replace=1
	non_interactive=1
	. "$tmp/deploy-config-function.sh"
	sh() {
		[ "$1" = "$repo_root/install/actions/deploy-config.sh" ] || return 1
		shift
		printf '%s\n' "$@" > "$tmp/deploy-config-arguments"
	}
	cd "$tmp/deploy-config-cwd"
	deploy_config fish --include 'fish/conf.d/space name.fish' --exclude 'fish/conf.d/with*glob.fish'
)
printf '%s\n' \
	--component fish \
	--include 'fish/conf.d/space name.fish' \
	--exclude 'fish/conf.d/with*glob.fish' \
	--dry-run --platform linux --backup-and-replace --non-interactive \
	> "$tmp/deploy-config-expected"
cmp "$tmp/deploy-config-expected" "$tmp/deploy-config-arguments"

phase=task-list-and-help
UI_WIDTH=80 sh "$runner" --print-help > "$tmp/help"
UI_WIDTH=80 sh "$runner" --help > "$tmp/help-alias"
cmp "$tmp/help" "$tmp/help-alias"
grep -q 'Install command' "$tmp/help"
grep -q 'dotfiles install|i \[OPTIONS\]' "$tmp/help"
grep -q -- '--skip|-s' "$tmp/help"
grep -q -- '--task|-t' "$tmp/help"
grep -q -- '--include|-i' "$tmp/help"
grep -q -- '--platform ' "$tmp/help"
grep -q -- '--profile|-p' "$tmp/help"
grep -q -- '--backup|-b' "$tmp/help"
grep -q -- '--dry-run|-d' "$tmp/help"
grep -q -- '--non-interactive|-n' "$tmp/help"
grep -q -- '--rm|-r \[ID\]' "$tmp/help"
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
UI_WIDTH=60 COLUMNS=60 sh "$runner" --list > "$tmp/task-list-narrow"
awk '
	/^  environment\.preflight/ { description_column = index($0, "Check prerequisites") }
	/the platform/ { continuation_column = match($0, /[^[:space:]]/) }
	END {
		if (description_column == 0 || continuation_column != description_column) {
			printf "Task list continuation alignment is incorrect (description=%d, continuation=%d).\n", description_column, continuation_column > "/dev/stderr"
			exit 1
		}
	}
' "$tmp/task-list-narrow"
sh "$runner" --task config.qalculate --dry-run > "$tmp/task-qalculate"
grep -q 'Deploy Qalculate configuration' "$tmp/task-qalculate"
sh "$runner" --task config.sdcv --dry-run > "$tmp/task-sdcv"
grep -q 'WordNet dictionary' "$tmp/task-sdcv"
grep -q 'stardict-dictd_www.dict.org_wn-2.4.2' "$tmp/task-sdcv"
sh "$runner" --task config.fish --dry-run > "$tmp/task-fish"
grep -q 'Selected 7 task actions' "$tmp/task-fish"
grep -q 'Deploy Fish configuration' "$tmp/task-fish"
if grep -Eq '^[0-9]+\[[0-9]+/\]' "$tmp/task-fish"; then
	printf 'Task heading fields are not formatted correctly.\n' >&2
	exit 1
fi
grep -q '^\[1/7\] \[ENVIRONMENT\] Check prerequisites' "$tmp/task-fish"
grep -q '^  \[done\] config.fish' "$tmp/task-fish"
grep -q 'Install Termux chroot support' "$tmp/task-fish"
grep -q 'Deploy Termux chroot startup integration' "$tmp/task-fish"
grep -Fq 'Summary: 7 completed, 0 failed, 0 blocked' "$tmp/task-fish"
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
grep -Fq 'Summary: 5 completed, 0 failed, 0 blocked' "$tmp/task-fish-no-chroot"
sh "$runner" --task tools --skip tools.browsh --skip tools.lazygit --dry-run > "$tmp/tools-no-chroot"
if grep -q 'Install Termux chroot support' "$tmp/tools-no-chroot"; then
	printf 'Dependency-only chroot tool ran as part of the tools group.\n' >&2
	exit 1
fi
sh "$runner" --task tools.chroot --dry-run > "$tmp/chroot-tool"
grep -q 'Install Termux chroot support' "$tmp/chroot-tool"

phase=profile-include-selection
sh "$runner" -p minimal --include tools.android-sdk --platform termux --dry-run > "$tmp/all-with-sdk"
grep -q 'Prepare the operating environment' "$tmp/all-with-sdk"
grep -q 'Set up application configurations' "$tmp/all-with-sdk"
grep -q 'Install Android SDK' "$tmp/all-with-sdk"
sh "$runner" --task tools.android-sdk -i tools.android-sdk --platform macos --dry-run > "$tmp/sdk-short-include"
[ "$(grep -c 'Destination:' "$tmp/sdk-short-include")" -eq 1 ]
sh "$runner" --task tools --skip tools.browsh --skip tools.lazygit --platform linux --dry-run > "$tmp/tools-default"
grep -q 'Install Android SDK' "$tmp/tools-default"
sh "$runner" --task environment.preflight --include tools.android-sdk --platform macos --dry-run > "$tmp/tools-with-sdk"
expected_destination=$(printf '%s' "Destination:$HOME/.local/share/android-sdk" | tr -d '[:space:]')
actual_output=$(tr -d '[:space:]' < "$tmp/tools-with-sdk")
case "$actual_output" in
	*"$expected_destination"*) ;;
	*)
		printf "Android SDK include did not report the expected destination. Output follows:\\n" >&2
		cat "$tmp/tools-with-sdk" >&2
		exit 1
		;;
esac
[ "$(grep -c 'Destination:' "$tmp/tools-with-sdk")" -eq 1 ]
sh "$runner" --task environment.preflight --include tools.android-sdk --include tools.android-sdk --platform macos --dry-run > "$tmp/tools-with-sdk-twice"
[ "$(grep -c 'Destination:' "$tmp/tools-with-sdk-twice")" -eq 1 ]
sh "$runner" --task environment.preflight --include tools.android-sdk --skip tools.android-sdk --platform macos --dry-run > "$tmp/tools-sdk-skipped"
if grep -q 'Destination:' "$tmp/tools-sdk-skipped"; then
	printf 'Skipping an included task did not take precedence.\n' >&2
	exit 1
fi
sh "$runner" --task tools.android-sdk --platform macos --dry-run > "$tmp/sdk-explicit"
actual_output=$(tr -d '[:space:]' < "$tmp/sdk-explicit")
case "$actual_output" in
	*"$expected_destination"*) ;;
	*)
		printf "Explicit Android SDK task did not report the expected destination. Output follows:\\n" >&2
		cat "$tmp/sdk-explicit" >&2
		exit 1
		;;
esac
sh "$runner" --task environment.preflight --include tools.rsync --platform linux --dry-run > "$tmp/include-ordinary"
grep -q 'Install rsync' "$tmp/include-ordinary"
if sh "$runner" --include tools.missing --dry-run > "$tmp/include-missing" 2>&1; then
	printf 'An unknown task was accepted by --include.\n' >&2
	exit 1
fi
grep -q 'unknown task: tools.missing' "$tmp/include-missing"
if sh "$runner" --remove --include tools.android-sdk --non-interactive > "$tmp/include-remove" 2>&1; then
	printf '%s\n' '--include was accepted by remove mode.' >&2
	exit 1
fi
grep -q -- '--include cannot be used with remove' "$tmp/include-remove"

phase=skipped-config-cleanup
CALLS=$tmp/skipped-cleanup-calls sh -c '
	repo_root=$1
	. "$repo_root/install/tasks/registry.sh"
	. "$repo_root/install/lib/task-runner.sh"
	skip_list=" config.fish.config config.fish.chroot config.nvim "
	deploy_config() { printf "%s\n" "$*" >> "$CALLS"; }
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
grep -q 'Remove managed link:' "$tmp/skipped-cleanup-dry-run"
tr -d '[:space:]' < "$tmp/skipped-cleanup-dry-run" | grep -q '00-termux-chroot.fish'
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
		backup_replace=0
		skip_list=" $SKIP_LIST "
		. "$repo_root/install/tasks/registry.sh"
		. "$repo_root/install/lib/task-runner.sh"
		cleanup_skipped_deployments
	' sh "$repo_root"
}

phase=tpm-cleanup
mock_bin=$tmp/mock-bin
mkdir -p "$mock_bin"
cat > "$mock_bin/git" <<'EOF'
#!/bin/sh
[ "$1" = -C ] || exit 1
case "$3" in
	remote) printf '%s\n' 'https://github.com/tmux-plugins/tpm' ;;
	status)
		[ ! -f "$2/.modified" ] || printf '%s\n' ' M tpm'
		;;
	*) exit 1 ;;
esac
EOF
chmod +x "$mock_bin/git"
PATH=$mock_bin:$PATH
export PATH

tpm_dir=$XDG_CONFIG_HOME/tmux/plugins/tpm
mkdir -p "$tpm_dir"
printf '#!/bin/sh\n' > "$tpm_dir/tpm"
chmod +x "$tpm_dir/tpm"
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
printf '#!/bin/sh\n# user change\n' > "$tpm_dir/tpm"
chmod +x "$tpm_dir/tpm"
: > "$tpm_dir/.modified"
cleanup_skipped_tasks 'config.tmux.tpm' 0 > "$tmp/tpm-cleanup-modified"
[ -f "$tpm_dir/tpm" ] || {
	printf 'Skipped TPM cleanup removed a modified checkout.\n' >&2
	exit 1
}
rm -rf "$tpm_dir"

phase=wordnet-cleanup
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

phase=wordnet-mirror-override
dictionary_mirror=https://mirror.example.invalid/wordnet.tar.xz
DOTFILES_SDCV_DICTIONARY_URL=$dictionary_mirror sh "$repo_root/install/actions/install-sdcv-dictionary.sh" --dry-run > "$tmp/wordnet-mirror"
grep -Fq "Archive: $dictionary_mirror" "$tmp/wordnet-mirror"

phase=task-selection-and-formatting
phase=task-selection-tmux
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
phase=task-selection-tmux-no-tpm
sh "$runner" --task config.tmux --skip config.tmux.tpm --dry-run > "$tmp/task-tmux-no-tpm"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-no-tpm"
if grep -q 'Would install TPM' "$tmp/task-tmux-no-tpm"; then
	printf 'Skipped TPM task was executed.\n' >&2
	exit 1
fi
phase=task-selection-tmux-config
sh "$runner" --task config.tmux.config --dry-run > "$tmp/task-tmux-config"
grep -q 'Deploy tmux configuration' "$tmp/task-tmux-config"
if grep -q 'Would install TPM' "$tmp/task-tmux-config"; then
	printf 'Selecting the config leaf unexpectedly ran TPM.\n' >&2
	exit 1
fi
phase=task-selection-shell
TERMUX_CHROOT= sh "$runner" --task environment.set-shell --dry-run > "$tmp/task-shell"
if ! grep -q 'Dry run:' "$tmp/task-shell" ||
	! grep -q 'login shell' "$tmp/task-shell" ||
	! grep -q 'Fish' "$tmp/task-shell"; then
	printf 'Login-shell task output did not contain the expected dry-run message. Output follows:\n' >&2
	cat "$tmp/task-shell" >&2
	exit 1
fi
phase=task-selection-invalid-dependency
if sh "$runner" --task config.fish --skip tools.fish --dry-run > /dev/null 2>&1; then
	printf 'A task with an explicitly skipped dependency should fail.\n' >&2
	exit 1
fi
phase=task-selection-removed-group
if sh "$runner" --group config > /dev/null 2>&1; then
	printf 'Removed --group option should be rejected.\n' >&2
	exit 1
fi
phase=task-selection-removed-skip-tpm
if sh "$runner" --skip-tpm > /dev/null 2>&1; then
	printf 'Removed --skip-tpm option should be rejected.\n' >&2
	exit 1
fi
phase=task-selection-unknown-task
if sh "$runner" --task unknown.task > /dev/null 2>&1; then
	printf 'Unknown task should have failed.\n' >&2
	exit 1
fi
phase=tpm-argument-validation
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
