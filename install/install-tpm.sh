#!/bin/sh
set -eu
repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
. "$repo_root/install/ui.sh"
ui_init
ui_section "Tmux Plugin Manager"
config_root=${XDG_CONFIG_HOME:-"$HOME/.config"}
tpm_dir=$config_root/tmux/plugins/tpm
if [ -x "$tpm_dir/tpm" ]; then
	ui_success "TPM is already installed: $tpm_dir"
	exit 0
fi
if [ -e "$tpm_dir" ] || [ -L "$tpm_dir" ]; then
	ui_error "TPM destination exists but is incomplete: $tpm_dir"
	ui_detail 'Move it aside or remove it after checking its contents, then rerun the task.'
	exit 1
fi
if [ "${1:-}" = --dry-run ]; then
	ui_info "Would install TPM to: $tpm_dir"
	exit 0
fi
command -v git >/dev/null 2>&1 || { ui_error 'Git is required to install TPM.'; exit 1; }
mkdir -p "$(dirname "$tpm_dir")"
staging_dir=$(mktemp -d "$(dirname "$tpm_dir")/.tpm-install.XXXXXX")
if git clone --depth 1 https://github.com/tmux-plugins/tpm "$staging_dir/tpm"; then
	if mv "$staging_dir/tpm" "$tpm_dir"; then
		rmdir "$staging_dir"
		ui_success "TPM installed: $tpm_dir"
		exit 0
	fi
fi
ui_error 'TPM installation failed.'
ui_detail "Temporary checkout retained at: $staging_dir"
exit 1
