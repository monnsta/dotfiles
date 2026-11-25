#!/bin/sh
set -eu

usage() {
	cat <<'EOF'
Usage: install/deploy-config.sh --component NAME [options]

Internal task action: deploy one configuration component.

Options:
  --dry-run                 Show actions without changing files
  --component NAME          Configuration directory to deploy, or all
  --platform NAME           Use termux or linux (auto-detected by default)
  --backup-and-replace      Back up unmanaged conflicts before replacing them
  --non-interactive         Stop on conflicts unless backup-and-replace is set
  --help                    Show this help
EOF
}

die() {
	printf 'dotfiles: %s\n' "$*" >&2
	exit 1
}

repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
platform=
dry_run=0
backup_replace=0
non_interactive=0
skip_tpm=0
component=all

while [ "$#" -gt 0 ]; do
	case "$1" in
		--dry-run) dry_run=1 ;;
		--component)
			[ "$#" -ge 2 ] || die "--component requires a value"
			component=$2
			shift
			;;
		--platform)
			[ "$#" -ge 2 ] || die "--platform requires a value"
			platform=$2
			shift
			;;
		--backup-and-replace) backup_replace=1 ;;
		--non-interactive) non_interactive=1 ;;
		--skip-tpm) skip_tpm=1 ;;
		--help|-h) usage; exit 0 ;;
		*) die "unknown option: $1" ;;
	esac
	shift
done

case "$component" in
	all|fish|tmux) ;;
	*) die "unsupported configuration component: $component" ;;
esac

case "$platform" in
	"") if [ -n "${PREFIX:-}" ] && [ -d "${PREFIX:-}/etc" ]; then
		platform=termux
	elif [ "$(uname -s)" = Linux ]; then
		platform=linux
	else
		die "unsupported platform: $(uname -s)"
	fi ;;
	termux|linux) ;;
	*) die "unsupported platform: $platform" ;;
esac

[ -n "${HOME:-}" ] || die "HOME is not set"
config_root=${XDG_CONFIG_HOME:-"$HOME/.config"}
case "$config_root" in
	/*) ;;
	*) die "XDG_CONFIG_HOME must be an absolute path" ;;
esac

state_root=${XDG_STATE_HOME:-"$HOME/.local/state"}
case "$state_root" in
	/*) ;;
	*) die "XDG_STATE_HOME must be an absolute path" ;;
esac

state_dir=$state_root/dotfiles
manifest=$state_dir/managed-links
backup_root=$state_dir/backups
timestamp=$(date '+%Y%m%d-%H%M%S')
backup_dir=$backup_root/$timestamp
backup_suffix=0
while [ -e "$backup_dir" ]; do
	backup_suffix=$((backup_suffix + 1))
	backup_dir=$backup_root/$timestamp-$backup_suffix
done
manifest_tmp=
plan_tmp=

cleanup() {
	[ -z "$manifest_tmp" ] || rm -f "$manifest_tmp"
	[ -z "$plan_tmp" ] || rm -f "$plan_tmp"
}
trap cleanup EXIT HUP INT TERM

manifest_tmp=$(mktemp "${TMPDIR:-/tmp}/dotfiles-manifest.XXXXXX")
plan_tmp=$(mktemp "${TMPDIR:-/tmp}/dotfiles-plan.XXXXXX")

# Store one planned entry per line. Repository paths containing line breaks or
# tabs are intentionally unsupported because the ownership manifest is TSV.
append_plan() {
	kind=$1
	rel=$2
	source_rel=$3
	case "$rel$source_rel" in
		*"
"*|*"	"*) die "path contains a newline or tab: $rel" ;;
	esac
	printf '%s\t%s\t%s\n' "$kind" "$rel" "$source_rel" >> "$plan_tmp"
}

plan_tree() {
	tree=$1
	kind=$2
	[ -d "$tree" ] || return 0
	find "$tree" -type f -print | while IFS= read -r source; do
		rel=${source#"$tree"/}
		if [ "$component" != all ]; then
			case "$kind:$rel" in
				config:"$component"/*) ;;
				*) continue ;;
			esac
		fi
		overlay=$repo_root/platform/$platform/$kind/$rel
		if [ -f "$overlay" ]; then
			append_plan "$kind" "$rel" "platform/$platform/$kind/$rel"
		else
			append_plan "$kind" "$rel" "${source#"$repo_root"/}"
		fi
	done
}

plan_overlay_only() {
	tree=$1
	kind=$2
	shared=$repo_root/$kind
	[ -d "$tree" ] || return 0
	find "$tree" -type f -print | while IFS= read -r source; do
		rel=${source#"$tree"/}
		if [ "$component" != all ]; then
			case "$kind:$rel" in
				config:"$component"/*) ;;
				*) continue ;;
			esac
		fi
		[ -f "$shared/$rel" ] || append_plan "$kind" "$rel" "platform/$platform/$kind/$rel"
	done
}

plan_tree "$repo_root/config" config
plan_overlay_only "$repo_root/platform/$platform/config" config
if [ "$component" = all ]; then
	plan_tree "$repo_root/home" home
	plan_overlay_only "$repo_root/platform/$platform/home" home
fi

manifest_source_for() {
	search_kind=$1
	search_rel=$2
	[ -f "$manifest" ] || return 1
	while IFS="$(printf '\t')" read -r old_kind old_rel old_source; do
		if [ "$old_kind" = "$search_kind" ] && [ "$old_rel" = "$search_rel" ]; then
			printf '%s\n' "$old_source"
			return 0
		fi
	done < "$manifest"
	return 1
}

apply_entry() {
	kind=$1
	rel=$2
	source_rel=$3
	source=$repo_root/$source_rel
	link_source=$source
	case "$kind" in
		config) destination=$config_root/$rel ;;
		home) destination=$HOME/$rel ;;
		*) die "invalid destination root: $kind" ;;
	esac

	# Fish must read this file before termux-chroot makes /home available.
	if [ "$platform" = termux ] && [ "$kind" = config ] && [ "$rel" = fish/conf.d/00-termux-chroot.fish ] && [ -n "${PREFIX:-}" ]; then
		case "$repo_root" in
			/home/*)
				termux_home=$(CDPATH= cd -- "$PREFIX/../home" && pwd -P)
				link_source=$termux_home/${repo_root#/home/}/$source_rel
				;;
		esac
	fi

	[ -f "$source" ] || {
		printf 'SKIP missing source: %s\n' "$source_rel"
		return 0
	}

	if [ -L "$destination" ]; then
		current_target=$(readlink "$destination")
		if [ "$current_target" = "$link_source" ]; then
			printf '%s\t%s\t%s\n' "$kind" "$rel" "$source_rel" >> "$manifest_tmp"
			printf 'OK link: %s\n' "$destination"
			return 0
		fi
		old_source=$(manifest_source_for "$kind" "$rel" || true)
		if [ -n "$old_source" ] && [ "$current_target" = "$repo_root/$old_source" ]; then
			if [ "$dry_run" -eq 1 ]; then
				printf 'UPDATE link: %s -> %s\n' "$destination" "$link_source"
			else
				ln -sfn "$link_source" "$destination"
				printf 'UPDATE link: %s -> %s\n' "$destination" "$link_source"
			fi
			printf '%s\t%s\t%s\n' "$kind" "$rel" "$source_rel" >> "$manifest_tmp"
			return 0
		fi
	fi

	if [ -e "$destination" ] || [ -L "$destination" ]; then
		if [ "$backup_replace" -eq 1 ]; then
			replace=1
		elif [ "$non_interactive" -eq 1 ] || [ ! -t 0 ]; then
			printf 'CONFLICT: %s (use --backup-and-replace to back up and replace)\n' "$destination" >&2
			return 1
		else
			printf 'Conflict at %s. Back up and replace? [y/N] ' "$destination" >&2
			IFS= read -r answer || answer=
			case "$answer" in
				y|Y|yes|YES) replace=1 ;;
				*) printf 'SKIP conflict: %s\n' "$destination"; return 0 ;;
			esac
		fi
		if [ "$replace" -eq 1 ]; then
			backup=$backup_dir/$kind/$rel
			if [ "$dry_run" -eq 1 ]; then
				printf 'BACKUP: %s -> %s\n' "$destination" "$backup"
			else
				mkdir -p "$(dirname "$backup")"
				mkdir -p "$(dirname "$destination")"
				mv "$destination" "$backup"
			fi
		fi
	else
		if [ "$dry_run" -eq 1 ]; then
			printf 'LINK: %s -> %s\n' "$destination" "$link_source"
		else
			mkdir -p "$(dirname "$destination")"
		fi
	fi

	if [ "$dry_run" -eq 0 ]; then
		ln -s "$link_source" "$destination"
	fi
	printf '%s\t%s\t%s\n' "$kind" "$rel" "$source_rel" >> "$manifest_tmp"
}

install_tpm() {
	[ "$component" = all ] || [ "$component" = tmux ] || return 0
	[ -f "$repo_root/config/tmux/tmux.conf" ] || return 0
	if [ "$skip_tpm" -eq 1 ]; then
		printf 'SKIP TPM installation (--skip-tpm)\n'
		return 0
	fi

	plugin_root=$config_root/tmux/plugins
	tpm_dir=$plugin_root/tpm
	if [ -x "$tpm_dir/tpm" ]; then
		printf 'OK TPM: %s\n' "$tpm_dir"
		return 0
	fi
	if [ -e "$tpm_dir" ] || [ -L "$tpm_dir" ]; then
		printf 'ERROR: TPM destination exists but is incomplete: %s\n' "$tpm_dir" >&2
		printf 'Move it aside or remove it after checking its contents, then rerun the installer.\n' >&2
		return 1
	fi
	if [ "$dry_run" -eq 1 ]; then
		printf 'INSTALL TPM: %s\n' "$tpm_dir"
		return 0
	fi
	command -v git >/dev/null 2>&1 || {
		printf 'ERROR: git is required to install TPM.\n' >&2
		return 1
	}

	mkdir -p "$plugin_root"
	staging_dir=$(mktemp -d "$plugin_root/.tpm-install.XXXXXX") || return 1
	if git clone --depth 1 https://github.com/tmux-plugins/tpm "$staging_dir/tpm"; then
		if mv "$staging_dir/tpm" "$tpm_dir"; then
			rmdir "$staging_dir"
			printf 'INSTALLED TPM: %s\n' "$tpm_dir"
			return 0
		fi
	fi
	printf 'ERROR: TPM installation failed; temporary checkout retained at %s\n' "$staging_dir" >&2
	return 1
}

# Preserve ownership records belonging to components outside this deployment.
if [ -f "$manifest" ] && [ "$component" != all ]; then
	while IFS="$(printf '\\t')" read -r old_kind old_rel old_source; do
		[ -n "$old_kind" ] || continue
		case "$old_kind:$old_rel" in
			config:"$component"/*) continue ;;
		esac
		printf '%s\\t%s\\t%s\\n' "$old_kind" "$old_rel" "$old_source" >> "$manifest_tmp"
	done < "$manifest"
fi

# In unattended mode, detect unmanaged conflicts before creating any links.
# This prevents a failed deployment from leaving newly created links untracked.
if [ "$non_interactive" -eq 1 ] && [ "$backup_replace" -eq 0 ]; then
	conflicts=0
	while IFS="$(printf '\t')" read -r kind rel source_rel; do
		[ -n "$kind" ] || continue
		case "$kind" in
			config) destination=$config_root/$rel ;;
			home) destination=$HOME/$rel ;;
		esac
		[ -e "$destination" ] || [ -L "$destination" ] || continue
		current_target=
		if [ -L "$destination" ]; then
			current_target=$(readlink "$destination")
		fi
		if [ "$current_target" = "$repo_root/$source_rel" ]; then
			continue
		fi
		old_source=$(manifest_source_for "$kind" "$rel" || true)
		if [ -n "$old_source" ] && [ "$current_target" = "$repo_root/$old_source" ]; then
			continue
		fi
		printf 'CONFLICT: %s (use --backup-and-replace to back up and replace)\n' "$destination" >&2
		conflicts=1
	done < "$plan_tmp"
	if [ "$conflicts" -eq 1 ]; then
		die "unmanaged conflicts found; no files were changed"
	fi
fi

printf 'Platform: %s\nConfig root: %s\nHome root: %s\n' "$platform" "$config_root" "$HOME"
failed=0
# Read the plan on a separate descriptor so confirmations still come from the terminal.
while IFS="$(printf '\t')" read -r kind rel source_rel <&3; do
	[ -n "$kind" ] || continue
	apply_entry "$kind" "$rel" "$source_rel" || failed=1
done 3< "$plan_tmp"

if [ "$dry_run" -eq 1 ]; then
	if [ "$failed" -eq 0 ]; then
		install_tpm || failed=1
	fi
	printf 'Dry run complete. No files changed.\n'
	exit "$failed"
fi

if [ "$failed" -eq 0 ]; then
	install_tpm || failed=1
fi

if [ "$failed" -eq 0 ]; then
	mkdir -p "$state_dir"
	mv "$manifest_tmp" "$manifest"
	manifest_tmp=
	printf 'Deployment complete. Ownership manifest: %s\n' "$manifest"
else
	printf 'Deployment finished with conflicts. Ownership manifest was not updated.\n' >&2
	exit 1
fi
