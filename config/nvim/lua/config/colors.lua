local theme = require("config.theme")
local primary = theme.syntax_function
local secondary = theme.syntax_type
local warm = theme.syntax_keyword
local string_color = theme.syntax_string
local neutral = theme.syntax_neutral

local highlights = {
	Function = { fg = primary, bold = true },
	Identifier = { fg = neutral },
	Statement = { fg = warm },
	Keyword = { fg = warm },
	Conditional = { fg = warm, italic = true },
	Repeat = { fg = warm, bold = true },
	Label = { fg = warm },
	Exception = { fg = warm, bold = true },
	String = { fg = string_color },
	Character = { fg = string_color },
	Type = { fg = secondary },
	Structure = { fg = secondary, bold = true },
	Constant = { fg = secondary },
	Boolean = { fg = secondary },
	Number = { fg = secondary },
	Special = { fg = secondary, italic = true },
	Operator = { fg = neutral },
	Delimiter = { fg = neutral },

	["@function"] = { fg = primary, bold = true },
	["@function.call"] = { fg = primary },
	["@function.method"] = { fg = primary },
	["@function.method.call"] = { fg = primary },
	["@function.builtin"] = { fg = primary, bold = true, italic = true },

	["@variable"] = { fg = neutral },
	["@variable.builtin"] = { fg = neutral, bold = true },
	["@variable.parameter"] = { fg = neutral, italic = true },
	["@variable.member"] = { fg = neutral },
	["@property"] = { fg = neutral },

	["@keyword"] = { fg = warm },
	["@keyword.control"] = { fg = warm },
	["@keyword.control.conditional"] = { fg = warm, italic = true },
	["@keyword.control.repeat"] = { fg = warm, bold = true },
	["@keyword.control.exception"] = { fg = warm, bold = true },
	["@keyword.operator"] = { fg = warm },
	["@keyword.import"] = { fg = warm, italic = true },
	["@keyword.directive"] = { fg = warm, bold = true },

	["@type"] = { fg = secondary },
	["@type.builtin"] = { fg = secondary, bold = true },
	["@type.definition"] = { fg = secondary, bold = true },
	["@constant"] = { fg = secondary },
	["@constant.builtin"] = { fg = secondary, bold = true },
	["@constant.macro"] = { fg = secondary, italic = true },
	["@boolean"] = { fg = secondary },
	["@number"] = { fg = secondary },

	["@string"] = { fg = string_color },
	["@string.special"] = { fg = string_color, italic = true },
	["@string.escape"] = { fg = string_color, bold = true },

	["@operator"] = { fg = neutral },
	["@punctuation.bracket"] = { fg = neutral },
	["@punctuation.delimiter"] = { fg = neutral },
	["@punctuation.special"] = { fg = neutral, bold = true },

	TrailingWhitespace = { bg = theme.danger },
}

local M = {}

function M.apply()
	for group, style in pairs(highlights) do
		vim.api.nvim_set_hl(0, group, style)
	end
end

return M
