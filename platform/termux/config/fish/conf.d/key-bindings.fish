# Termux clipboard insertion
function fish_user_key_bindings
	bind \ev 'commandline -i (termux-clipboard-get)'
end
