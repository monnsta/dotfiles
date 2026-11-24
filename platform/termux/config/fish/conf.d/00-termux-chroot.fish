if status is-interactive
	and not set -q TERMUX_CHROOT
	set -gx TERMUX_CHROOT 1
	exec termux-chroot
end

# Chroot environment
set -gx HOME /home
set -gx TMPDIR /tmp
