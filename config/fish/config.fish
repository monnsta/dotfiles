if status is-interactive
	and not set -q TMUX
	tmux
end

fish_add_path --prepend "$HOME/.local/bin"

auto_source_venv
