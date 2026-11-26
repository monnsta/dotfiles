#!/bin/sh

detect_package_manager() {
	case "$platform" in
		termux)
			command -v pkg >/dev/null 2>&1 || return 1
			printf '%s\n' pkg
			;;
		linux)
			if command -v apt-get >/dev/null 2>&1; then
				printf '%s\n' apt-get
			elif command -v dnf >/dev/null 2>&1; then
				printf '%s\n' dnf
			elif command -v pacman >/dev/null 2>&1; then
				printf '%s\n' pacman
			elif command -v zypper >/dev/null 2>&1; then
				printf '%s\n' zypper
			elif command -v apk >/dev/null 2>&1; then
				printf '%s\n' apk
			elif command -v brew >/dev/null 2>&1; then
				printf '%s\n' brew
			else
				return 1
			fi
			;;
		macos)
			if command -v brew >/dev/null 2>&1; then
				printf '%s\n' brew
			elif command -v port >/dev/null 2>&1; then
				printf '%s\n' port
			else
				return 1
			fi
			;;
		freebsd)
			command -v pkg >/dev/null 2>&1 || return 1
			printf '%s\n' pkg
			;;
		openbsd)
			command -v pkg_add >/dev/null 2>&1 || return 1
			printf '%s\n' pkg_add
			;;
		*) return 1 ;;
	esac
}
run_privileged() {
	if [ "$(id -u)" -eq 0 ]; then
		"$@"
	elif command -v doas >/dev/null 2>&1; then
		doas "$@"
	elif command -v sudo >/dev/null 2>&1; then
		sudo "$@"
	else
		ui_error 'Package installation requires root, doas, or sudo.'
		return 1
	fi
}
package_catalog_match() {
	tool=$1
	manager=$2
	field=$3
	catalog=$repo_root/install/packages/catalog.tsv
	for mapping in "$platform|$manager" "$platform|*" "*|$manager" "*|*"; do
		mapping_platform=${mapping%%|*}
		mapping_manager=${mapping#*|}
		value=$(awk -F '\t' -v tool="$tool" -v platform="$mapping_platform" -v manager="$mapping_manager" -v field="$field" '
			$0 !~ /^[[:space:]]*#/ && $1 == tool && $2 == platform && $3 == manager {
				print $field
				found = 1
				exit
			}
			END {
				if (!found) {
					exit 1
				}
			}
		' "$catalog") || value=
		if [ -n "$value" ]; then
			printf '%s\n' "$value"
			return 0
		fi
	done
	return 1
}

package_catalog_command() {
	package_catalog_match "$1" "$2" 4
}

package_catalog_lookup() {
	tool=$1
	manager=$2
	catalog=$repo_root/install/packages/catalog.tsv
	for mapping in "$platform|$manager" "$platform|*" "*|$manager" "*|*"; do
		mapping_platform=${mapping%%|*}
		mapping_manager=${mapping#*|}
		packages=$(awk -F '\t' -v tool="$tool" -v platform="$mapping_platform" -v manager="$mapping_manager" '
			$0 !~ /^[[:space:]]*#/ && $1 == tool && $2 == platform && $3 == manager {
				print $5
			}
		' "$catalog")
		if [ -n "$packages" ]; then
			printf '%s\n' "$packages"
			return 0
		fi
	done
	return 1
}

install_packages_with_manager() {
	manager=$1
	shift
	[ "$#" -gt 0 ] || return 0

	if [ "$dry_run" -eq 1 ]; then
		ui_info "Would install packages using $manager:"
		for package do ui_detail "$package"; done
		return 0
	fi

	ui_info "Package manager: $manager"
	for package do ui_detail "$package"; done
	case "$manager" in
		pkg)
			if [ "$platform" = termux ]; then
				pkg install -y "$@"
			else
				run_privileged pkg install -y "$@"
			fi
			;;
		pkg_add) run_privileged pkg_add -I "$@" ;;
		brew) brew install "$@" ;;
		port) run_privileged port install "$@" ;;
		apt-get)
			run_privileged apt-get update &&
				run_privileged apt-get install -y "$@"
			;;
		dnf) run_privileged dnf install -y "$@" ;;
		pacman) run_privileged pacman -S --needed --noconfirm "$@" ;;
		zypper) run_privileged zypper --non-interactive install "$@" ;;
		apk) run_privileged apk add "$@" ;;
		*) ui_error "Unsupported package manager: $manager"; return 1 ;;
	esac
}
install_tool() {
	tool=$1
	manager=$(detect_package_manager) || {
		ui_error 'No supported package manager found.'
		return 1
	}
	packages=$(package_catalog_lookup "$tool" "$manager") || {
		ui_error "No package mapping for $tool on $platform using $manager."
		return 1
	}
	set -- $packages
	install_packages_with_manager "$manager" "$@"
}
