local group = vim.api.nvim_create_augroup("UserAutocmds", { clear = true })
local colors_group = vim.api.nvim_create_augroup("UserColorOverrides", { clear = true })
local colors = require("config.colors")

local ignored_filetypes = {
    NvimTree = true,
    ["neo-tree"] = true,
    TelescopePrompt = true,
    lazy = true,
    mason = true,
    help = true,
}

local function clear_trailing_whitespace()
    local match_id = vim.w.trailing_whitespace_id
    if match_id then
        pcall(vim.fn.matchdelete, match_id)
        vim.w.trailing_whitespace_id = nil
    end
end

local function update_trailing_whitespace()
    clear_trailing_whitespace()

    if vim.bo.buftype ~= "" or not vim.bo.modifiable or ignored_filetypes[vim.bo.filetype] then
        return
    end

    vim.w.trailing_whitespace_id = vim.fn.matchadd("TrailingWhitespace", [[\s\+$]], 10)
end

local function apply_colors()
    vim.schedule(colors.apply)
end

vim.api.nvim_create_autocmd({ "BufWinEnter", "InsertLeave", "TextChanged" }, {
    group = group,
    callback = update_trailing_whitespace,
})

vim.api.nvim_create_autocmd("InsertEnter", {
    group = group,
    callback = clear_trailing_whitespace,
})

vim.api.nvim_create_autocmd({ "ColorScheme", "VimEnter" }, {
    group = colors_group,
    callback = apply_colors,
})

vim.api.nvim_create_autocmd("User", {
    group = colors_group,
    pattern = { "VeryLazy", "LazyLoad" },
    callback = apply_colors,
})

colors.apply()
