if status is-interactive
	and not set -q TERMUX_CHROOT
	set -gx TERMUX_CHROOT 1
	exec termux-chroot
end

set -gx HOME /home
set -gx TMPDIR /tmp
