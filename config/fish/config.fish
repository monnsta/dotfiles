if not functions -q fisher
	curl --fail --silent --show-error --location https://raw.githubusercontent.com/jorgebucaran/fisher/main/functions/fisher.fish | source
	and fisher install jorgebucaran/fisher
end

if functions -q fisher; and test -f "$__fish_config_dir/fish_plugins"
	set -l installed_plugins (fisher list)
	set -l plugins_missing 0

	while read -l plugin
		if test -n "$plugin"; and not contains -- "$plugin" $installed_plugins
			set plugins_missing 1
			break
		end
	end < "$__fish_config_dir/fish_plugins"

	if test "$plugins_missing" -eq 1
		fisher update
	end
end

fish_add_path --prepend "$HOME/.local/bin"

if status is-interactive
	and not set -q TMUX
	tmux
end

auto_source_venv
