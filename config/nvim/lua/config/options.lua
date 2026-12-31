local function set_indent(size, use_spaces)
	vim.opt_local.expandtab = use_spaces
	vim.opt_local.tabstop = size
	vim.opt_local.shiftwidth = size
	vim.opt_local.softtabstop = size
	vim.opt_local.shiftround = true
end

vim.opt.termguicolors = true
vim.opt.virtualedit = "all"
vim.opt.expandtab = false
vim.opt.tabstop = 4
vim.opt.shiftwidth = 0
vim.opt.softtabstop = -1
vim.opt.shiftround = true

vim.api.nvim_create_autocmd("FileType", {
	pattern = "*",
	callback = function()
		local ft = vim.bo.filetype
		local size, use_spaces = 4, false

		if vim.tbl_contains({ "lua", "python", "javascript", "javascriptreact", "typescript", "typescriptreact", "json", "yaml", "toml", "css", "scss", "html", "xml", "markdown" }, ft) then
			size, use_spaces = 4, true
		elseif ft == "make" then
			size, use_spaces = 8, false
		elseif vim.tbl_contains({ "go", "c", "cpp", "java", "kotlin", "rust", "sh", "bash", "fish" }, ft) then
			size, use_spaces = 4, false
		end

		set_indent(size, use_spaces)
	end,
})

vim.opt.listchars = {
	space = "·",
	tab = "───",
	trail = "*",
	nbsp = "+",
	eol = "¬",
}

vim.opt.showmode = false
vim.opt.cmdheight = 1
vim.opt.laststatus = 3
vim.opt.display:append("lastline")
vim.opt.conceallevel = 0

vim.opt.updatetime = 250
vim.opt.cursorline = true

vim.opt.numberwidth = 1
vim.opt.signcolumn = "yes:1"
vim.opt.statuscolumn = "%s%=%{v:relnum?v:relnum:v:lnum} "

vim.opt.scrolloff = 4
vim.opt.sidescrolloff = 8
vim.opt.splitbelow = true
vim.opt.splitright = true

vim.opt.undofile = true
vim.opt.confirm = true
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.inccommand = "split"
vim.opt.jumpoptions = "view"

vim.g.autoformat = false
