#!/bin/sh

task_clone_project() {
	project_name=$1
	[ -n "$project_name" ] || {
		ui_error 'Project task is missing its project name.'
		return 1
	}
	[ -n "${HOME:-}" ] && [ -d "$HOME" ] || {
		ui_error 'HOME must point to an existing directory before cloning projects.'
		return 1
	}
	command -v git >/dev/null 2>&1 || {
		ui_error 'Git is required to clone projects.'
		return 1
	}

	project_url=
	project_destination=
	project_ref=
	while IFS="$task_registry_tab" read -r manifest_name manifest_url manifest_destination manifest_ref; do
		case "$manifest_name" in ''|'#'*) continue ;; esac
		[ "$manifest_name" = "$project_name" ] || continue
		project_url=$manifest_url
		project_destination=$manifest_destination
		project_ref=$manifest_ref
		break
	done < "$projects_manifest_file"

	[ -n "$project_url" ] && [ -n "$project_destination" ] && [ -n "$project_ref" ] || {
		ui_error "Project is not configured: $project_name"
		return 1
	}

	project_home=$(CDPATH= cd -- "$HOME" && pwd -P) || return 1
	project_target=$HOME/$project_destination
	project_parent=$(dirname -- "$project_target")
	project_check_path=$project_parent
	while [ ! -d "$project_check_path" ]; do
		project_check_path=$(dirname -- "$project_check_path")
	done
	project_check_real=$(CDPATH= cd -- "$project_check_path" && pwd -P) || return 1
	case "$project_check_real" in
		"$project_home"|"$project_home"/*) ;;
		*)
			ui_error "Project destination resolves outside HOME: $project_target"
			return 1
			;;
	esac
	if [ -L "$project_target" ]; then
		ui_error "Refusing to use a symlink as a project destination: $project_target"
		return 1
	fi
	if [ -e "$project_target" ]; then
		if [ -d "$project_target" ] && git -C "$project_target" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
			ui_info "$project_name already exists; leaving the checkout untouched."
			return 0
		fi
		ui_error "Project destination exists and is not a Git checkout: $project_target"
		return 1
	fi

	if [ "$dry_run" -eq 1 ]; then
		ui_info "Dry run: clone $project_name into $project_target"
		return 0
	fi

	mkdir -p "$project_parent" || {
		ui_error "Unable to create project parent directory: $project_parent"
		return 1
	}
	project_parent_real=$(CDPATH= cd -- "$project_parent" && pwd -P) || return 1
	case "$project_parent_real" in
		"$project_home"|"$project_home"/*) ;;
		*)
			ui_error "Project destination resolves outside HOME: $project_target"
			return 1
			;;
	esac

	project_stage=$(mktemp -d "$project_parent_real/.dotfiles-project.XXXXXX") || {
		ui_error "Unable to create a temporary directory for $project_name."
		return 1
	}
	if [ "$project_ref" = "-" ]; then
		if ! git clone -- "$project_url" "$project_stage"; then
			rm -rf "$project_stage"
			return 1
		fi
	elif ! git clone --branch "$project_ref" -- "$project_url" "$project_stage"; then
		rm -rf "$project_stage"
		return 1
	fi

	if [ -e "$project_target" ] || [ -L "$project_target" ]; then
		rm -rf "$project_stage"
		ui_error "Project destination appeared during cloning; leaving it untouched: $project_target"
		return 1
	fi
	if ! mv "$project_stage" "$project_target"; then
		rm -rf "$project_stage"
		ui_error "Unable to move the cloned project into place: $project_target"
		return 1
	fi
	ui_success "Cloned $project_name into $project_target"
}
