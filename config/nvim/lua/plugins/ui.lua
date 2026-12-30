local theme = require("config.theme")

return {
	{
		"folke/noice.nvim",
		opts = {
			cmdline = { enabled = false },
			messages = { enabled = false },
			popupmenu = { enabled = true },
			lsp = {
				hover = {
					enabled = true,
					view = "hover",
					opts = { border = { style = "rounded" } },
				},
			},
		},
	},

	{
		"akinsho/bufferline.nvim",
		event = "VeryLazy",
		keys = {
			{ "<S-h>", "<cmd>BufferLineCyclePrev<cr>", desc = "Prev Buffer" },
			{ "<S-l>", "<cmd>BufferLineCycleNext<cr>", desc = "Next Buffer" },
			{ "[b", "<cmd>BufferLineCyclePrev<cr>", desc = "Prev Buffer" },
			{ "]b", "<cmd>BufferLineCycleNext<cr>", desc = "Next Buffer" },
			{ "<leader>bp", "<cmd>BufferLineTogglePin<cr>", desc = "Toggle Pin" },
			{ "<leader>bP", "<cmd>BufferLineGroupClose ungrouped<cr>", desc = "Close Non-Pinned" },
			{ "<leader>bo", "<cmd>BufferLineCloseOthers<cr>", desc = "Close Other Buffers" },
			{ "<leader>br", "<cmd>BufferLineCloseRight<cr>", desc = "Close Buffers to the Right" },
			{ "<leader>bl", "<cmd>BufferLineCloseLeft<cr>", desc = "Close Buffers to the Left" },
		},
		opts = {
			highlights = {
				fill = { fg = theme.muted, bg = theme.background },
				background = { fg = theme.muted, bg = theme.background },
				buffer = { fg = theme.muted, bg = theme.background },
				buffer_visible = { fg = theme.muted, bg = theme.surface },
				buffer_selected = { fg = theme.foreground, bg = theme.surface_alt, bold = true },
				tab = { fg = theme.muted, bg = theme.background },
				tab_selected = { fg = theme.background, bg = theme.accent, bold = true },
				tab_close = { fg = theme.danger, bg = theme.background },
				close_button = { fg = theme.muted, bg = theme.background },
				close_button_visible = { fg = theme.muted, bg = theme.surface },
				close_button_selected = { fg = theme.danger, bg = theme.surface_alt },
				indicator_selected = { fg = theme.accent, bg = theme.surface_alt },
				modified = { fg = theme.warning, bg = theme.background },
				modified_visible = { fg = theme.warning, bg = theme.surface },
				modified_selected = { fg = theme.success, bg = theme.surface_alt },
				separator = { fg = theme.background, bg = theme.background },
				separator_visible = { fg = theme.surface, bg = theme.surface },
				separator_selected = { fg = theme.surface_alt, bg = theme.surface_alt },
				offset = { fg = theme.accent, bg = theme.background },
				offset_separator = { fg = theme.surface_alt, bg = theme.background },
				duplicate = { fg = theme.muted, bg = theme.background, italic = true },
				duplicate_visible = { fg = theme.muted, bg = theme.surface, italic = true },
				duplicate_selected = { fg = theme.accent_alt, bg = theme.surface_alt, italic = true },
			},
			options = {
				mode = "buffers",
				always_show_bufferline = true,
				diagnostics = "nvim_lsp",
				diagnostics_update_in_insert = false,
				custom_filter = function(buf_number)
					if vim.bo[buf_number].filetype == "" and vim.api.nvim_buf_get_name(buf_number) == "" then
						if not vim.bo[buf_number].modified and buf_number ~= vim.api.nvim_get_current_buf() then
							return false
						end
					end
					return true
				end,
				offsets = {
					{
						filetype = "neo-tree",
						text = "File Explorer",
						highlight = "Directory",
						text_align = "left",
					},
				},
			},
		},
	},

	{
		"nvim-lualine/lualine.nvim",
		opts = function(_, opts)
			local trouble = require("trouble")
			local trouble_symbols = trouble.statusline({
				mode = "symbols",
				groups = {},
				title = false,
				filter = { range = true },
				format = "{kind_icon}{symbol.name:Normal}",
			})

			local function get_dynamic_theme()
				local function section(bg, fg)
					return { fg = fg, bg = bg, bold = true }
				end

				local primary = { fg = theme.foreground, bg = theme.surface }
				local inactive = { fg = theme.muted, bg = theme.background }

				return {
					normal = {
						a = section(theme.accent, theme.background),
						b = primary,
						c = primary,
					},
					insert = {
						a = section(theme.success, theme.background),
						b = primary,
					},
					visual = {
						a = section(theme.purple, theme.background),
						b = primary,
					},
					command = {
						a = section(theme.danger, theme.background),
						b = primary,
					},
					inactive = {
						a = inactive,
						b = inactive,
						c = inactive,
					},
				}
			end

			opts.options = {
				theme = get_dynamic_theme(),
				globalstatus = true,
				component_separators = { left = "", right = "" },
				section_separators = { left = "", right = "" },
			}

			vim.api.nvim_create_autocmd("ColorScheme", {
				group = vim.api.nvim_create_augroup("UserLualineTheme", { clear = true }),
				callback = function()
					vim.schedule(function()
						local refreshed_opts = vim.deepcopy(opts)
						refreshed_opts.options.theme = get_dynamic_theme()
						require("lualine").setup(refreshed_opts)
					end)
				end,
			})

			opts.winbar = {
				lualine_a = {
					{ "filetype", icon_only = true, padding = { left = 1, right = 0 } },
					{ "filename", path = 0, symbols = { modified = " ●", readonly = " " } },
				},
				lualine_b = {},
				lualine_c = {
					{
						trouble_symbols and trouble_symbols.get,
						cond = function()
							return trouble_symbols and trouble_symbols.has()
						end,
					},
				},
			}

			opts.inactive_winbar = {
				lualine_a = {
					{ "filename", path = 0 },
				},
			}

			opts.sections = {
				lualine_a = {
					{
						"mode",
						fmt = function(str)
							return str:sub(1, 1)
						end,
					},
				},
				lualine_b = {
					{ "branch", icon = "" },
					{
						"diff",
						symbols = { added = "+", modified = "~", removed = "-" },
					},
				},
				lualine_c = {},
				lualine_x = {
					{
						"diagnostics",
						sources = { "nvim_diagnostic" },
						symbols = { error = "E", warn = "W", info = "I", hint = "H" },
						always_visible = true,
					},
				},
				lualine_y = {
					{
						function()
							local clients = vim.lsp.get_clients({ bufnr = 0 })
							if #clients == 0 then
								return ""
							end
							return "󰒋"
						end,
					},
				},
				lualine_z = { "%l:%c" },
			}
		end,
	},
}
