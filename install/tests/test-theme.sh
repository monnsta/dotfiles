#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
repo_root=$(CDPATH= cd -- "$script_dir/../.." && pwd -P)

temporary_dir=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-theme-test.XXXXXX")
trap 'rm -rf "$temporary_dir"' EXIT HUP INT TERM

generated_files='
platform/termux/home/.termux/colors.properties
config/nvim/lua/config/theme.lua
config/tmux/theme.conf
config/fish/conf.d/theme.fish
config/kew/themes/shared.theme
'

index=0
for file in $generated_files; do
    index=$((index + 1))
    cp "$repo_root/$file" "$temporary_dir/$index"
done

sh "$repo_root/tools/theme/generate.sh"

index=0
for file in $generated_files; do
    index=$((index + 1))
    if ! cmp "$temporary_dir/$index" "$repo_root/$file" >/dev/null 2>&1; then
        printf 'Generated theme file is out of date: %s\n' "$file" >&2
        exit 1
    fi
done

grep -Fq 'require("config.theme")' "$repo_root/config/nvim/lua/config/colors.lua"
grep -Fq 'Normal = { fg = theme.foreground, bg = theme.background }' "$repo_root/config/nvim/lua/config/colors.lua"
grep -Fq 'BufferLineBufferSelected = { fg = theme.foreground, bg = theme.surface_alt, bold = true }' "$repo_root/config/nvim/lua/config/colors.lua"
grep -Fq '["@lsp.type.class"] = "@type"' "$repo_root/config/nvim/lua/config/colors.lua"
grep -Fq '["@constructor"] = { fg = theme.syntax_type, bold = true }' "$repo_root/config/nvim/lua/config/colors.lua"
grep -Fq 'buffer_selected = { fg = theme.foreground, bg = theme.surface_alt, bold = true }' "$repo_root/config/nvim/lua/plugins/ui.lua"
if grep -Eq '^[[:space:]]*offset[[:space:]]*=' "$repo_root/config/nvim/lua/plugins/ui.lua"; then
    printf 'BufferLine uses an invalid offset highlight key.\n' >&2
    exit 1
fi
grep -Fq 'offset_separator = { fg = theme.surface_alt, bg = theme.background }' "$repo_root/config/nvim/lua/plugins/ui.lua"
grep -Fq 'set-option -g menu-style' "$repo_root/config/tmux/theme.conf"
grep -Fq 'set-option -g menu-selected-style' "$repo_root/config/tmux/theme.conf"
grep -Fq 'set-option -g popup-style' "$repo_root/config/tmux/theme.conf"
grep -Fq 'sh "$script_dir/mode-menu.sh" modes #{client_name}' "$repo_root/config/tmux/scripts/bind-status.sh"
mode_menu="$repo_root/config/tmux/scripts/mode-menu.sh"
grep -Fq '"Tab" '\''C-t'\'' ' "$mode_menu"
grep -Fq '"Resize" '\''C-n'\'' ' "$mode_menu"
grep -Fq '"Pane" '\''C-p'\'' ' "$mode_menu"
grep -Fq '"Move" '\''C-h'\'' ' "$mode_menu"
grep -Fq '"Search" '\''f'\'' ' "$mode_menu"
grep -Fq '"Session" '\''C-o'\'' ' "$mode_menu"
grep -Fq '"Tmux" '\''C-b'\'' ' "$mode_menu"
grep -Fq '"Enter Search" '\''NoKey'\'' ' "$mode_menu"
no_key_count=$(grep -Fc "'NoKey' 'run-shell" "$mode_menu" || true)
if [ "$no_key_count" -ne 1 ] || ! grep -Fq '"Enter Search" '\''NoKey'\'' ' "$mode_menu"; then
    printf 'Only Enter Search may omit a native menu shortcut.\\n' >&2
    exit 1
fi
if grep -Fq '#[fg=colour7]' "$mode_menu"; then
    printf 'F1 menu labels contain inline styles that trigger tmux truncation.\\n' >&2
    exit 1
fi
if grep -Fq '#{@theme_' "$repo_root/config/tmux/scripts/mode-menu.sh" "$repo_root/config/tmux/scripts/mode-panel.sh"; then
    printf 'Menu scripts contain unresolved theme formats.\n' >&2
    exit 1
fi
grep -Fq 'Cursor = { fg = theme.background, bg = theme.cursor }' "$repo_root/config/nvim/lua/config/colors.lua"
grep -Fq 'FloatBorder = { fg = theme.accent, bg = theme.surface }' "$repo_root/config/nvim/lua/config/colors.lua"
grep -Fq 'vim.opt.termguicolors = true' "$repo_root/config/nvim/lua/config/options.lua"
grep -Fq 'pattern = { "VeryLazy", "LazyLoad" }' "$repo_root/config/nvim/lua/config/autocmds.lua"
grep -Fq 'theme=shared' "$repo_root/config/kew/kewrc"
grep -Fq 'theme=shared' "$repo_root/platform/termux/config/kew/kewrc"
grep -Fq 'colorMode=2' "$repo_root/config/kew/kewrc"
grep -Fq 'colorMode=2' "$repo_root/platform/termux/config/kew/kewrc"
grep -Fq 'progress.duration=' "$repo_root/config/kew/themes/shared.theme"
grep -Fq 'set -g fish_color_normal' "$repo_root/config/fish/conf.d/theme.fish"
grep -Fq 'set -gx XDG_CONFIG_HOME "$HOME/.config"' "$repo_root/config/fish/conf.d/environment.fish"
grep -Fq 'or test -z "$XDG_CONFIG_HOME"' "$repo_root/config/fish/conf.d/environment.fish"
grep -Fq 'local theme = require("config.theme")' "$repo_root/config/nvim/lua/plugins/ui.lua"
grep -Fq 'BlinkCmpMenu = "Pmenu"' "$repo_root/config/nvim/lua/config/colors.lua"
grep -Fq 'FlashCurrent = "IncSearch"' "$repo_root/config/nvim/lua/config/colors.lua"
grep -Fq 'GrugFarResultsAddIndicator = { fg = theme.success }' "$repo_root/config/nvim/lua/config/colors.lua"
grep -Fq 'TodoBgFIX = { fg = theme.background, bg = theme.danger, bold = true }' "$repo_root/config/nvim/lua/config/colors.lua"
grep -Fq 'section(theme.accent, theme.background)' "$repo_root/config/nvim/lua/plugins/ui.lua"
if grep -Eq '#[[:xdigit:]]{6}' "$repo_root/config/nvim/lua/plugins/ui.lua"; then
    printf 'Lualine contains a hard-coded color. Use config.theme instead.\n' >&2
    exit 1
fi
grep -Fq 'set -l virtualenv_color (set_color $fish_color_virtualenv)' "$repo_root/config/fish/functions/fish_prompt.fish"
grep -Fq 'source-file "$HOME/.config/tmux/theme.conf"' "$repo_root/config/tmux/tmux.conf"
grep -Fq 'Generated by tools/theme/generate.sh' "$repo_root/platform/termux/home/.termux/colors.properties"

printf 'Shared theme tests passed.\n'
