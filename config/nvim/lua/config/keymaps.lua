vim.keymap.set("n", "<A-Left>", "zh", { desc = "Scroll left" })
vim.keymap.set("n", "<A-Right>", "zl", { desc = "Scroll right" })
vim.keymap.set("n", "<A-S-Left>", "zH", { desc = "Scroll left by a page" })
vim.keymap.set("n", "<A-S-Right>", "zL", { desc = "Scroll right by a page" })

local hover_group = vim.api.nvim_create_augroup("UserLspHover", { clear = true })

local function close_hover(buf)
	local win = vim.b[buf].user_lsp_hover_win
	if win and vim.api.nvim_win_is_valid(win) then
		vim.api.nvim_win_close(win, true)
	end
	if vim.api.nvim_buf_is_valid(buf) then
		vim.b[buf].user_lsp_hover_win = nil
	end
end

local function toggle_lsp_hover()
	local buf = vim.api.nvim_get_current_buf()
	local existing_win = vim.b[buf].user_lsp_hover_win

	if existing_win and vim.api.nvim_win_is_valid(existing_win) then
		close_hover(buf)
		return
	end

	if #vim.lsp.get_clients({ bufnr = buf }) == 0 then
		vim.cmd("normal! K")
		return
	end

	if vim.b[buf].user_lsp_hover_pending then
		return
	end

	local source_win = vim.api.nvim_get_current_win()
	local source_cursor = vim.api.nvim_win_get_cursor(source_win)
	local params = vim.lsp.util.make_position_params(source_win, "utf-16")
	vim.b[buf].user_lsp_hover_pending = true

	vim.lsp.buf_request_all(buf, "textDocument/hover", params, function(responses)
		if not vim.api.nvim_buf_is_valid(buf) then
			return
		end

		vim.b[buf].user_lsp_hover_pending = nil

		if not vim.api.nvim_win_is_valid(source_win) or vim.api.nvim_get_current_win() ~= source_win then
			return
		end

		local current_cursor = vim.api.nvim_win_get_cursor(source_win)
		if current_cursor[1] ~= source_cursor[1] or current_cursor[2] ~= source_cursor[2] then
			return
		end

		local contents
		for _, response in pairs(responses) do
			if response and response.result and response.result.contents then
				contents = response.result.contents
				break
			end
		end

		if not contents then
			return
		end

		local lines = vim.lsp.util.convert_input_to_markdown_lines(contents)
		if #lines == 0 then
			return
		end

		local _, hover_win = vim.lsp.util.open_floating_preview(lines, "markdown", {
			border = "rounded",
			focusable = false,
			close_events = { "CursorMoved", "CursorMovedI", "InsertCharPre", "BufHidden", "WinScrolled" },
		})

		vim.b[buf].user_lsp_hover_win = hover_win
		vim.api.nvim_create_autocmd("WinClosed", {
			group = hover_group,
			pattern = tostring(hover_win),
			once = true,
			callback = function()
				if vim.api.nvim_buf_is_valid(buf) and vim.b[buf].user_lsp_hover_win == hover_win then
					vim.b[buf].user_lsp_hover_win = nil
				end
			end,
		})
	end)
end

vim.keymap.set("n", "K", toggle_lsp_hover, { desc = "Toggle LSP hover" })

vim.api.nvim_create_autocmd("LspAttach", {
	group = hover_group,
	callback = function(event)
		vim.keymap.set("n", "K", toggle_lsp_hover, { buffer = event.buf, desc = "Toggle LSP hover" })
	end,
})

local function smart_home()
	local line = vim.api.nvim_get_current_line()
	local first_nonblank = line:find("%S") or 1
	return vim.fn.col(".") == first_nonblank and "0" or "^"
end

local function smart_end()
	if vim.fn.mode():match("^[iR]") then
		return "<C-o>$"
	end

	local line = vim.api.nvim_get_current_line()
	local trailing_whitespace = line:match("%s*$") or ""
	local last_nonblank = #line - #trailing_whitespace

	if last_nonblank < 1 then
		return "$"
	end

	if vim.fn.col(".") == last_nonblank and #line > last_nonblank then
		return "$"
	end

	return "g_"
end

vim.keymap.set({ "n", "x" }, "<Home>", smart_home, { expr = true, desc = "Smart Home" })
vim.keymap.set("i", "<Home>", function()
	return "<C-o>" .. smart_home()
end, { expr = true, desc = "Smart Home" })

vim.keymap.set({ "n", "x" }, "<End>", smart_end, { expr = true, desc = "Smart End" })
vim.keymap.set("i", "<End>", smart_end, { expr = true, desc = "Absolute End of Line" })

vim.keymap.set("n", "<leader>uW", function()
	vim.opt.list = not vim.opt.list:get()
end, { desc = "Toggle Whitespace" })
