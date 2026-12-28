#!/bin/sh
set -eu
repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd -P)
. "$repo_root/install/lib/ui.sh"
. "$repo_root/install/lib/backup.sh"
ui_init
dry_run=0
remove_managed=0
backup_managed=0
while [ "$#" -gt 0 ]; do
	case "$1" in
		--dry-run) dry_run=1 ;;
		--remove-managed) remove_managed=1 ;;
		--backup) backup_managed=1 ;;
		*) ui_error "Usage: $0 [--dry-run] [--remove-managed] [--backup]"; exit 2 ;;
	esac
	shift
done

[ -n "${HOME:-}" ] || {
	ui_error 'HOME is not set.'
	exit 1
}

config_root=${XDG_CONFIG_HOME:-"$HOME/.config"}
case "$config_root" in
	/*) ;;
	*) ui_error 'XDG_CONFIG_HOME must be an absolute path.'; exit 1 ;;
esac

tpm_dir=$config_root/tmux/plugins/tpm
tpm_commit=e261deb1b47614eed3400089ce7197dc68acc4eb

if [ "$remove_managed" -eq 1 ]; then
	if [ ! -e "$tpm_dir" ] && [ ! -L "$tpm_dir" ]; then
		ui_info 'TPM is not installed.'
		exit 0
	fi
	if [ -L "$tpm_dir" ] || [ ! -d "$tpm_dir" ] || [ ! -x "$tpm_dir/tpm" ]; then
		ui_warning "Kept unmanaged TPM destination: $tpm_dir"
		exit 0
	fi
	origin=$(git -C "$tpm_dir" remote get-url origin 2>/dev/null || true)
	case "$origin" in
		https://github.com/tmux-plugins/tpm|https://github.com/tmux-plugins/tpm.git|git@github.com:tmux-plugins/tpm.git) ;;
		*) ui_warning "Kept TPM directory with an unrecognized origin: $tpm_dir"; exit 0 ;;
	esac
	if [ -n "$(git -C "$tpm_dir" status --porcelain --untracked-files=all --ignored=matching 2>/dev/null || true)" ]; then
		ui_warning "Kept modified TPM checkout: $tpm_dir"
		exit 0
	fi
	if [ "$dry_run" -eq 1 ]; then
		if [ "$backup_managed" -eq 1 ]; then
			ui_info "Back up managed TPM checkout: $tpm_dir"
		else
			ui_info "Remove managed TPM checkout: $tpm_dir"
		fi
	elif [ "$backup_managed" -eq 1 ]; then
		backup_move "$tpm_dir" config/tmux/plugins/tpm
		rmdir "$(dirname "$tpm_dir")" 2>/dev/null || true
	else
		rm -rf "$tpm_dir"
		rmdir "$(dirname "$tpm_dir")" 2>/dev/null || true
		ui_success "Removed managed TPM checkout: $tpm_dir"
	fi
	exit 0
fi

if [ -x "$tpm_dir/tpm" ]; then
	ui_success "TPM is already installed: $tpm_dir"
	exit 0
fi
if [ -e "$tpm_dir" ] || [ -L "$tpm_dir" ]; then
	ui_error "TPM destination exists but is incomplete: $tpm_dir"
	ui_detail 'Move it aside or remove it after checking its contents, then rerun the task.'
	exit 1
fi
if [ "$dry_run" -eq 1 ]; then
	ui_info "Would install TPM to: $tpm_dir"
	exit 0
fi
command -v git >/dev/null 2>&1 || { ui_error 'Git is required to install TPM.'; exit 1; }
mkdir -p "$(dirname "$tpm_dir")"
staging_dir=$(mktemp -d "$(dirname "$tpm_dir")/.tpm-install.XXXXXX")
if git init --quiet "$staging_dir/tpm" &&
	git -C "$staging_dir/tpm" remote add origin https://github.com/tmux-plugins/tpm &&
	git -C "$staging_dir/tpm" fetch --quiet --depth 1 origin "$tpm_commit" &&
	git -C "$staging_dir/tpm" checkout --quiet --detach FETCH_HEAD &&
	[ "$(git -C "$staging_dir/tpm" rev-parse HEAD)" = "$tpm_commit" ]; then
	if mv "$staging_dir/tpm" "$tpm_dir"; then
		rmdir "$staging_dir"
		ui_success "TPM installed: $tpm_dir"
		exit 0
	fi
fi
ui_error 'TPM installation failed.'
ui_detail "Temporary checkout retained at: $staging_dir"
exit 1
