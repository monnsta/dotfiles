#!/bin/sh
. "$repo_root/install/lib/packages.sh"

detect_platform() {
	if [ -n "$platform" ]; then
		printf '%s\n' "$platform"
	elif [ "${TERMUX_CHROOT:-}" = 1 ] || [ -n "${TERMUX_PREFIX:-}" ]; then
		printf '%s\n' termux
	elif [ -n "${PREFIX:-}" ] && command -v pkg >/dev/null 2>&1; then
		printf '%s\n' termux
	else
		system=$(uname -s)
		case "$system" in
			Linux) printf '%s\n' linux ;;
			Darwin) printf '%s\n' macos ;;
			FreeBSD) printf '%s\n' freebsd ;;
			OpenBSD) printf '%s\n' openbsd ;;
			*) return 1 ;;
		esac
	fi
}

task_environment_preflight() {
	[ -n "${HOME:-}" ] || {
		ui_error 'HOME is not set.'
		return 1
	}
	[ -d "$repo_root" ] || {
		ui_error "Repository root is unavailable: $repo_root"
		return 1
	}
	command -v git >/dev/null 2>&1 || {
		ui_error 'Git is required. Install Git and clone this repository first.'
		return 1
	}
	platform=$(detect_platform) || {
		ui_error "Unsupported operating system: $(uname -s)"
		return 1
	}
	manager=$(detect_package_manager || true)
	[ -n "$manager" ] || manager='not detected'
	ui_info "Platform: $platform"
	ui_info "Package manager: $manager"
	ui_info "Repository: $repo_root"
}

task_link_cli() {
	if [ "$dry_run" -eq 1 ]; then
		sh "$repo_root/install/actions/link-cli.sh" --dry-run
	else
		sh "$repo_root/install/actions/link-cli.sh"
	fi
}

task_install_tool() {
	tool=$1
	manager=$(detect_package_manager) || {
		ui_error 'No supported package manager found.'
		return 1
	}
	executable=$(package_catalog_command "$tool" "$manager") || {
		ui_error "No command mapping for $tool on $platform using $manager."
		return 1
	}
	if command -v "$executable" >/dev/null 2>&1; then
		ui_success "$tool is already installed: $(command -v "$executable")"
		return 0
	fi
	install_tool "$tool"
}

task_install_firefox() {
	if command -v firefox >/dev/null 2>&1; then
		ui_success "Firefox is already installed: $(command -v firefox)"
		return 0
	fi

	if [ "$platform" = termux ]; then
		if [ "$dry_run" -eq 1 ]; then
			ui_info 'Dry run: enable the Termux X11 repository and install Firefox.'
			ui_detail 'Packages: x11-repo firefox'
			return 0
		fi
		if ! dpkg-query -W -f='${Status}' x11-repo 2>/dev/null | grep -q 'install ok installed'; then
			ui_info 'Enabling the Termux X11 repository for Firefox.'
			pkg install -y x11-repo || return 1
		fi
	fi

	if [ "$platform" = linux ] && [ "$(detect_package_manager 2>/dev/null || true)" = brew ]; then
		ui_error 'Install Firefox with the Linux distribution package manager before installing Browsh.'
		return 1
	fi

	task_install_tool firefox
}

task_install_browsh() {
	if command -v browsh >/dev/null 2>&1; then
		ui_success "Browsh is already installed: $(command -v browsh)"
		return 0
	fi

	case "$platform:$(detect_package_manager 2>/dev/null || true)" in
		termux:pkg)
			if [ "$dry_run" -eq 1 ]; then
				ui_info 'Dry run: enable the Termux User Repository and install Browsh.'
				ui_detail 'Packages: tur-repo browsh'
				return 0
			fi
			if ! dpkg-query -W -f='${Status}' tur-repo 2>/dev/null | grep -q 'install ok installed'; then
				ui_info 'Enabling the Termux User Repository for Browsh.'
				pkg install -y tur-repo || return 1
			fi
			;;
		macos:brew)
			if [ "$dry_run" -eq 1 ]; then
				ui_info 'Dry run: add the Browsh Homebrew tap and install Browsh.'
				ui_detail 'Tap: browsh-org/homebrew-browsh'
				return 0
			fi
			if ! brew tap | grep -qx 'browsh-org/homebrew-browsh'; then
				brew tap browsh-org/homebrew-browsh || return 1
			fi
			;;
		*)
			:
			;;
	esac

	task_install_tool browsh
}


task_environment_set_shell() {
	if [ "${TERMUX_CHROOT:-}" = 1 ]; then
		ui_info 'Already running inside Termux chroot; leaving the Termux login shell unchanged.'
		return 0
	fi
	fish_path=$(command -v fish || true)
	if [ -z "$fish_path" ] && [ "$dry_run" -eq 0 ]; then
		ui_error 'Fish is not installed; run environment.install-fish first.'
		return 1
	fi
	if [ "$dry_run" -eq 1 ]; then
		ui_info 'Dry run: set the login shell to Fish.'
		return 0
	fi

	if [ "$platform" = termux ]; then
		current_shell=
		[ ! -L "$HOME/.termux/shell" ] || current_shell=$(readlink "$HOME/.termux/shell")
		if [ "$current_shell" = "$fish_path" ]; then
			ui_success 'Fish is already the Termux login shell.'
			return 0
		fi
		command -v chsh >/dev/null 2>&1 || {
			ui_error 'Termux chsh is unavailable; install termux-tools.'
			return 1
		}
		chsh -s fish
	else
		current_shell=
		if [ "$platform" = macos ] && command -v dscl >/dev/null 2>&1; then
			current_shell=$(dscl . -read "/Users/$(id -un)" UserShell 2>/dev/null | awk 'NR == 1 { print $2 }' || true)
		elif command -v getent >/dev/null 2>&1; then
			current_shell=$(getent passwd "$(id -un)" | cut -d: -f7)
		fi
		if [ "$current_shell" = "$fish_path" ]; then
			ui_success 'Fish is already the login shell.'
			return 0
		fi
		command -v chsh >/dev/null 2>&1 || {
			ui_error "chsh is unavailable. Set your login shell to $fish_path manually."
			return 1
		}
		if [ "$non_interactive" -eq 1 ]; then
			ui_warning "Changing the login shell may require authentication. Run: chsh -s $fish_path"
			return 1
		fi
		chsh -s "$fish_path"
	fi
	ui_success 'Login shell set to Fish. Restart the terminal session to use it.'
}
