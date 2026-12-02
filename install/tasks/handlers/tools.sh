#!/bin/sh

task_install_chroot() {
	if [ "$platform" != termux ]; then
		ui_info 'Termux chroot support is not needed on this platform.'
		return 0
	fi
	task_install_tool proot
}

task_install_android_sdk() {
	set -- --platform "$platform"
	[ "$dry_run" -eq 0 ] || set -- "$@" --dry-run
	[ "$non_interactive" -eq 0 ] || set -- "$@" --non-interactive
	sh "$repo_root/install/actions/install-android-sdk.sh" "$@"
}
