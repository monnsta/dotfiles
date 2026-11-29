#!/bin/sh

task_install_chroot() {
	if [ "$platform" != termux ]; then
		ui_info 'Termux chroot support is not needed on this platform.'
		return 0
	fi
	task_install_tool proot
}
