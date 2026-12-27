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
				local function get_hl(name, fallback_fg, fallback_bg)
					local hl = vim.api.nvim_get_hl(0, { name = name, link = false })
					if not hl or (not hl.fg and not hl.bg) then
						hl = vim.api.nvim_get_hl(0, { name = name })
					end
					return {
						fg = hl.fg and string.format("#%06x", hl.fg) or fallback_fg,
						bg = hl.bg and string.format("#%06x", hl.bg) or fallback_bg,
					}
				end

				local normal = get_hl("Normal", "#c5c5c5", "#1c1c1c")
				local status = get_hl("StatusLine", "#858585", "#262626")

				local blue = get_hl("Function", "#569cd6", normal.bg).fg
				local green = get_hl("String", "#6a9955", normal.bg).fg
				local purple = get_hl("Statement", "#c586c0", normal.bg).fg
				local red = get_hl("Error", "#f44747", normal.bg).fg

				return {
					normal = {
						a = { fg = normal.bg, bg = blue, bold = true },
						b = { fg = normal.fg, bg = status.bg },
						c = { fg = normal.fg, bg = status.bg },
					},
					insert = {
						a = { fg = normal.bg, bg = green, bold = true },
						b = { fg = normal.fg, bg = status.bg },
					},
					visual = {
						a = { fg = normal.bg, bg = purple, bold = true },
						b = { fg = normal.fg, bg = status.bg },
					},
					command = {
						a = { fg = normal.bg, bg = red, bold = true },
						b = { fg = normal.fg, bg = status.bg },
					},
					inactive = {
						a = { fg = status.fg, bg = status.bg },
						b = { fg = status.fg, bg = status.bg },
						c = { fg = status.fg, bg = status.bg },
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
