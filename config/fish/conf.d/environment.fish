# General environment
set -gx VIRTUAL_ENV_DISABLE_PROMPT 1
# Match the installer's default config root unless the user chose another.
if not set -q XDG_CONFIG_HOME; or test -z "$XDG_CONFIG_HOME"
    set -gx XDG_CONFIG_HOME "$HOME/.config"
end

set -gx PD "$HOME/Projects"

set -gx STARDICT_DATA_DIR "$HOME/.config/sdcv"

set -g fish_greeting ""
set -gx PROMPT_DIRTRIM 3
set -gx GNUPGHOME "$HOME/.config/gnupg"

# Default applications
set -gx EDITOR nvim
set -gx VISUAL nvim
set -gx PAGER "less -RFX"
set -gx BROWSER lynx

# Language and runtime
set -gx PYTHONDONTWRITEBYTECODE 1
set -gx LESS "-RFX --mouse --wheel-lines=1"
set -gx LANG en_US.UTF-8
set -gx LC_ALL en_US.UTF-8

# Git prompt
set -g __fish_git_prompt_showdirtystate 1
set -g __fish_git_prompt_showuntrackedfiles 1
set -g __fish_git_prompt_showstashstate 1
set -g __fish_git_prompt_showupstream verbose
set -g __fish_git_prompt_showcolorhints 1
