#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
install_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
repo_root=$(CDPATH= cd -- "$install_root/.." && pwd -P)

required_paths='
install.sh
README.md
actions/deploy-config.sh
actions/install-sdcv-dictionary.sh
actions/install-termux-font.sh
actions/install-android-sdk.sh
actions/install-zellij-status.sh
actions/link-cli.sh
data/package-catalog.tsv
lib/backup.sh
lib/packages.sh
lib/task-runner.sh
lib/ui.sh
tests/run.sh
tests/lib/assertions.sh
tests/lib/commands.sh
tests/lib/fixtures.sh
tests/suites.tsv
tasks/registry.sh
tasks/registry.tsv
tasks/handlers/configuration.sh
tasks/handlers/environment.sh
tasks/handlers/projects.sh
tasks/handlers/tools.sh
../config/zellij/config.kdl
../config/zellij/layouts/default.kdl
../config/zellij/scripts/help.sh
tests/test-zellij-ui.sh
tests/test-cli.sh
tests/test-projects.sh
tests/test-installer.sh
tests/test-layout.sh
tests/test-task-hierarchy.sh
tests/test-termux-font.sh
tests/test-android-sdk-installer.sh
tests/test-task-runner.sh
tests/test-test-runner.sh
tests/test-ui.sh
'

find "$install_root" -type f -name '*.sh' -exec sh -n {} +
sh -n "$repo_root/dotfiles"
[ -x "$repo_root/dotfiles" ] || {
	printf 'The dotfiles command must be executable.\n' >&2
	exit 1
}

for test_name in test-installer.sh test-task-runner.sh test-task-hierarchy.sh test-termux-font.sh test-android-sdk-installer.sh test-layout.sh test-cli.sh test-test-runner.sh test-projects.sh; do
	if ! grep -Fq "sh install/tests/$test_name" "$install_root/README.md"; then
		printf 'Installer README is missing the %s test command.\n' "$test_name" >&2
		exit 1
	fi
done

for relative_path in $required_paths; do
	if [ ! -f "$install_root/$relative_path" ]; then
		printf 'Missing installer file: %s\n' "$relative_path" >&2
		exit 1
	fi
done

while IFS="$(printf '\t')" read -r suite case_id script description; do
	case "$suite" in ''|'#'*) continue ;; esac
	[ -n "$case_id" ] && [ -n "$script" ] && [ -n "$description" ] || {
		printf 'Malformed test registry row: %s\n' "$suite" >&2
		exit 1
	}
	if [ ! -f "$repo_root/$script" ]; then
		printf 'Test registry script does not exist: %s\n' "$script" >&2
		exit 1
	fi
done < "$install_root/tests/suites.tsv"

if ! awk -F '\t' 'NF == 4 && $1 !~ /^#/ { key=$1 "." $2; if (seen[key]++) exit 1; count++ } END { if (count == 0) exit 1 }' "$install_root/tests/suites.tsv"; then
	printf 'Test suite registry must contain unique suite.case IDs and four fields per row.\n' >&2
	exit 1
fi

misplaced_paths='
deploy-config.sh
packages.sh
ui.sh
test-installer.sh
test-task-runner.sh
packages/catalog.tsv
tasks/environment.sh
tasks/configuration.sh
'

for relative_path in $misplaced_paths; do
	if [ -e "$install_root/$relative_path" ]; then
		printf 'Installer file is still in the old location: %s\n' "$relative_path" >&2
		exit 1
	fi
done

for entry in "$install_root"/* "$install_root"/.[!.]* "$install_root"/..?*; do
	[ -e "$entry" ] || [ -L "$entry" ] || continue
	name=${entry##*/}
	case "$name" in
		install.sh|README.md|actions|data|lib|tasks|tests) ;;
		*)
			printf 'Unexpected top-level installer entry: %s\n' "$name" >&2
			exit 1
			;;
	esac
done

printf 'Installer layout tests passed.\n'
