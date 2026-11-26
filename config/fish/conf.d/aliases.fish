# Projects storage shortcut
alias pd 'cd ~/Projects'

# Directory listing
alias ls 'lsd --group-dirs=first'
alias ll 'ls -lAh --header'
alias la 'ls -A'
alias tra 'la --tree --ignore-glob ".git" --ignore-glob "__pycache__" --ignore-glob ".venv"'
alias tre 'ls --tree --ignore-glob ".git" --ignore-glob "__pycache__" --ignore-glob ".venv"'

# Editors and utilities
alias grep 'grep --color=auto'
alias c 'clear; and tmux clear-history'
alias e 'exit'

alias music kew
alias brows browsh
alias file ranger
alias calc qalc
alias def 'sdcv --color --utf8-output'
