#!/bin/sh
set -eu
script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
install_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
HOME=$tmp/home
export HOME
mkdir -p "$HOME/.termux"
sh "$install_root/actions/install-termux-font.sh" --dry-run > "$tmp/dry-run"
grep -Fq "JetBrainsMono Nerd Font Regular v3.5.1 to $HOME/.termux/font.ttf" "$tmp/dry-run"
grep -Fq 'SIL Open Font License 1.1' "$tmp/dry-run"
[ ! -e "$HOME/.termux/font.ttf" ]
printf 'user font\n' > "$HOME/.termux/font.ttf"
if sh "$install_root/actions/install-termux-font.sh" > "$tmp/conflict" 2>&1; then
	printf 'Font installer replaced an unmanaged font without approval.\n' >&2
	exit 1
fi
grep -Fq 'Use --backup y' "$tmp/conflict"
grep -Fq 'user font' "$HOME/.termux/font.ttf"
sh "$install_root/actions/install-termux-font.sh" --remove-managed > "$tmp/remove"
grep -Fq 'No recognized dotfiles-managed Termux font' "$tmp/remove"
grep -Fq 'user font' "$HOME/.termux/font.ttf"
printf 'Termux font installer tests passed.\n'
