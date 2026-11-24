if status is-interactive
	and not set -q TMUX
	tmux
end

auto_source_venv
