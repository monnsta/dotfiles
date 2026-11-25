#!/bin/sh
set -eu
config_root=${XDG_CONFIG_HOME:-"$HOME/.config"}
tpm_dir=$config_root/tmux/plugins/tpm
if [ -x "$tpm_dir/tpm" ]; then
	printf 'OK TPM: %s\n' "$tpm_dir"
	exit 0
fi
if [ -e "$tpm_dir" ] || [ -L "$tpm_dir" ]; then
	printf 'ERROR: TPM destination exists but is incomplete: %s\n' "$tpm_dir" >&2
	printf 'Move it aside or remove it after checking its contents, then rerun the task.\n' >&2
	exit 1
fi
if [ "${1:-}" = --dry-run ]; then
	printf 'INSTALL TPM: %s\n' "$tpm_dir"
	exit 0
fi
command -v git >/dev/null 2>&1 || { printf 'ERROR: git is required to install TPM.\n' >&2; exit 1; }
mkdir -p "$(dirname "$tpm_dir")"
staging_dir=$(mktemp -d "$(dirname "$tpm_dir")/.tpm-install.XXXXXX")
if git clone --depth 1 https://github.com/tmux-plugins/tpm "$staging_dir/tpm"; then
	if mv "$staging_dir/tpm" "$tpm_dir"; then
		rmdir "$staging_dir"
		printf 'INSTALLED TPM: %s\n' "$tpm_dir"
		exit 0
	fi
fi
printf 'ERROR: TPM installation failed; temporary checkout retained at %s\n' "$staging_dir" >&2
exit 1
