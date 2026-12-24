# Projects storage shortcut
alias pd 'cd ~/Projects'

# Directory listing
alias ls 'lsd --group-dirs=first'
alias ll 'ls -lAh --header'
alias la 'ls -A'
alias tra 'la --tree --ignore-glob ".git" --ignore-glob "__pycache__" --ignore-glob ".venv"'
alias tre 'ls --tree --ignore-glob ".git" --ignore-glob "__pycache__" --ignore-glob ".venv"'

# Utilities
alias grep 'grep --color=auto'
alias img 'chafa --scale 4'
alias c 'clear; and tmux clear-history'
alias e 'exit'

alias music kew
alias brows browsh
alias files ranger
alias calc qalc
function def --description 'Look up a word in the local SDCV dictionary'
	set -l config_dir "$HOME/.config"
	if set -q XDG_CONFIG_HOME
		set config_dir "$XDG_CONFIG_HOME"
	end
	command sdcv --color --utf8-output --data-dir "$config_dir/sdcv" $argv
end
