return {
	{
		"folke/snacks.nvim",
		opts = {
			explorer = {
				enabled = false,
			},
		},
	},

	{
		"nvim-neo-tree/neo-tree.nvim",
		opts = {
			filesystem = {
				filtered_items = {
					visible = true,
					hide_dotfiles = false,
				},
				follow_current_file = { enabled = true },
			},
		},
	},
}
