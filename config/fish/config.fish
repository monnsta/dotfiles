if not set -q __dotfiles_fisher_bootstrap
	if not type -q fisher
		set -gx __dotfiles_fisher_bootstrap 1
		curl --fail --silent --show-error --location https://raw.githubusercontent.com/jorgebucaran/fisher/65805abcdc4d73294b1cf6c5700576b017c6121a/functions/fisher.fish | source
		and fisher update
		set -e __dotfiles_fisher_bootstrap
	else if test -f "$__fish_config_dir/fish_plugins"
		set -l installed_plugins (fisher list)
		set -l plugins_missing 0

		while read -l plugin
			if test -n "$plugin"; and not contains -- "$plugin" $installed_plugins
				set plugins_missing 1
				break
			end
		end < "$__fish_config_dir/fish_plugins"

		if test "$plugins_missing" -eq 1
			set -gx __dotfiles_fisher_bootstrap 1
			fisher update
			set -e __dotfiles_fisher_bootstrap
		end
	end
end

fish_add_path --prepend "$HOME/.local/bin"

if status is-interactive
	and not set -q ZELLIJ
	zellij
end

auto_source_venv
