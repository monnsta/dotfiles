#!/bin/sh
set -eu
UI_WIDTH=80
export UI_WIDTH

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
install_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
repo_root=$(CDPATH= cd -- "$install_root/.." && pwd -P)
cli=$repo_root/dotfiles
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM

UI_WIDTH=80 sh "$cli" help > "$tmp/help"
grep -q '^DOTFILES SETUP$' "$tmp/help"
grep -q '^  dotfiles COMMAND \[OPTIONS\]$' "$tmp/help"
grep -q 'install|i' "$tmp/help"
grep -q 'remove|r' "$tmp/help"
grep -q 'list|l' "$tmp/help"
grep -q 'help|h' "$tmp/help"
grep -q 'test|t' "$tmp/help"
grep -q 'tasks' "$tmp/help"
grep -q 'tests' "$tmp/help"
grep -q 'configuration' "$tmp/help"
grep -q 'packages' "$tmp/help"
grep -q '^  list tasks|t ' "$tmp/help"
grep -q '^  list tests|ts ' "$tmp/help"
grep -q '^  configuration|config ' "$tmp/help"
grep -q '^  tasks ' "$tmp/help"
grep -q '^  packages ' "$tmp/help"
grep -q 'remove|r' "$tmp/help"
if grep -q 'remove|rm|r' "$tmp/help"; then
	printf 'Remove command should expose one short alias.\n' >&2
	exit 1
fi
if grep -q '^  link ' "$tmp/help"; then
	printf 'The removed link command must not appear in main help.\n' >&2
	exit 1
fi

sh "$cli" help > "$tmp/help"
grep -q 'dotfiles help \[COMMAND \[SECTION\]\|TOPIC\]' "$tmp/help"
sh "$cli" help i > "$tmp/install-help-alias"
grep -q 'dotfiles install|i' "$tmp/install-help-alias"
sh "$cli" help r > "$tmp/remove-help-alias"
grep -q 'dotfiles remove|r' "$tmp/remove-help-alias"
sh "$cli" help config > "$tmp/config-topic-alias"
grep -q 'Topic: configuration' "$tmp/config-topic-alias"
sh "$cli" h list tasks > "$tmp/list-tasks-help-alias"
grep -q 'dotfiles list|l tasks|t' "$tmp/list-tasks-help-alias"
sh "$cli" help list t > "$tmp/list-tasks-short-help"
grep -q 'dotfiles list|l tasks|t' "$tmp/list-tasks-short-help"
sh "$cli" help list ts > "$tmp/list-tests-short-help"
grep -q 'dotfiles list|l tests|ts' "$tmp/list-tests-short-help"
sh "$cli" help list > "$tmp/list-help"
sh "$cli" help list tasks > "$tmp/list-tasks-help"
sh "$cli" help list tests > "$tmp/list-tests-help"
grep -q 'dotfiles list|l \[tasks|t|tests|ts\] \[OPTIONS\]' "$tmp/list-help"
grep -q 'list tasks' "$tmp/list-help"
grep -q 'list tests' "$tmp/list-help"
grep -q -- '--task|-t' "$tmp/list-tasks-help"
grep -q -- '--depth|-d' "$tmp/list-tasks-help"
grep -q -- '--all|-a' "$tmp/list-tasks-help"
grep -q -- '--test|-t' "$tmp/list-tests-help"
grep -q -- '--show-cases|-s' "$tmp/list-tests-help"
grep -q 'dotfiles list|l tasks|t' "$tmp/list-tasks-help"
grep -q 'dotfiles list|l tests|ts' "$tmp/list-tests-help"
UI_WIDTH=40 sh "$cli" help > "$tmp/help-narrow"
if awk 'length($0) > 40 { exit 1 }' "$tmp/help-narrow"; then :; else
	printf 'Main help exceeded the configured narrow terminal width.\n' >&2
	exit 1
fi
if sh "$cli" list help > "$tmp/removed-list-help" 2>&1; then
	printf 'List should not expose a separate help subcommand.\n' >&2
	exit 1
fi
if sh "$cli" list tasks help > "$tmp/removed-task-help" 2>&1; then
	printf 'Task listing should not expose a help subcommand.\n' >&2
	exit 1
fi
for term in 'install|i' 'remove|r' 'list|l' 'help|h' 'test|t' 'tasks' 'tests' 'cleanup' 'backup' 'chroot' 'configuration' 'packages'; do
	grep -q "$term" "$tmp/help" || {
		printf 'Missing command or topic in main help: %s\n' "$term" >&2
		exit 1
	}
done

UI_WIDTH=80 sh "$cli" help install > "$tmp/install-help"
if sh "$cli" install --help > "$tmp/removed-install-help" 2>&1; then
	printf 'Install should use the central help command.\n' >&2
	exit 1
fi
if sh "$cli" remove --help > "$tmp/removed-remove-help" 2>&1; then
	printf 'Remove should use the central help command.\n' >&2
	exit 1
fi
grep -q 'Use dotfiles help install' "$tmp/removed-install-help"
grep -q 'Use dotfiles help remove' "$tmp/removed-remove-help"
if sh "$cli" install -h > "$tmp/removed-install-short-help" 2>&1; then
	printf 'Install should reject its inline short help flag.\n' >&2
	exit 1
fi
if sh "$cli" remove -h > "$tmp/removed-remove-short-help" 2>&1; then
	printf 'Remove should reject its inline short help flag.\n' >&2
	exit 1
fi
grep -q 'dotfiles install|i \[OPTIONS\]' "$tmp/install-help"
grep -q -- '--rm|-r' "$tmp/install-help"
grep -q -- '--skip|-s' "$tmp/install-help"
grep -q -- '--task|-t' "$tmp/install-help"
grep -q -- '--platform|-p' "$tmp/install-help"
grep -q -- '--backup|-b' "$tmp/install-help"
grep -q -- '--dry-run|-d' "$tmp/install-help"
UI_WIDTH=80 sh "$cli" help remove > "$tmp/remove-help"
grep -q 'dotfiles remove|r \[OPTIONS\]' "$tmp/remove-help"
grep -q -- '--non-interactive|-n' "$tmp/remove-help"
grep -q 'without checking or installing' "$tmp/remove-help"
grep -q 'dependencies' "$tmp/remove-help"
sh "$cli" help cleanup > "$tmp/cleanup-help"
grep -q 'does not install packages' "$tmp/cleanup-help"
sh "$cli" help chroot > "$tmp/chroot-help"
grep -q 'dotfiles install --rm config.fish.chroot' "$tmp/chroot-help"

sh "$cli" list tasks > "$tmp/tasks"
sh "$cli" l t config > "$tmp/tasks-short-alias"
grep -q 'config.fish' "$tmp/tasks-short-alias"
sh "$cli" l ts > "$tmp/tests-short-alias"
grep -q '^  installer ' "$tmp/tests-short-alias"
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
if grep -q 'installer.deployment' "$tmp/tests"; then
	printf 'Test cases should be hidden unless --show-cases is enabled.\n' >&2
	exit 1
fi
sh "$cli" list tests --show-cases y > "$tmp/tests-cases"
grep -q '^  installer ' "$tmp/tests-cases"
grep -q '^    installer.deployment$' "$tmp/tests-cases"
grep -q '^      Configuration deployment' "$tmp/tests-cases"
grep -q '^  framework ' "$tmp/tests-cases"
UI_WIDTH=40 sh "$cli" list tests --show-cases y > "$tmp/tests-narrow"
if awk 'length($0) > 40 { exit 1 }' "$tmp/tests-narrow"; then :; else
	printf 'Test listing exceeded the configured narrow terminal width.\\n' >&2
	exit 1
fi
grep -q '^    installer.deploymentsh "$cli" list tests --test installer.deployment --show-cases > "$tmp/tests-case"
grep -q '^  installer ' "$tmp/tests-case"
grep -q '^    installer.deployment$' "$tmp/tests-case"
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

sh "$cli" test layout > "$tmp/test-layout"
grep -q 'Tests: 1 passed, 0 failed' "$tmp/test-layout"
sh "$cli" test --quiet layout > "$tmp/test-layout-quiet"
grep -Fq '.' "$tmp/test-layout-quiet"
grep -Fq '.' "$tmp/test-layout-quiet"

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-cases"
grep -q '^  framework ' "$tmp/tests-cases"
sh "$cli" list tests --test installer.deployment --show-cases > "$tmp/tests-case"
grep -q '^  installer ' "$tmp/tests-case"
grep -q '^    installer.deployment$' "$tmp/tests-case"
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-case"
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-cases"
grep -q '^  framework ' "$tmp/tests-cases"
sh "$cli" list tests --test installer.deployment --show-cases > "$tmp/tests-case"
grep -q '^  installer ' "$tmp/tests-case"
grep -q '^    installer.deployment$' "$tmp/tests-case"
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-cases"
grep -q '^  framework ' "$tmp/tests-cases"
sh "$cli" list tests --test installer.deployment --show-cases > "$tmp/tests-case"
grep -q '^  installer ' "$tmp/tests-case"
grep -q '^    deployment
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

sh "$cli" test layout > "$tmp/test-layout"
grep -q 'Tests: 1 passed, 0 failed' "$tmp/test-layout"
sh "$cli" test --quiet layout > "$tmp/test-layout-quiet"
grep -Fq '.' "$tmp/test-layout-quiet"
grep -Fq '.' "$tmp/test-layout-quiet"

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-cases"
grep -q '^  framework ' "$tmp/tests-cases"
sh "$cli" list tests --test installer.deployment --show-cases > "$tmp/tests-case"
grep -q '^  installer ' "$tmp/tests-case"
grep -q '^    installer.deployment$' "$tmp/tests-case"
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-case"
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-cases"
grep -q '^  framework ' "$tmp/tests-cases"
sh "$cli" list tests --test installer.deployment --show-cases > "$tmp/tests-case"
grep -q '^  installer ' "$tmp/tests-case"
grep -q '^    installer.deployment$' "$tmp/tests-case"
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-case"
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

sh "$cli" test layout > "$tmp/test-layout"
grep -q 'Tests: 1 passed, 0 failed' "$tmp/test-layout"
sh "$cli" test --quiet layout > "$tmp/test-layout-quiet"
grep -Fq '.' "$tmp/test-layout-quiet"
grep -Fq '.' "$tmp/test-layout-quiet"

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-cases"
grep -q '^  framework ' "$tmp/tests-cases"
sh "$cli" list tests --test installer.deployment --show-cases > "$tmp/tests-case"
grep -q '^  installer ' "$tmp/tests-case"
grep -q '^    installer.deployment$' "$tmp/tests-case"
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-case"
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-cases"
grep -q '^  framework ' "$tmp/tests-cases"
sh "$cli" list tests --test installer.deployment --show-cases > "$tmp/tests-case"
grep -q '^  installer ' "$tmp/tests-case"
grep -q '^    installer.deployment$' "$tmp/tests-case"
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-cases"
grep -q '^  framework ' "$tmp/tests-cases"
sh "$cli" list tests --test installer.deployment --show-cases > "$tmp/tests-case"
grep -q '^  installer ' "$tmp/tests-case"
grep -q '^    deployment
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

sh "$cli" test layout > "$tmp/test-layout"
grep -q 'Tests: 1 passed, 0 failed' "$tmp/test-layout"
sh "$cli" test --quiet layout > "$tmp/test-layout-quiet"
grep -Fq '.' "$tmp/test-layout-quiet"
grep -Fq '.' "$tmp/test-layout-quiet"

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-cases"
grep -q '^  framework ' "$tmp/tests-cases"
sh "$cli" list tests --test installer.deployment --show-cases > "$tmp/tests-case"
grep -q '^  installer ' "$tmp/tests-case"
grep -q '^    installer.deployment$' "$tmp/tests-case"
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-case"
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-cases"
grep -q '^  framework ' "$tmp/tests-cases"
sh "$cli" list tests --test installer.deployment --show-cases > "$tmp/tests-case"
grep -q '^  installer ' "$tmp/tests-case"
grep -q '^    installer.deployment$' "$tmp/tests-case"
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-narrow"
sh "$cli" list tests --test installer.deployment --show-cases > "$tmp/tests-case"
grep -q '^  installer ' "$tmp/tests-case"
grep -q '^    installer.deployment$' "$tmp/tests-case"
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

sh "$cli" test layout > "$tmp/test-layout"
grep -q 'Tests: 1 passed, 0 failed' "$tmp/test-layout"
sh "$cli" test --quiet layout > "$tmp/test-layout-quiet"
grep -Fq '.' "$tmp/test-layout-quiet"
grep -Fq '.' "$tmp/test-layout-quiet"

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-cases"
grep -q '^  framework ' "$tmp/tests-cases"
sh "$cli" list tests --test installer.deployment --show-cases > "$tmp/tests-case"
grep -q '^  installer ' "$tmp/tests-case"
grep -q '^    installer.deployment$' "$tmp/tests-case"
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-case"
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-cases"
grep -q '^  framework ' "$tmp/tests-cases"
sh "$cli" list tests --test installer.deployment --show-cases > "$tmp/tests-case"
grep -q '^  installer ' "$tmp/tests-case"
grep -q '^    installer.deployment$' "$tmp/tests-case"
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-cases"
grep -q '^  framework ' "$tmp/tests-cases"
sh "$cli" list tests --test installer.deployment --show-cases > "$tmp/tests-case"
grep -q '^  installer ' "$tmp/tests-case"
grep -q '^    deployment
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

sh "$cli" test layout > "$tmp/test-layout"
grep -q 'Tests: 1 passed, 0 failed' "$tmp/test-layout"
sh "$cli" test --quiet layout > "$tmp/test-layout-quiet"
grep -Fq '.' "$tmp/test-layout-quiet"
grep -Fq '.' "$tmp/test-layout-quiet"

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-cases"
grep -q '^  framework ' "$tmp/tests-cases"
sh "$cli" list tests --test installer.deployment --show-cases > "$tmp/tests-case"
grep -q '^  installer ' "$tmp/tests-case"
grep -q '^    installer.deployment$' "$tmp/tests-case"
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-case"
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-cases"
grep -q '^  framework ' "$tmp/tests-cases"
sh "$cli" list tests --test installer.deployment --show-cases > "$tmp/tests-case"
grep -q '^  installer ' "$tmp/tests-case"
grep -q '^    installer.deployment$' "$tmp/tests-case"
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-case"
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

sh "$cli" test layout > "$tmp/test-layout"
grep -q 'Tests: 1 passed, 0 failed' "$tmp/test-layout"
sh "$cli" test --quiet layout > "$tmp/test-layout-quiet"
grep -Fq '.' "$tmp/test-layout-quiet"
grep -Fq '.' "$tmp/test-layout-quiet"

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-cases"
grep -q '^  framework ' "$tmp/tests-cases"
sh "$cli" list tests --test installer.deployment --show-cases > "$tmp/tests-case"
grep -q '^  installer ' "$tmp/tests-case"
grep -q '^    installer.deployment$' "$tmp/tests-case"
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-case"
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-cases"
grep -q '^  framework ' "$tmp/tests-cases"
sh "$cli" list tests --test installer.deployment --show-cases > "$tmp/tests-case"
grep -q '^  installer ' "$tmp/tests-case"
grep -q '^    installer.deployment$' "$tmp/tests-case"
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-cases"
grep -q '^  framework ' "$tmp/tests-cases"
sh "$cli" list tests --test installer.deployment --show-cases > "$tmp/tests-case"
grep -q '^  installer ' "$tmp/tests-case"
grep -q '^    deployment
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

sh "$cli" test layout > "$tmp/test-layout"
grep -q 'Tests: 1 passed, 0 failed' "$tmp/test-layout"
sh "$cli" test --quiet layout > "$tmp/test-layout-quiet"
grep -Fq '.' "$tmp/test-layout-quiet"
grep -Fq '.' "$tmp/test-layout-quiet"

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-cases"
grep -q '^  framework ' "$tmp/tests-cases"
sh "$cli" list tests --test installer.deployment --show-cases > "$tmp/tests-case"
grep -q '^  installer ' "$tmp/tests-case"
grep -q '^    installer.deployment$' "$tmp/tests-case"
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-case"
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
 "$tmp/tests-cases"
grep -q '^  framework ' "$tmp/tests-cases"
sh "$cli" list tests --test installer.deployment --show-cases > "$tmp/tests-case"
grep -q '^  installer ' "$tmp/tests-case"
grep -q '^    installer.deployment$' "$tmp/tests-case"
if grep -q 'runner.task-lifecycle' "$tmp/tests-case"; then
	printf 'Filtered test listing included cases from other suites.\n' >&2
	exit 1
fi
sh "$cli" list tests --test installer --show-cases n > "$tmp/tests-hidden"
grep -q '^  installer ' "$tmp/tests-hidden"
if grep -q 'installer.deployment' "$tmp/tests-hidden"; then
	printf 'The explicit no value should hide test cases.\n' >&2
	exit 1
fi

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

link_home=$tmp/link-home
HOME=$link_home sh "$cli" install environment.cli-link --dry-run > "$tmp/link-task-dry-run"
grep -q 'Would link ' "$tmp/link-task-dry-run"
[ ! -e "$link_home/.local/bin/dotfiles" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-run"
link_path=$link_home/.local/bin/dotfiles
[ -L "$link_path" ]
[ "$(readlink "$link_path")" = "$cli" ]
HOME=$link_home sh "$cli" install environment.cli-link > "$tmp/link-task-repeat"
grep -q 'already linked' "$tmp/link-task-repeat"

remove_home=$tmp/remove-home
mkdir -p "$remove_home/.config/fish/conf.d"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture.log"
remove_link=$remove_home/.config/fish/conf.d/00-termux-chroot.fish
[ -L "$remove_link" ]
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" r --task config.fish.chroot --dry-run --non-interactive > "$tmp/remove-dry-run"
grep -q 'Remove managed link' "$tmp/remove-dry-run"
[ -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/remove-dry-run"; then
	printf 'Removal unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi

if HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot </dev/null > "$tmp/remove-unconfirmed" 2>&1; then
	printf 'Removal without a terminal or --non-interactive should be rejected.\n' >&2
	exit 1
fi
grep -q 'requires terminal confirmation' "$tmp/remove-unconfirmed"
[ -L "$remove_link" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" remove --task config.fish.chroot --non-interactive > "$tmp/remove-run"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
[ ! -s "$remove_home/.local/state/dotfiles/managed-links" ]

HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$repo_root/install/actions/deploy-config.sh" --platform termux --component fish --include fish/conf.d/00-termux-chroot.fish --non-interactive > "$tmp/remove-fixture-backup.log"
HOME=$remove_home XDG_CONFIG_HOME=$remove_home/.config XDG_STATE_HOME=$remove_home/.local/state TERMUX_CHROOT=1 \
	sh "$cli" install --rm config.fish.chroot --backup y --non-interactive > "$tmp/install-rm"
[ ! -e "$remove_link" ] && [ ! -L "$remove_link" ]
if grep -q 'Check prerequisites\|Selected [0-9][0-9]* task actions\|Install Fish' "$tmp/install-rm"; then
	printf 'The install --rm shortcut unexpectedly ran installation or dependency checks.\n' >&2
	exit 1
fi
find "$remove_home/.local/state/dotfiles/backups" -type l -name 00-termux-chroot.fish | grep -q .


printf 'Dotfiles CLI tests passed.\n'
