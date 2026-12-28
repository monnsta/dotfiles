#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
install_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
repo_root=$(CDPATH= cd -- "$install_root/.." && pwd -P)
fixture=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-projects.XXXXXX")
trap 'rm -rf "$fixture"' EXIT HUP INT TERM

export HOME=$fixture/home
export XDG_CONFIG_HOME=$fixture/config
export XDG_CACHE_HOME=$fixture/cache
mkdir -p "$HOME" "$XDG_CONFIG_HOME/dotfiles"

git config --global commit.gpgsign true
git init -q "$fixture/source"
git -C "$fixture/source" config user.name 'Dotfiles Tests'
git -C "$fixture/source" config user.email 'tests@example.invalid'
git -C "$fixture/source" config commit.gpgsign false
printf 'upstream\n' > "$fixture/source/README.md"
git -C "$fixture/source" add README.md
git -C "$fixture/source" commit -qm 'initial project'
git -C "$fixture/source" tag v1.0

printf 'AI-Agent\t%s\tProjects/0/AI-Agent\tv1.0\n' "$fixture/source" > "$XDG_CONFIG_HOME/dotfiles/projects.tsv"

sh "$install_root/install.sh" --list > "$fixture/task-list"
grep -E -q '^projects[[:space:]]+Clone personal Git projects' "$fixture/task-list"
grep -E -q '^  projects[.]AI-Agent[[:space:]]+Clone AI-Agent' "$fixture/task-list"

sh "$install_root/install.sh" --task projects --non-interactive
[ -f "$HOME/Projects/0/AI-Agent/README.md" ] || {
	printf 'Project checkout was not created.\n' >&2
	exit 1
}
grep -q '^upstream$' "$HOME/Projects/0/AI-Agent/README.md"

printf 'local changes\n' > "$HOME/Projects/0/AI-Agent/README.md"
sh "$install_root/install.sh" --task projects --non-interactive
grep -q '^local changes$' "$HOME/Projects/0/AI-Agent/README.md"

printf 'demo\t%s\tProjects/dry-run\t-\n' "$fixture/source" >> "$XDG_CONFIG_HOME/dotfiles/projects.tsv"
sh "$install_root/install.sh" --task projects --dry-run --non-interactive > "$fixture/dry-run"
grep -q 'Dry run: clone demo' "$fixture/dry-run"
[ ! -e "$HOME/Projects/dry-run" ] || {
	printf 'Dry run created a project directory.\n' >&2
	exit 1
}

printf 'bad\t%s\t../outside\t-\n' "$fixture/source" > "$XDG_CONFIG_HOME/dotfiles/projects.tsv"
if sh "$install_root/install.sh" --list > /dev/null 2>&1; then
	printf 'Invalid project destinations must be rejected.\n' >&2
	exit 1
fi

printf 'Project task tests passed.\n'
