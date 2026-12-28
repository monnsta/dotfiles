# My Neovim Configuration

A personal Neovim setup built on [LazyVim](https://github.com/LazyVim/LazyVim), with a deliberately understated look, language-aware indentation, and a few workflow customizations.

## Requirements

- Neovim 0.11.2 or newer, built with LuaJIT
- Git 2.19 or newer
- A C compiler for Tree-sitter parsers
- The usual tools for your language servers and formatters
- A Nerd Font is optional; some plugin icons need one

LazyVim manages plugins and language-server installations. Tree-sitter and language servers may need additional system packages. Run **:checkhealth** and **:checkhealth nvim-treesitter** if a feature is missing.

## Installation

The installer deploys this configuration as individual symlinks under your Neovim config directory. Resolve any existing-file conflicts before replacing custom files. Start Neovim and let lazy.nvim install the plugins. After changing plugin specs, use **:Lazy sync**; after updates, check **:Lazy** for errors.

## Personal choices

- Indentation adapts to filetype. Common space-based formats use spaces, while Go, C-family files, shells, and other tab-friendly languages use tabs. Unknown filetypes fall back to tabs.
- The built-in default colorscheme is kept, with a small cool/warm syntax palette layered over it.
- Formatting on save is off. Use **:LazyFormat** when you want to format manually.
- Neo-tree shows dotfiles and follows the current file.
- Trailing whitespace is highlighted in red in editable text buffers and hidden while inserting.
- Undo history persists across sessions when files are saved.

## Keymaps

| Key | Action |
| --- | --- |
| Alt-Left / Alt-Right | Scroll horizontally |
| Alt-Shift-Left / Alt-Shift-Right | Scroll horizontally by a larger step |
| Home | Toggle between the first non-blank column and column 1 |
| End | In insert mode, go to the absolute physical end of the line; in normal mode, toggle between the last non-blank character and physical end |
| K | Toggle the current LSP hover window |
| Space u W | Toggle visible whitespace characters |
| Shift-h / Shift-l | Previous / next buffer |
| Space b p | Pin / unpin the current buffer |
| Space b P | Close ungrouped (non-pinned) buffers |
| Space g n | Open Neogit |
| Space g d | Open Diffview |
| Space g h | Open the current file's Git history |
| g s a / g s d / g s r | Add / delete / replace a surround |

Additional useful defaults include persistent undo, case-smart searching, and live preview for substitutions. LazyVim's default keymaps are also available; use **:WhichKey** or press Space and wait briefly to discover them.

## Structure

- **lua/config/** — editor options, keymaps, autocmds, and personal highlight overrides
- **lua/plugins/** — small LazyVim plugin overrides
- **lazy-lock.json** — pinned plugin revisions
- **stylua.toml** — Lua formatting rules
