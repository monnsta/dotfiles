#!/bin/sh

detect_platform() {
	if [ -n "$platform" ]; then
		printf '%s\n' "$platform"
	elif [ -n "${PREFIX:-}" ] && command -v pkg >/dev/null 2>&1; then
		printf '%s\n' termux
	elif [ "$(uname -s)" = Linux ]; then
		printf '%s\n' linux
	else
		return 1
	fi
}

detect_package_manager() {
	if [ "$platform" = termux ]; then
		command -v pkg >/dev/null 2>&1 || return 1
		printf '%s\n' pkg
	elif command -v apt-get >/dev/null 2>&1; then
		printf '%s\n' apt-get
	elif command -v dnf >/dev/null 2>&1; then
		printf '%s\n' dnf
	elif command -v pacman >/dev/null 2>&1; then
		printf '%s\n' pacman
	elif command -v zypper >/dev/null 2>&1; then
		printf '%s\n' zypper
	elif command -v apk >/dev/null 2>&1; then
		printf '%s\n' apk
	else
		return 1
	fi
}

run_privileged() {
	if [ "$(id -u)" -eq 0 ]; then
		"$@"
	elif command -v sudo >/dev/null 2>&1; then
		sudo "$@"
	else
		ui_error 'Package installation requires root or sudo.'
		return 1
	fi
}

install_packages() {
	if [ "$#" -eq 0 ]; then
		return 0
	fi
	if [ "$dry_run" -eq 1 ]; then
		ui_info 'Would install packages:'
		for package do ui_detail "$package"; done
		return 0
	fi

	manager=$(detect_package_manager) || {
		ui_error 'No supported package manager found.'
		return 1
	}

	ui_section "Package installation"
	ui_info "Package manager: $manager"
	for package do ui_detail "$package"; done
	case "$manager" in
		pkg) pkg install -y "$@" ;;
		apt-get)
			run_privileged apt-get update &&
				run_privileged apt-get install -y "$@"
			;;
		dnf) run_privileged dnf install -y "$@" ;;
		pacman) run_privileged pacman -S --needed --noconfirm "$@" ;;
		zypper) run_privileged zypper --non-interactive install "$@" ;;
		apk) run_privileged apk add "$@" ;;
		*) return 1 ;;
	esac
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
	ui_detail "Repository: $repo_root"
}

task_environment_install_fish() {
	if command -v fish >/dev/null 2>&1; then
		ui_success "Fish is already installed: $(command -v fish)"
		return 0
	fi
	install_packages fish
}

task_environment_install_tmux() {
	need_tmux=0
	need_proot=0
	command -v tmux >/dev/null 2>&1 || need_tmux=1
	if [ "$platform" = termux ] && ! command -v termux-chroot >/dev/null 2>&1; then
		need_proot=1
	fi
	if [ "$need_tmux" -eq 0 ] && [ "$need_proot" -eq 0 ]; then
		ui_success 'tmux and Termux shell integration are already available.'
		return 0
	fi
	if [ "$platform" = termux ] && [ "$need_tmux" -eq 1 ] && [ "$need_proot" -eq 1 ]; then
		install_packages tmux proot
	elif [ "$need_tmux" -eq 1 ]; then
		install_packages tmux
	else
		install_packages proot
	fi
}
task_environment_set_shell() {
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
		if command -v getent >/dev/null 2>&1; then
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
