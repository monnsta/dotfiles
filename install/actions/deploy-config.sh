#!/bin/sh
set -eu

usage() {
	cat <<'EOF'
Usage: install/actions/deploy-config.sh --component NAME [options]

Internal task action: deploy one configuration component.

Options:
  --dry-run                 Show actions without changing files
  --component NAME          Configuration directory to deploy, or all
  --platform NAME           Use termux, linux, macos, freebsd, or openbsd
  --include PATH             Deploy only one config-relative file
  --exclude PATH             Omit one config-relative file
  --remove-managed           Remove selected links recorded in the ownership manifest
  --home-only                Limit deployment and cleanup to home-directory files
  --backup-and-replace      Back up unmanaged conflicts before replacing them
  --non-interactive         Stop on conflicts unless backup-and-replace is set
  --help                    Show this help
EOF
}

die() {
	ui_error "$*"
	exit 1
}

repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd -P)
. "$repo_root/install/lib/ui.sh"
. "$repo_root/install/lib/backup.sh"
ui_init
platform=
dry_run=0
backup_replace=0
non_interactive=0
component=all
include_path=
exclude_path=
remove_managed=0
home_only=0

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
		--include)
			[ "$#" -ge 2 ] || die "--include requires a relative path"
			include_path=$2
			shift
			;;
		--exclude)
			[ "$#" -ge 2 ] || die "--exclude requires a relative path"
			exclude_path=$2
			shift
			;;
		--remove-managed) remove_managed=1 ;;
		--home-only) home_only=1 ;;
		--backup|--backup-and-replace) backup_replace=1 ;;
		--non-interactive) non_interactive=1 ;;
		--help|-h) usage; exit 0 ;;
		*) die "unknown option: $1" ;;
	esac
	shift
done

case "$platform" in
	"")
		if [ "${TERMUX_CHROOT:-}" = 1 ] || [ -n "${TERMUX_PREFIX:-}" ]; then
			platform=termux
		elif [ -n "${PREFIX:-}" ] && [ -d "${PREFIX:-}/etc" ]; then
			platform=termux
		else
			system=$(uname -s)
			case "$system" in
				Linux) platform=linux ;;
				Darwin) platform=macos ;;
				FreeBSD) platform=freebsd ;;
				OpenBSD) platform=openbsd ;;
				*) die "unsupported platform: $system" ;;
			esac
		fi
		;;
	termux|linux|macos|freebsd|openbsd) ;;
	*) die "unsupported platform: $platform" ;;
esac

[ -z "$include_path" ] || [ -z "$exclude_path" ] || die 'use either --include or --exclude, not both'
case "$include_path$exclude_path" in
	*../*|../*|*/..) die 'include and exclude paths must stay inside the config tree' ;;
esac
[ "$home_only" -eq 0 ] || [ "$component" = all ] || die '--home-only requires --component all'
case "$component" in
	all) ;;
	""|.|..|*/*|*[!A-Za-z0-9._-]*) die "invalid configuration component: $component" ;;
	*)
		if [ "$remove_managed" -eq 0 ] &&
			[ ! -d "$repo_root/config/$component" ] &&
			[ ! -d "$repo_root/platform/$platform/config/$component" ]; then
			die "unsupported configuration component: $component"
		fi
		;;
esac

[ -n "${HOME:-}" ] || die "HOME is not set"
home_root=$HOME
if [ -d "$HOME" ]; then
	home_root=$(CDPATH= cd -- "$HOME" && pwd -P)
fi

physical_path() {
	path=$1
	suffix=
	while [ ! -d "$path" ]; do
		case "$path" in
			*/*) parent=${path%/*}; name=${path##*/} ;;
			*) return 1 ;;
		esac
		[ -n "$parent" ] || parent=/
		suffix=/$name$suffix
		[ "$parent" != "$path" ] || return 1
		path=$parent
	done
	physical=$(CDPATH= cd -- "$path" && pwd -P) || return 1
	case "$physical" in /) ;; *) physical=${physical%/} ;; esac
	printf '%s%s\\n' "$physical" "$suffix"
}

config_root=${XDG_CONFIG_HOME:-"$HOME/.config"}
case "$config_root" in
	/*) ;;
	*) die "XDG_CONFIG_HOME must be an absolute path" ;;
esac
config_root=$(physical_path "$config_root") || die "could not resolve XDG_CONFIG_HOME: $config_root"

state_root=${XDG_STATE_HOME:-"$HOME/.local/state"}
case "$state_root" in
	/*) ;;
	*) die "XDG_STATE_HOME must be an absolute path" ;;
esac

state_dir=$state_root/dotfiles
manifest=$state_dir/managed-links
backup_root=$state_dir/backups
backup_dir=$(backup_next_directory "$backup_root")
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
selected_config_path() {
	selected_rel=$1
	[ -z "$include_path" ] || [ "$selected_rel" = "$include_path" ] || return 1
	[ -z "$exclude_path" ] || [ "$selected_rel" != "$exclude_path" ]
}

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
		if [ "$kind" = config ] && ! selected_config_path "$rel"; then continue; fi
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
		if [ "$kind" = config ] && ! selected_config_path "$rel"; then continue; fi
		if [ "$component" != all ]; then
			case "$kind:$rel" in
				config:"$component"/*) ;;
				*) continue ;;
			esac
		fi
		[ -f "$shared/$rel" ] || append_plan "$kind" "$rel" "platform/$platform/$kind/$rel"
	done
}

if [ "$home_only" -eq 0 ]; then
	plan_tree "$repo_root/config" config
	plan_overlay_only "$repo_root/platform/$platform/config" config
fi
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

relative_link_target() {
	target_path=${1#/}
	link_path=${2#/}
	while [ -n "$target_path" ] && [ -n "$link_path" ]; do
		target_component=${target_path%%/*}
		link_component=${link_path%%/*}
		[ "$target_component" = "$link_component" ] || break
		case "$target_path" in
			*/*) target_path=${target_path#*/} ;;
			*) target_path= ;;
		esac
		case "$link_path" in
			*/*) link_path=${link_path#*/} ;;
			*) link_path= ;;
		esac
	done

	relative=
	while [ -n "$link_path" ]; do
		relative=${relative}../
		case "$link_path" in
			*/*) link_path=${link_path#*/} ;;
			*) link_path= ;;
		esac
	done
	if [ -n "$target_path" ]; then
		relative=${relative}$target_path
	else
		relative=${relative%/}
		[ -n "$relative" ] || relative=.
	fi
	printf '%s\n' "$relative"
}

expected_link_source() {
	expected_kind=$1
	expected_rel=$2
	expected_source=$3
	case "$expected_kind" in
		config) expected_destination=$config_root/$expected_rel ;;
		home) expected_destination=$home_root/$expected_rel ;;
		*) return 1 ;;
	esac
	expected_link=$(relative_link_target "$repo_root/$expected_source" "$(dirname "$expected_destination")")
	printf '%s\n' "$expected_link"
}
managed_target_matches() {
	managed_kind=$1
	managed_rel=$2
	managed_source=$3
	managed_target=$4
	expected_target=$(expected_link_source "$managed_kind" "$managed_rel" "$managed_source")
	[ "$managed_target" = "$expected_target" ] && return 0
	legacy_newline_suffix='\n'
	[ "$managed_target" = "$expected_target$legacy_newline_suffix" ] && return 0
	[ "$managed_target" = "$repo_root/$managed_source" ] && return 0
	if [ "$managed_kind" = config ]; then
		case "$repo_root" in
			"$home_root"/*)
				repo_home_relative=${repo_root#"$home_root"/}
				legacy_chroot_target=/home/$repo_home_relative/$managed_source
				[ "$managed_target" = "$legacy_chroot_target" ] && return 0
				;;
		esac
	fi
	[ "$managed_kind" = config ] || return 1
	[ "$managed_rel" = fish/conf.d/00-termux-chroot.fish ] || return 1
	[ "$managed_source" = platform/termux/config/fish/conf.d/00-termux-chroot.fish ] || return 1
	case "$managed_target" in
		*/"$managed_source") return 0 ;;
	esac
	return 1
}

manifest_entry_in_scope() {
	scope_kind=$1
	scope_rel=$2
	case "$scope_kind" in
		config)
			[ "$home_only" -eq 0 ] || return 1
			if [ "$component" = all ]; then
				selected_config_path "$scope_rel"
			else
				case "$scope_rel" in
					"$component"/*) selected_config_path "$scope_rel" ;;
					*) return 1 ;;
				esac
			fi
			;;
		home) [ "$component" = all ] ;;
		*) return 1 ;;
	esac
}

plan_contains_entry() {
	check_kind=$1
	check_rel=$2
	while IFS="$(printf '\t')" read -r plan_kind plan_rel plan_source; do
		[ "$plan_kind" = "$check_kind" ] && [ "$plan_rel" = "$check_rel" ] && return 0
	done < "$plan_tmp"
	return 1
}

remove_managed_link() {
	managed_destination=$1
	managed_kind=$2
	managed_rel=$3
	managed_label=$4
	if [ "$dry_run" -eq 1 ]; then
		if [ "$backup_replace" -eq 1 ]; then
			ui_info "Back up $managed_label: $managed_destination"
		else
			ui_info "Remove $managed_label: $managed_destination"
		fi
	elif [ "$backup_replace" -eq 1 ]; then
		backup_move "$managed_destination" "$managed_kind/$managed_rel"
	else
		rm -f "$managed_destination"
		ui_success "Removed $managed_label: $managed_destination"
	fi
}

reconcile_managed_entries() {
	[ -f "$manifest" ] || return 0
	while IFS="$(printf '\t')" read -r old_kind old_rel old_source; do
		[ -n "$old_kind" ] || continue
		if ! manifest_entry_in_scope "$old_kind" "$old_rel"; then
			printf '%s\t%s\t%s\n' "$old_kind" "$old_rel" "$old_source" >> "$manifest_tmp"
			continue
		fi
		if plan_contains_entry "$old_kind" "$old_rel"; then
			continue
		fi
		case "$old_kind" in
			config) destination=$config_root/$old_rel ;;
			home) destination=$HOME/$old_rel ;;
			*) continue ;;
		esac
		if [ -L "$destination" ]; then
			current_target=$(readlink "$destination")
			if managed_target_matches "$old_kind" "$old_rel" "$old_source" "$current_target"; then
				remove_managed_link "$destination" "$old_kind" "$old_rel" 'stale managed link'
			else
				ui_warning "Kept changed symlink: $destination"
			fi
		elif [ -e "$destination" ]; then
			ui_warning "Kept replaced file: $destination"
		fi
	done < "$manifest"
}

remove_legacy_chroot_link() {
	[ "$platform" = termux ] || return 0
	[ "$component" = fish ] || return 0
	[ "$include_path" = fish/conf.d/00-termux-chroot.fish ] || return 0
	legacy_manifest_source=$(manifest_source_for config "$include_path" || true)
	[ -z "$legacy_manifest_source" ] || return 0

	destination=$config_root/$include_path
	[ -L "$destination" ] || return 0
	current_target=$(readlink "$destination")
	legacy_source=platform/termux/config/fish/conf.d/00-termux-chroot.fish

	if managed_target_matches config "$include_path" "$legacy_source" "$current_target"; then
		remove_managed_link "$destination" config "$include_path" 'legacy chroot link'
	else
		ui_warning "Kept changed symlink: $destination"
	fi
}

remove_managed_entries() {
	if [ -f "$manifest" ]; then
		while IFS="$(printf '\t')" read -r old_kind old_rel old_source; do
			[ -n "$old_kind" ] || continue
			if ! manifest_entry_in_scope "$old_kind" "$old_rel"; then
				printf '%s\t%s\t%s\n' "$old_kind" "$old_rel" "$old_source" >> "$manifest_tmp"
				continue
			fi
			case "$old_kind" in
				config) destination=$config_root/$old_rel ;;
				home) destination=$HOME/$old_rel ;;
				*) continue ;;
			esac
			if [ -L "$destination" ]; then
				current_target=$(readlink "$destination")
				if managed_target_matches "$old_kind" "$old_rel" "$old_source" "$current_target"; then
					remove_managed_link "$destination" "$old_kind" "$old_rel" 'managed link'
				else
					ui_warning "Kept changed symlink: $destination"
				fi
			elif [ -e "$destination" ]; then
				ui_warning "Kept replaced file: $destination"
			fi
			done < "$manifest"
	else
		ui_info 'No managed links to remove.'
	fi
	remove_legacy_chroot_link
	if [ "$dry_run" -eq 1 ]; then
		ui_success 'Managed-link cleanup preview complete. No files changed.'
		return 0
	fi
	mkdir -p "$state_dir"
	mv "$manifest_tmp" "$manifest"
	manifest_tmp=
	ui_success 'Managed-link cleanup complete.'
	ui_info "Ownership manifest: $manifest"
}

if [ "$remove_managed" -eq 1 ]; then
	remove_managed_entries
	exit $?
fi

apply_entry() {
	kind=$1
	rel=$2
	source_rel=$3
	source=$repo_root/$source_rel
	link_source=$(expected_link_source "$kind" "$rel" "$source_rel")
	case "$kind" in
		config) destination=$config_root/$rel ;;
		home) destination=$HOME/$rel ;;
		*) die "invalid destination root: $kind" ;;
	esac

	[ -f "$source" ] || {
		ui_warning "Skipped missing source: $source_rel"
		return 0
	}

	if [ -L "$destination" ]; then
		current_target=$(readlink "$destination")
		if [ "$current_target" = "$link_source" ]; then
			printf '%s\t%s\t%s\n' "$kind" "$rel" "$source_rel" >> "$manifest_tmp"
			ui_success "Already linked: $destination"
			return 0
		fi
		old_source=$(manifest_source_for "$kind" "$rel" || true)
		if [ -n "$old_source" ] && managed_target_matches "$kind" "$rel" "$old_source" "$current_target"; then
			if [ "$dry_run" -eq 1 ]; then
				ui_info "Update link: $destination"
				ui_detail "Target: $link_source"
			else
				ln -sfn "$link_source" "$destination"
				ui_success "Updated link: $destination"
			fi
			printf '%s\t%s\t%s\n' "$kind" "$rel" "$source_rel" >> "$manifest_tmp"
			return 0
		fi
	fi

	if [ -e "$destination" ] || [ -L "$destination" ]; then
		if [ "$backup_replace" -eq 1 ]; then
			replace=1
		elif [ "$non_interactive" -eq 1 ] || [ ! -t 0 ]; then
			ui_error "Conflict: $destination"
			ui_detail 'Use --backup-and-replace to back up and replace it.'
			return 1
		else
			printf '%sConflict:%s %s\n' "$UI_YELLOW" "$UI_RESET" "$destination" >&2
			ui_input 'Back up and replace? [y/N] ' '' || return 1
			answer=$UI_INPUT_VALUE
			case "$answer" in
				y|Y|yes|YES) replace=1 ;;
				*) ui_warning "Kept existing file: $destination"; return 0 ;;
			esac
		fi
		if [ "$replace" -eq 1 ]; then
			backup=$backup_dir/$kind/$rel
			if [ "$dry_run" -eq 1 ]; then
				ui_info "Back up: $destination"
				ui_detail "Saved to: $backup"
			else
				mkdir -p "$(dirname "$backup")"
				mkdir -p "$(dirname "$destination")"
				mv "$destination" "$backup"
				ui_success "Backed up existing file: $destination"
				ui_detail "Saved to: $backup"
			fi
		fi
	else
		if [ "$dry_run" -eq 1 ]; then
			ui_info "Create link: $destination"
			ui_detail "Target: $link_source"
		else
			mkdir -p "$(dirname "$destination")"
		fi
	fi

	if [ "$dry_run" -eq 0 ]; then
		ln -s "$link_source" "$destination"
		ui_success "Linked: $destination"
	fi
	printf '%s\t%s\t%s\n' "$kind" "$rel" "$source_rel" >> "$manifest_tmp"
}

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
		link_source=$(expected_link_source "$kind" "$rel" "$source_rel")
		if [ "$current_target" = "$link_source" ]; then
			continue
		fi
		old_source=$(manifest_source_for "$kind" "$rel" || true)
		if [ -n "$old_source" ] && managed_target_matches "$kind" "$rel" "$old_source" "$current_target"; then
			continue
		fi
		if [ -n "$old_source" ]; then
			ui_detail "Existing target: $current_target"
			ui_detail "Recorded source: $old_source"
		fi
		ui_error "Conflict: $destination"
		ui_detail 'Use --backup-and-replace to back up and replace it.'
		conflicts=1
	done < "$plan_tmp"
	if [ "$conflicts" -eq 1 ]; then
		die "unmanaged conflicts found; no files were changed"
	fi
fi

reconcile_managed_entries

ui_info "Platform: $platform"
ui_info "Config root: $config_root"
ui_info "Home root: $HOME"
failed=0
# Read the plan on a separate descriptor so confirmations still come from the terminal.
while IFS="$(printf '\t')" read -r kind rel source_rel <&3; do
	[ -n "$kind" ] || continue
	apply_entry "$kind" "$rel" "$source_rel" || failed=1
done 3< "$plan_tmp"

if [ "$dry_run" -eq 1 ]; then
	ui_success 'Dry run complete. No files changed.'
	exit "$failed"
fi


if [ "$failed" -eq 0 ]; then
	mkdir -p "$state_dir"
	mv "$manifest_tmp" "$manifest"
	manifest_tmp=
	ui_success 'Configuration deployment complete.'
	ui_info "Ownership manifest: $manifest"
else
	ui_error 'Deployment finished with conflicts. Ownership manifest was not updated.'
	exit 1
fi
