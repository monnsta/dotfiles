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
		printf 'dotfiles: package installation requires root or sudo.\n' >&2
		return 1
	fi
}

install_packages() {
	if [ "$#" -eq 0 ]; then
		return 0
	fi
	if [ "$dry_run" -eq 1 ]; then
		printf '  DRY-RUN install packages:'
		printf ' %s' "$@"
		printf '\n'
		return 0
	fi

	manager=$(detect_package_manager) || {
		printf 'dotfiles: no supported package manager found.\n' >&2
		return 1
	}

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
		printf 'dotfiles: HOME is not set.\n' >&2
		return 1
	}
	[ -d "$repo_root" ] || {
		printf 'dotfiles: repository root is unavailable: %s\n' "$repo_root" >&2
		return 1
	}
	command -v git >/dev/null 2>&1 || {
		printf 'dotfiles: Git is required. Install Git and clone this repository first.\n' >&2
		return 1
	}
	platform=$(detect_platform) || {
		printf 'dotfiles: unsupported operating system: %s\n' "$(uname -s)" >&2
		return 1
	}
	manager=$(detect_package_manager) || {
		printf 'dotfiles: no supported package manager found for %s.\n' "$platform" >&2
		return 1
	}
	printf '  Platform: %s\n  Package manager: %s\n  Repository: %s\n' "$platform" "$manager" "$repo_root"
}

task_environment_install_fish() {
	if command -v fish >/dev/null 2>&1; then
		printf '  OK Fish is already installed: %s\n' "$(command -v fish)"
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
		printf '  OK tmux and Termux shell integration are already available.\n'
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
		printf 'dotfiles: Fish is not installed; run environment.install-fish first.\n' >&2
		return 1
	fi
	if [ "$dry_run" -eq 1 ]; then
		printf '  DRY-RUN set the login shell to Fish.\n'
		return 0
	fi

	if [ "$platform" = termux ]; then
		current_shell=
		[ ! -L "$HOME/.termux/shell" ] || current_shell=$(readlink "$HOME/.termux/shell")
		if [ "$current_shell" = "$fish_path" ]; then
			printf '  OK Fish is already the Termux login shell.\n'
			return 0
		fi
		command -v chsh >/dev/null 2>&1 || {
			printf 'dotfiles: Termux chsh is unavailable; install termux-tools.\n' >&2
			return 1
		}
		chsh -s fish
	else
		current_shell=
		if command -v getent >/dev/null 2>&1; then
			current_shell=$(getent passwd "$(id -un)" | cut -d: -f7)
		fi
		if [ "$current_shell" = "$fish_path" ]; then
			printf '  OK Fish is already the login shell.\n'
			return 0
		fi
		command -v chsh >/dev/null 2>&1 || {
			printf 'dotfiles: chsh is unavailable. Set your login shell to %s manually.\n' "$fish_path" >&2
			return 1
		}
		if [ "$non_interactive" -eq 1 ]; then
			printf 'dotfiles: changing the login shell may require authentication. Run: chsh -s %s\n' "$fish_path" >&2
			return 1
		fi
		chsh -s "$fish_path"
	fi
	printf '  Login shell set to Fish. Restart the terminal session to use it.\n'
}
