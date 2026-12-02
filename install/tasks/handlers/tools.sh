#!/bin/sh

task_install_chroot() {
	if [ "$platform" != termux ]; then
		ui_info 'Termux chroot support is not needed on this platform.'
		return 0
	fi
	task_install_tool proot
}

task_install_concord() {
	set -- --platform "$platform"
	[ "$dry_run" -eq 0 ] || set -- "$@" --dry-run
	[ "$non_interactive" -eq 0 ] || set -- "$@" --non-interactive
	sh "$repo_root/install/actions/install-concord.sh" "$@"
}

task_install_android_sdk() {
	set --
	[ "$dry_run" -eq 0 ] || set -- "$@" --dry-run
	[ "$non_interactive" -eq 0 ] || set -- "$@" --non-interactive
	[ -z "$platform" ] || set -- "$@" --platform "$platform"
	sh "$repo_root/install/actions/install-android-sdk.sh" "$@"
}

task_cleanup_android_sdk() {
	set -- --remove-managed
	[ "$dry_run" -eq 0 ] || set -- "$@" --dry-run
	[ "$backup_replace" -eq 0 ] || set -- "$@" --backup
	sh "$repo_root/install/actions/install-android-sdk.sh" "$@"
}
