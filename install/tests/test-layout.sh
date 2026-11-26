#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
install_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)

required_paths='
install.sh
README.md
actions/deploy-config.sh
actions/install-tpm.sh
data/package-catalog.tsv
lib/packages.sh
lib/task-runner.sh
lib/ui.sh
tasks/registry.sh
tasks/registry.tsv
tasks/handlers/configuration.sh
tasks/handlers/environment.sh
tests/test-installer.sh
tests/test-layout.sh
tests/test-task-runner.sh
'

for relative_path in $required_paths; do
	if [ ! -f "$install_root/$relative_path" ]; then
		printf 'Missing installer file: %s\n' "$relative_path" >&2
		exit 1
	fi
done

misplaced_paths='
deploy-config.sh
install-tpm.sh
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

printf 'Installer layout tests passed.\n'
