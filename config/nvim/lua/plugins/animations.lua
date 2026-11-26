return {
	{
		"nvim-mini/mini.animate",
		event = "VeryLazy",
		opts = {
			scroll = { enable = false },
			cursor = {
				enable = true,
				timing = function(_, n)
					local steps = math.min(n, 4)
					return math.max(1, math.floor(20 / steps)), steps
				end,
			},
			resize = { enable = true },
			open = { enable = true },
			close = { enable = true },
		},
	},
}
