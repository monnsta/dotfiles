#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd -P)

fish_plugins=$repo_root/config/fish/fish_plugins
fish_config=$repo_root/config/fish/config.fish
termux_fish_config=$repo_root/platform/termux/config/fish/conf.d/termux.fish
wordnet_installer=$repo_root/install/actions/install-sdcv-dictionary.sh
zellij_status_installer=$repo_root/install/actions/install-zellij-status.sh

fisher_commit=$(sed -n 's#^jorgebucaran/fisher@##p' "$fish_plugins")
[ "${#fisher_commit}" -eq 40 ] || {
	printf 'Fisher must be pinned to a full commit ID.\n' >&2
	exit 1
}
case "$fisher_commit" in
	*[!0-9a-f]*)
		printf 'Fisher commit pin must be lowercase hexadecimal.\n' >&2
		exit 1
		;;
esac
grep -Fq "https://raw.githubusercontent.com/jorgebucaran/fisher/$fisher_commit/functions/fisher.fish" "$fish_config"

awk '
	NF {
		pin = $0
		sub(/^.*@/, "", pin)
		if (length(pin) != 40 || pin ~ /[^0-9a-f]/) {
			exit 1
		}
	}
' "$fish_plugins"

grep -Fq 'git hash-object -- "$archive"' "$wordnet_installer"
grep -Fq 'archive_git_blob=bdbc566ae169686e5d4168d40dd7894ef3aef319' "$wordnet_installer"
grep -Fq 'zjstatus_version=v0.25.0' "$zellij_status_installer"
grep -Fq 'zjstatus_sha256=282ceab219e56e1908c9fac33907241fe6c3e1ef7d85faab3e5f438cef87b8fe' "$zellij_status_installer"
grep -Fq 'https://github.com/dj95/zjstatus/releases/download/v0.25.0/zjstatus.wasm' "$zellij_status_installer"
grep -Fq 'file_sha256 "$download"' "$zellij_status_installer"

if grep -Eq 'ANDROID_HOME|ANDROID_SDK_ROOT|fish_add_path|build-tools/' "$termux_fish_config"; then
	printf 'Termux Fish configuration contains an Android SDK or PATH override.\n' >&2
	exit 1
fi

printf 'Network dependency pin tests passed.\n'
