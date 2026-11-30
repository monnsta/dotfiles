#!/bin/sh
set -eu
UI_WIDTH=
export UI_WIDTH

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
install_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
repo_root=$(CDPATH= cd -- "$install_root/.." && pwd -P)
cli=$repo_root/dotfiles
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM

UI_WIDTH=80 sh "$cli" help > "$tmp/help"
grep -q '^DOTFILES$' "$tmp/help"
grep -q '^  dotfiles COMMAND \[OPTIONS\]
grep -q 'install|i' "$tmp/help"
grep -q 'remove|r' "$tmp/help"
grep -q 'list|l' "$tmp/help"
grep -q 'help|h' "$tmp/help"
if grep -q '^  link ' "$tmp/help" || grep -q '^  test ' "$tmp/help"; then
	printf 'The main help should stay focused on the four primary commands.\n' >&2
	exit 1
fi

sh "$cli" list help > "$tmp/list-help"
for term in 'dotfiles list|l tasks' 'dotfiles list|l tests' 'install|i' 'remove|r' 'cleanup' 'backup' 'chroot' 'dotfiles test'; do
	grep -q "$term" "$tmp/list-help" || {
		printf 'Missing command or topic in list help: %s\n' "$term" >&2
		exit 1
	}
done

UI_WIDTH=80 sh "$cli" help --cmd install > "$tmp/install-help"
grep -q 'dotfiles install|i \[OPTIONS\]' "$tmp/install-help"
grep -q -- '--skip|-s' "$tmp/install-help"
grep -q -- '--task|-t' "$tmp/install-help"
grep -q -- '--platform|-p' "$tmp/install-help"
grep -q -- '--backup|-b' "$tmp/install-help"
grep -q -- '--dry-run|-d' "$tmp/install-help"
UI_WIDTH=80 sh "$cli" help remove > "$tmp/remove-help"
grep -q 'dotfiles remove|r \[OPTIONS\]' "$tmp/remove-help"
grep -q -- '--non-interactive|-n' "$tmp/remove-help"
grep -q 'without checking or installing dependencies' "$tmp/remove-help"
sh "$cli" help cleanup > "$tmp/cleanup-help"
grep -q 'does not install packages' "$tmp/cleanup-help"
sh "$cli" help chroot > "$tmp/chroot-help"
grep -q 'dotfiles install --rm config.fish.chroot' "$tmp/chroot-help"

sh "$cli" list tasks > "$tmp/tasks"
grep -q '^environment ' "$tmp/tasks"
grep -q 'environment.cli-link' "$tmp/tasks"
sh "$cli" list tasks --task config.tmux --depth 1 > "$tmp/tasks-tmux"
grep -q 'config.tmux' "$tmp/tasks-tmux"
grep -q 'config.tmux.tpm' "$tmp/tasks-tmux"
grep -q 'config.tmux.config' "$tmp/tasks-tmux"
if grep -q '^config ' "$tmp/tasks-tmux" || grep -q 'config.fish' "$tmp/tasks-tmux"; then
	printf 'Filtered task listing included tasks outside the selected subtree.\n' >&2
	exit 1
fi
sh "$cli" l tasks -t config.tmux -d 0 > "$tmp/tasks-tmux-root"
grep -q 'config.tmux' "$tmp/tasks-tmux-root"
if grep -q 'config.tmux.tpm' "$tmp/tasks-tmux-root"; then
	printf 'Depth zero should show only the selected task.\n' >&2
	exit 1
fi
if sh "$cli" list tasks --depth nope > "$tmp/invalid-depth" 2>&1; then
	printf 'Invalid task-list depth should be rejected.\n' >&2
	exit 1
fi

sh "$cli" list tests > "$tmp/tests"
grep -q '^  installer ' "$tmp/tests"
if grep -q 'installer.main' "$tmp/tests"; then
	printf 'Test cases should be hidden unless --show-cases is enabled.\n' >&2
	exit 1
fi
sh "$cli" list tests --show-cases y > "$tmp/tests-cases"
grep -q '^  installer ' "$tmp/tests-cases"
grep -q '^    installer.main
grep -q '^  framework ' "$tmp/tests-cases"
sh "$cli" list tests --test installer.main --show-cases > "$tmp/tests-case"
grep -q '^  installer ' "$tmp/tests-case"
grep -q '^    installer.main
if grep -q 'runner.main' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.main' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

sh "$cli" test --help > "$tmp/test-help"
grep -q 'dotfiles test \[SUITE\[.CASE\]\]' "$tmp/test-help"
sh "$cli" test layout > "$tmp/test-layout"
grep -q 'Tests: 1 passed, 0 failed' "$tmp/test-layout"

if sh "$cli" list tests --test unknown > "$tmp/unknown-suite" 2>&1; then
	printf 'Unknown test suites should be rejected.\n' >&2
	exit 1
fi
if sh "$cli" unknown > "$tmp/unknown-command" 2>&1; then
	printf 'Unknown commands should be rejected.\n' >&2
	exit 1
fi
if sh "$cli" link > "$tmp/removed-link-command" 2>&1; then
	printf 'The old link command should no longer be public.\n' >&2
	exit 1
fi

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .

HOME=$tmp/dry-run-home sh "$cli" install --help > "$tmp/install-command-help"
grep -q 'dotfiles install|i' "$tmp/install-command-help"

printf 'Dotfiles CLI tests passed.\n'
 "$tmp/help"
grep -q 'install|i' "$tmp/help"
grep -q 'remove|r' "$tmp/help"
grep -q 'list|l' "$tmp/help"
grep -q 'help|h' "$tmp/help"
if grep -q '^  link ' "$tmp/help" || grep -q '^  test ' "$tmp/help"; then
	printf 'The main help should stay focused on the four primary commands.\n' >&2
	exit 1
fi

sh "$cli" list help > "$tmp/list-help"
for term in 'dotfiles list|l tasks' 'dotfiles list|l tests' 'install|i' 'remove|r' 'cleanup' 'backup' 'chroot' 'dotfiles test'; do
	grep -q "$term" "$tmp/list-help" || {
		printf 'Missing command or topic in list help: %s\n' "$term" >&2
		exit 1
	}
done

UI_WIDTH=80 sh "$cli" help --cmd install > "$tmp/install-help"
grep -q 'dotfiles install|i \[OPTIONS\]' "$tmp/install-help"
grep -q -- '--skip|-s' "$tmp/install-help"
grep -q -- '--task|-t' "$tmp/install-help"
grep -q -- '--platform|-p' "$tmp/install-help"
grep -q -- '--backup|-b' "$tmp/install-help"
grep -q -- '--dry-run|-d' "$tmp/install-help"
UI_WIDTH=80 sh "$cli" help remove > "$tmp/remove-help"
grep -q 'dotfiles remove|r \[OPTIONS\]' "$tmp/remove-help"
grep -q -- '--non-interactive|-n' "$tmp/remove-help"
grep -q 'without checking or installing dependencies' "$tmp/remove-help"
sh "$cli" help cleanup > "$tmp/cleanup-help"
grep -q 'does not install packages' "$tmp/cleanup-help"
sh "$cli" help chroot > "$tmp/chroot-help"
grep -q 'dotfiles install --rm config.fish.chroot' "$tmp/chroot-help"

sh "$cli" list tasks > "$tmp/tasks"
grep -q '^environment ' "$tmp/tasks"
grep -q 'environment.cli-link' "$tmp/tasks"
sh "$cli" list tasks --task config.tmux --depth 1 > "$tmp/tasks-tmux"
grep -q 'config.tmux' "$tmp/tasks-tmux"
grep -q 'config.tmux.tpm' "$tmp/tasks-tmux"
grep -q 'config.tmux.config' "$tmp/tasks-tmux"
if grep -q '^config ' "$tmp/tasks-tmux" || grep -q 'config.fish' "$tmp/tasks-tmux"; then
	printf 'Filtered task listing included tasks outside the selected subtree.\n' >&2
	exit 1
fi
sh "$cli" l tasks -t config.tmux -d 0 > "$tmp/tasks-tmux-root"
grep -q 'config.tmux' "$tmp/tasks-tmux-root"
if grep -q 'config.tmux.tpm' "$tmp/tasks-tmux-root"; then
	printf 'Depth zero should show only the selected task.\n' >&2
	exit 1
fi
if sh "$cli" list tasks --depth nope > "$tmp/invalid-depth" 2>&1; then
	printf 'Invalid task-list depth should be rejected.\n' >&2
	exit 1
fi

sh "$cli" list tests > "$tmp/tests"
grep -q '^  installer ' "$tmp/tests"
if grep -q 'installer.main' "$tmp/tests"; then
	printf 'Test cases should be hidden unless --show-cases is enabled.\n' >&2
	exit 1
fi
sh "$cli" list tests --show-cases y > "$tmp/tests-cases"
grep -q '^  installer ' "$tmp/tests-cases"
grep -q '^    installer.main ' "$tmp/tests-cases"
grep -q '^  framework ' "$tmp/tests-cases"
sh "$cli" list tests --test installer.main --show-cases > "$tmp/tests-case"
grep -q '^  installer ' "$tmp/tests-case"
grep -q '^    installer.main ' "$tmp/tests-case"
if grep -q 'runner.main' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi

sh "$cli" test --help > "$tmp/test-help"
grep -q 'dotfiles test \[SUITE\[.CASE\]\]' "$tmp/test-help"
sh "$cli" test layout > "$tmp/test-layout"
grep -q 'Tests: 1 passed, 0 failed' "$tmp/test-layout"

if sh "$cli" list tests --test unknown > "$tmp/unknown-suite" 2>&1; then
	printf 'Unknown test suites should be rejected.\n' >&2
	exit 1
fi
if sh "$cli" unknown > "$tmp/unknown-command" 2>&1; then
	printf 'Unknown commands should be rejected.\n' >&2
	exit 1
fi
if sh "$cli" link > "$tmp/removed-link-command" 2>&1; then
	printf 'The old link command should no longer be public.\n' >&2
	exit 1
fi

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .

HOME=$tmp/dry-run-home sh "$cli" install --help > "$tmp/install-command-help"
grep -q 'dotfiles install|i' "$tmp/install-command-help"

printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-cases"
grep -q '^  framework ' "$tmp/tests-cases"
sh "$cli" list tests --test installer.main --show-cases > "$tmp/tests-case"
grep -q '^  installer ' "$tmp/tests-case"
grep -q '^    installer.main ' "$tmp/tests-case"
if grep -q 'runner.main' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi

sh "$cli" test --help > "$tmp/test-help"
grep -q 'dotfiles test \[SUITE\[.CASE\]\]' "$tmp/test-help"
sh "$cli" test layout > "$tmp/test-layout"
grep -q 'Tests: 1 passed, 0 failed' "$tmp/test-layout"

if sh "$cli" list tests --test unknown > "$tmp/unknown-suite" 2>&1; then
	printf 'Unknown test suites should be rejected.\n' >&2
	exit 1
fi
if sh "$cli" unknown > "$tmp/unknown-command" 2>&1; then
	printf 'Unknown commands should be rejected.\n' >&2
	exit 1
fi
if sh "$cli" link > "$tmp/removed-link-command" 2>&1; then
	printf 'The old link command should no longer be public.\n' >&2
	exit 1
fi

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .

HOME=$tmp/dry-run-home sh "$cli" install --help > "$tmp/install-command-help"
grep -q 'dotfiles install|i' "$tmp/install-command-help"

printf 'Dotfiles CLI tests passed.\n'
 "$tmp/help"
grep -q 'install|i' "$tmp/help"
grep -q 'remove|r' "$tmp/help"
grep -q 'list|l' "$tmp/help"
grep -q 'help|h' "$tmp/help"
if grep -q '^  link ' "$tmp/help" || grep -q '^  test ' "$tmp/help"; then
	printf 'The main help should stay focused on the four primary commands.\n' >&2
	exit 1
fi

sh "$cli" list help > "$tmp/list-help"
for term in 'dotfiles list|l tasks' 'dotfiles list|l tests' 'install|i' 'remove|r' 'cleanup' 'backup' 'chroot' 'dotfiles test'; do
	grep -q "$term" "$tmp/list-help" || {
		printf 'Missing command or topic in list help: %s\n' "$term" >&2
		exit 1
	}
done

UI_WIDTH=80 sh "$cli" help --cmd install > "$tmp/install-help"
grep -q 'dotfiles install|i \[OPTIONS\]' "$tmp/install-help"
grep -q -- '--skip|-s' "$tmp/install-help"
grep -q -- '--task|-t' "$tmp/install-help"
grep -q -- '--platform|-p' "$tmp/install-help"
grep -q -- '--backup|-b' "$tmp/install-help"
grep -q -- '--dry-run|-d' "$tmp/install-help"
UI_WIDTH=80 sh "$cli" help remove > "$tmp/remove-help"
grep -q 'dotfiles remove|r \[OPTIONS\]' "$tmp/remove-help"
grep -q -- '--non-interactive|-n' "$tmp/remove-help"
grep -q 'without checking or installing dependencies' "$tmp/remove-help"
sh "$cli" help cleanup > "$tmp/cleanup-help"
grep -q 'does not install packages' "$tmp/cleanup-help"
sh "$cli" help chroot > "$tmp/chroot-help"
grep -q 'dotfiles install --rm config.fish.chroot' "$tmp/chroot-help"

sh "$cli" list tasks > "$tmp/tasks"
grep -q '^environment ' "$tmp/tasks"
grep -q 'environment.cli-link' "$tmp/tasks"
sh "$cli" list tasks --task config.tmux --depth 1 > "$tmp/tasks-tmux"
grep -q 'config.tmux' "$tmp/tasks-tmux"
grep -q 'config.tmux.tpm' "$tmp/tasks-tmux"
grep -q 'config.tmux.config' "$tmp/tasks-tmux"
if grep -q '^config ' "$tmp/tasks-tmux" || grep -q 'config.fish' "$tmp/tasks-tmux"; then
	printf 'Filtered task listing included tasks outside the selected subtree.\n' >&2
	exit 1
fi
sh "$cli" l tasks -t config.tmux -d 0 > "$tmp/tasks-tmux-root"
grep -q 'config.tmux' "$tmp/tasks-tmux-root"
if grep -q 'config.tmux.tpm' "$tmp/tasks-tmux-root"; then
	printf 'Depth zero should show only the selected task.\n' >&2
	exit 1
fi
if sh "$cli" list tasks --depth nope > "$tmp/invalid-depth" 2>&1; then
	printf 'Invalid task-list depth should be rejected.\n' >&2
	exit 1
fi

sh "$cli" list tests > "$tmp/tests"
grep -q '^  installer ' "$tmp/tests"
if grep -q 'installer.main' "$tmp/tests"; then
	printf 'Test cases should be hidden unless --show-cases is enabled.\n' >&2
	exit 1
fi
sh "$cli" list tests --show-cases y > "$tmp/tests-cases"
grep -q '^  installer ' "$tmp/tests-cases"
grep -q '^    installer.main ' "$tmp/tests-cases"
grep -q '^  framework ' "$tmp/tests-cases"
sh "$cli" list tests --test installer.main --show-cases > "$tmp/tests-case"
grep -q '^  installer ' "$tmp/tests-case"
grep -q '^    installer.main ' "$tmp/tests-case"
if grep -q 'runner.main' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi

sh "$cli" test --help > "$tmp/test-help"
grep -q 'dotfiles test \[SUITE\[.CASE\]\]' "$tmp/test-help"
sh "$cli" test layout > "$tmp/test-layout"
grep -q 'Tests: 1 passed, 0 failed' "$tmp/test-layout"

if sh "$cli" list tests --test unknown > "$tmp/unknown-suite" 2>&1; then
	printf 'Unknown test suites should be rejected.\n' >&2
	exit 1
fi
if sh "$cli" unknown > "$tmp/unknown-command" 2>&1; then
	printf 'Unknown commands should be rejected.\n' >&2
	exit 1
fi
if sh "$cli" link > "$tmp/removed-link-command" 2>&1; then
	printf 'The old link command should no longer be public.\n' >&2
	exit 1
fi

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .

HOME=$tmp/dry-run-home sh "$cli" install --help > "$tmp/install-command-help"
grep -q 'dotfiles install|i' "$tmp/install-command-help"

printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-case"
if grep -q 'runner.main' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi

sh "$cli" test --help > "$tmp/test-help"
grep -q 'dotfiles test \[SUITE\[.CASE\]\]' "$tmp/test-help"
sh "$cli" test layout > "$tmp/test-layout"
grep -q 'Tests: 1 passed, 0 failed' "$tmp/test-layout"

if sh "$cli" list tests --test unknown > "$tmp/unknown-suite" 2>&1; then
	printf 'Unknown test suites should be rejected.\n' >&2
	exit 1
fi
if sh "$cli" unknown > "$tmp/unknown-command" 2>&1; then
	printf 'Unknown commands should be rejected.\n' >&2
	exit 1
fi
if sh "$cli" link > "$tmp/removed-link-command" 2>&1; then
	printf 'The old link command should no longer be public.\n' >&2
	exit 1
fi

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .

HOME=$tmp/dry-run-home sh "$cli" install --help > "$tmp/install-command-help"
grep -q 'dotfiles install|i' "$tmp/install-command-help"

printf 'Dotfiles CLI tests passed.\n'
 "$tmp/help"
grep -q 'install|i' "$tmp/help"
grep -q 'remove|r' "$tmp/help"
grep -q 'list|l' "$tmp/help"
grep -q 'help|h' "$tmp/help"
if grep -q '^  link ' "$tmp/help" || grep -q '^  test ' "$tmp/help"; then
	printf 'The main help should stay focused on the four primary commands.\n' >&2
	exit 1
fi

sh "$cli" list help > "$tmp/list-help"
for term in 'dotfiles list|l tasks' 'dotfiles list|l tests' 'install|i' 'remove|r' 'cleanup' 'backup' 'chroot' 'dotfiles test'; do
	grep -q "$term" "$tmp/list-help" || {
		printf 'Missing command or topic in list help: %s\n' "$term" >&2
		exit 1
	}
done

UI_WIDTH=80 sh "$cli" help --cmd install > "$tmp/install-help"
grep -q 'dotfiles install|i \[OPTIONS\]' "$tmp/install-help"
grep -q -- '--skip|-s' "$tmp/install-help"
grep -q -- '--task|-t' "$tmp/install-help"
grep -q -- '--platform|-p' "$tmp/install-help"
grep -q -- '--backup|-b' "$tmp/install-help"
grep -q -- '--dry-run|-d' "$tmp/install-help"
UI_WIDTH=80 sh "$cli" help remove > "$tmp/remove-help"
grep -q 'dotfiles remove|r \[OPTIONS\]' "$tmp/remove-help"
grep -q -- '--non-interactive|-n' "$tmp/remove-help"
grep -q 'without checking or installing dependencies' "$tmp/remove-help"
sh "$cli" help cleanup > "$tmp/cleanup-help"
grep -q 'does not install packages' "$tmp/cleanup-help"
sh "$cli" help chroot > "$tmp/chroot-help"
grep -q 'dotfiles install --rm config.fish.chroot' "$tmp/chroot-help"

sh "$cli" list tasks > "$tmp/tasks"
grep -q '^environment ' "$tmp/tasks"
grep -q 'environment.cli-link' "$tmp/tasks"
sh "$cli" list tasks --task config.tmux --depth 1 > "$tmp/tasks-tmux"
grep -q 'config.tmux' "$tmp/tasks-tmux"
grep -q 'config.tmux.tpm' "$tmp/tasks-tmux"
grep -q 'config.tmux.config' "$tmp/tasks-tmux"
if grep -q '^config ' "$tmp/tasks-tmux" || grep -q 'config.fish' "$tmp/tasks-tmux"; then
	printf 'Filtered task listing included tasks outside the selected subtree.\n' >&2
	exit 1
fi
sh "$cli" l tasks -t config.tmux -d 0 > "$tmp/tasks-tmux-root"
grep -q 'config.tmux' "$tmp/tasks-tmux-root"
if grep -q 'config.tmux.tpm' "$tmp/tasks-tmux-root"; then
	printf 'Depth zero should show only the selected task.\n' >&2
	exit 1
fi
if sh "$cli" list tasks --depth nope > "$tmp/invalid-depth" 2>&1; then
	printf 'Invalid task-list depth should be rejected.\n' >&2
	exit 1
fi

sh "$cli" list tests > "$tmp/tests"
grep -q '^  installer ' "$tmp/tests"
if grep -q 'installer.main' "$tmp/tests"; then
	printf 'Test cases should be hidden unless --show-cases is enabled.\n' >&2
	exit 1
fi
sh "$cli" list tests --show-cases y > "$tmp/tests-cases"
grep -q '^  installer ' "$tmp/tests-cases"
grep -q '^    installer.main ' "$tmp/tests-cases"
grep -q '^  framework ' "$tmp/tests-cases"
sh "$cli" list tests --test installer.main --show-cases > "$tmp/tests-case"
grep -q '^  installer ' "$tmp/tests-case"
grep -q '^    installer.main ' "$tmp/tests-case"
if grep -q 'runner.main' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi

sh "$cli" test --help > "$tmp/test-help"
grep -q 'dotfiles test \[SUITE\[.CASE\]\]' "$tmp/test-help"
sh "$cli" test layout > "$tmp/test-layout"
grep -q 'Tests: 1 passed, 0 failed' "$tmp/test-layout"

if sh "$cli" list tests --test unknown > "$tmp/unknown-suite" 2>&1; then
	printf 'Unknown test suites should be rejected.\n' >&2
	exit 1
fi
if sh "$cli" unknown > "$tmp/unknown-command" 2>&1; then
	printf 'Unknown commands should be rejected.\n' >&2
	exit 1
fi
if sh "$cli" link > "$tmp/removed-link-command" 2>&1; then
	printf 'The old link command should no longer be public.\n' >&2
	exit 1
fi

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .

HOME=$tmp/dry-run-home sh "$cli" install --help > "$tmp/install-command-help"
grep -q 'dotfiles install|i' "$tmp/install-command-help"

printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-cases"
grep -q '^  framework ' "$tmp/tests-cases"
sh "$cli" list tests --test installer.main --show-cases > "$tmp/tests-case"
grep -q '^  installer ' "$tmp/tests-case"
grep -q '^    installer.main ' "$tmp/tests-case"
if grep -q 'runner.main' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi

sh "$cli" test --help > "$tmp/test-help"
grep -q 'dotfiles test \[SUITE\[.CASE\]\]' "$tmp/test-help"
sh "$cli" test layout > "$tmp/test-layout"
grep -q 'Tests: 1 passed, 0 failed' "$tmp/test-layout"

if sh "$cli" list tests --test unknown > "$tmp/unknown-suite" 2>&1; then
	printf 'Unknown test suites should be rejected.\n' >&2
	exit 1
fi
if sh "$cli" unknown > "$tmp/unknown-command" 2>&1; then
	printf 'Unknown commands should be rejected.\n' >&2
	exit 1
fi
if sh "$cli" link > "$tmp/removed-link-command" 2>&1; then
	printf 'The old link command should no longer be public.\n' >&2
	exit 1
fi

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .

HOME=$tmp/dry-run-home sh "$cli" install --help > "$tmp/install-command-help"
grep -q 'dotfiles install|i' "$tmp/install-command-help"

printf 'Dotfiles CLI tests passed.\n'
 "$tmp/help"
grep -q 'install|i' "$tmp/help"
grep -q 'remove|r' "$tmp/help"
grep -q 'list|l' "$tmp/help"
grep -q 'help|h' "$tmp/help"
if grep -q '^  link ' "$tmp/help" || grep -q '^  test ' "$tmp/help"; then
	printf 'The main help should stay focused on the four primary commands.\n' >&2
	exit 1
fi

sh "$cli" list help > "$tmp/list-help"
for term in 'dotfiles list|l tasks' 'dotfiles list|l tests' 'install|i' 'remove|r' 'cleanup' 'backup' 'chroot' 'dotfiles test'; do
	grep -q "$term" "$tmp/list-help" || {
		printf 'Missing command or topic in list help: %s\n' "$term" >&2
		exit 1
	}
done

UI_WIDTH=80 sh "$cli" help --cmd install > "$tmp/install-help"
grep -q 'dotfiles install|i \[OPTIONS\]' "$tmp/install-help"
grep -q -- '--skip|-s' "$tmp/install-help"
grep -q -- '--task|-t' "$tmp/install-help"
grep -q -- '--platform|-p' "$tmp/install-help"
grep -q -- '--backup|-b' "$tmp/install-help"
grep -q -- '--dry-run|-d' "$tmp/install-help"
UI_WIDTH=80 sh "$cli" help remove > "$tmp/remove-help"
grep -q 'dotfiles remove|r \[OPTIONS\]' "$tmp/remove-help"
grep -q -- '--non-interactive|-n' "$tmp/remove-help"
grep -q 'without checking or installing dependencies' "$tmp/remove-help"
sh "$cli" help cleanup > "$tmp/cleanup-help"
grep -q 'does not install packages' "$tmp/cleanup-help"
sh "$cli" help chroot > "$tmp/chroot-help"
grep -q 'dotfiles install --rm config.fish.chroot' "$tmp/chroot-help"

sh "$cli" list tasks > "$tmp/tasks"
grep -q '^environment ' "$tmp/tasks"
grep -q 'environment.cli-link' "$tmp/tasks"
sh "$cli" list tasks --task config.tmux --depth 1 > "$tmp/tasks-tmux"
grep -q 'config.tmux' "$tmp/tasks-tmux"
grep -q 'config.tmux.tpm' "$tmp/tasks-tmux"
grep -q 'config.tmux.config' "$tmp/tasks-tmux"
if grep -q '^config ' "$tmp/tasks-tmux" || grep -q 'config.fish' "$tmp/tasks-tmux"; then
	printf 'Filtered task listing included tasks outside the selected subtree.\n' >&2
	exit 1
fi
sh "$cli" l tasks -t config.tmux -d 0 > "$tmp/tasks-tmux-root"
grep -q 'config.tmux' "$tmp/tasks-tmux-root"
if grep -q 'config.tmux.tpm' "$tmp/tasks-tmux-root"; then
	printf 'Depth zero should show only the selected task.\n' >&2
	exit 1
fi
if sh "$cli" list tasks --depth nope > "$tmp/invalid-depth" 2>&1; then
	printf 'Invalid task-list depth should be rejected.\n' >&2
	exit 1
fi

sh "$cli" list tests > "$tmp/tests"
grep -q '^  installer ' "$tmp/tests"
if grep -q 'installer.main' "$tmp/tests"; then
	printf 'Test cases should be hidden unless --show-cases is enabled.\n' >&2
	exit 1
fi
sh "$cli" list tests --show-cases y > "$tmp/tests-cases"
grep -q '^  installer ' "$tmp/tests-cases"
grep -q '^    installer.main ' "$tmp/tests-cases"
grep -q '^  framework ' "$tmp/tests-cases"
sh "$cli" list tests --test installer.main --show-cases > "$tmp/tests-case"
grep -q '^  installer ' "$tmp/tests-case"
grep -q '^    installer.main ' "$tmp/tests-case"
if grep -q 'runner.main' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi

sh "$cli" test --help > "$tmp/test-help"
grep -q 'dotfiles test \[SUITE\[.CASE\]\]' "$tmp/test-help"
sh "$cli" test layout > "$tmp/test-layout"
grep -q 'Tests: 1 passed, 0 failed' "$tmp/test-layout"

if sh "$cli" list tests --test unknown > "$tmp/unknown-suite" 2>&1; then
	printf 'Unknown test suites should be rejected.\n' >&2
	exit 1
fi
if sh "$cli" unknown > "$tmp/unknown-command" 2>&1; then
	printf 'Unknown commands should be rejected.\n' >&2
	exit 1
fi
if sh "$cli" link > "$tmp/removed-link-command" 2>&1; then
	printf 'The old link command should no longer be public.\n' >&2
	exit 1
fi

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .

HOME=$tmp/dry-run-home sh "$cli" install --help > "$tmp/install-command-help"
grep -q 'dotfiles install|i' "$tmp/install-command-help"

printf 'Dotfiles CLI tests passed.\n'
