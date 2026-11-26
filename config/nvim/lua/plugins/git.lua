return {
	{
		"NeogitOrg/neogit",
		dependencies = {
			"nvim-lua/plenary.nvim",
			"sindrets/diffview.nvim",
			"nvim-telescope/telescope.nvim",
		},
		cmd = "Neogit",
		keys = {
			{ "<leader>gn", "<cmd>Neogit<cr>", desc = "Neogit Status" },
			{ "<leader>gd", "<cmd>DiffviewOpen<cr>", desc = "Git Diffview" },
			{ "<leader>gh", "<cmd>DiffviewFileHistory %<cr>", desc = "File History" },
		},
		opts = {
			kind = "tab",
			integrations = {
				diffview = true,
			},
		},
	},
}
