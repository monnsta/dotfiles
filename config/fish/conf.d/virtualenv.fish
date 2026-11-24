function auto_source_venv --on-variable PWD
	if set -q VIRTUAL_ENV
		if not test -f ".venv/bin/activate.fish"; or test "$VIRTUAL_ENV" != "$PWD/.venv"
			deactivate
		end
	end

	if test -f ".venv/bin/activate.fish"
		if not set -q VIRTUAL_ENV; or test "$VIRTUAL_ENV" != "$PWD/.venv"
			source ".venv/bin/activate.fish"
		end
	end
end
