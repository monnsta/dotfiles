# Shared color theme

`theme/palette.tsv` is the only editable source for terminal, shell, editor, multiplexer, and TUI colors.

After changing the palette, regenerate the native files:

```sh
sh tools/theme/generate.sh
```

The POSIX `awk` generator writes:

- `platform/termux/home/.termux/colors.properties` for Termux's terminal palette.
- `config/nvim/lua/config/theme.lua` for Neovim's UI and syntax highlights.
- `config/tmux/theme.conf` for tmux theme options and base styles.
- `config/fish/conf.d/theme.fish` for Fish syntax, prompt, pager, and Git prompt colors.
- `config/kew/themes/shared.theme` for Kew's TrueColor interface.

Neovim uses the generated Lua module for its editor, floating windows, statusline, diagnostics, completion menus, and plugin interfaces. TrueColor rendering is enabled explicitly. The theme is reapplied after colorscheme changes, Neovim startup, LazyVim's startup event, and later lazy-loaded plugins.

Fish loads its generated theme from `conf.d`; its prompt and Git status colors use the same palette. When `XDG_CONFIG_HOME` is unset or empty, Fish exports the installer's default `$HOME/.config` path so Kew resolves its config and theme there on macOS as well. Kew is configured to use the generated `shared` theme in TrueColor mode. Termux and tmux consume the same source palette through their native configuration formats.

Generated files are committed so installations do not need an extra runtime dependency. The generator is used when the palette changes.

Do not edit generated files directly. Edit `theme/palette.tsv`, run the generator, and commit all resulting changes together.
