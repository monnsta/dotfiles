# Shared color theme

`theme/palette.tsv` is the only editable source for the terminal palette and semantic colors.

After changing the palette, regenerate the native files:

```sh
sh tools/theme/generate.sh
```

The generator uses POSIX `awk` and writes:

- `platform/termux/home/.termux/colors.properties` for Termux's terminal palette.
- `config/nvim/lua/config/theme.lua` for Neovim highlight colors.
- `config/tmux/theme.conf` for tmux theme variables and base styles.

tmux status formats and menu helpers refer to the generated `@theme_*` options. Neovim's custom highlight groups read the generated Lua module. The generated files are committed so installations do not need an extra runtime dependency; the generator is used when the palette changes.

Do not edit generated files directly. Run the generator and commit its output with the palette change.
