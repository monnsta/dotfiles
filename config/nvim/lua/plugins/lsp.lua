return {
	{
		"neovim/nvim-lspconfig",
		opts = {
			servers = {
				pyright = {},
				clangd = {
					mason = false,
					cmd = { "clangd" },
					keys = {
						{
							"<leader>ch",
							"<cmd>LspClangdSwitchSourceHeader<cr>",
							desc = "Switch Source/Header (C/C++)",
						},
					},
				},
				ts_ls = {},
				cssls = {},
				jdtls = {},
			},
		},
	},
}
