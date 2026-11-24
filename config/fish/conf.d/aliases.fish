# Navigation
alias pd 'cd ~/Projects'
alias exp ranger

# Directory listing
alias ls 'lsd --group-dirs=first'
alias ll 'ls -lAh --header'
alias la 'ls -A'
alias tra 'la --tree --ignore-glob ".git" --ignore-glob "__pycache__" --ignore-glob ".venv"'
alias tre 'ls --tree --ignore-glob ".git" --ignore-glob "__pycache__" --ignore-glob ".venv"'

# Editors and utilities
alias vim nvim
alias grep 'grep --color=auto'
alias c 'clear; and tmux clear-history'
alias e 'exit'
