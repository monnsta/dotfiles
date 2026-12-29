return {
    {
        "folke/snacks.nvim",
        opts = function(_, opts)
            opts.dashboard = opts.dashboard or {}
            opts.dashboard.width = math.max(1, math.min(60, vim.o.columns - 4))
            opts.dashboard.sections = {
                function(self)
                    local screen_width = self._size.width
                    local screen_height = self._size.height
                    local dashboard_width = math.max(1, math.min(60, screen_width - 4))
                    local version = vim.version()
                    local version_text = string.format("NVIM v%d.%d.%d", version.major, version.minor, version.patch)
                    local separator = string.rep("─", math.max(1, math.min(44, dashboard_width - 4)))
                    local key_count = 0
                    local preset_keys = self.opts.preset.keys or {}

                    if type(preset_keys) == "function" then
                        preset_keys = preset_keys(self)
                    end

                    for _, item in ipairs(type(preset_keys) == "table" and preset_keys or {}) do
                        local enabled = item.enabled
                        if type(enabled) == "function" then
                            enabled = enabled(self.opts)
                        end
                        if enabled ~= false and not item.hidden then
                            key_count = key_count + 1
                        end
                    end

                    self.opts.width = dashboard_width

                    local function banner_level(gap)
                        local key_rows = gap == 1 and key_count * 2 or key_count
                        local available = screen_height - key_rows - 2

                        if screen_width >= 50 and available >= 18 then
                            return 3, available
                        elseif dashboard_width >= 30 and available >= 12 then
                            return 2, available
                        elseif dashboard_width >= 9 and available >= 6 then
                            return 1, available
                        elseif dashboard_width >= 9 and available >= 4 then
                            return 0.5, available
                        end

                        return 0, available
                    end

                    local spaced_level = banner_level(1)
                    local compact_level = banner_level(0)
                    local key_gap = compact_level > spaced_level and 0 or 1
                    local level, available = banner_level(key_gap)
                    self.clean_nvim_dashboard = { gap = key_gap }

                    local text = {}

                    local function add_line(parts)
                        for index, part in ipairs(parts) do
                            local value = part[1]
                            if index == #parts then
                                value = value .. "\n"
                            end
                            table.insert(text, { value, hl = part.hl })
                        end
                    end

                    local function add_plain_line(value)
                        add_line({ { value } })
                    end

                    local function add_logo()
                        add_line({
                            { "│", hl = "Special" },
                            { " " },
                            { "╲ ││", hl = "String" },
                        })
                        add_line({
                            { "││", hl = "Special" },
                            { "╲╲││", hl = "String" },
                        })
                        add_line({
                            { "││", hl = "Special" },
                            { " " },
                            { "╲", hl = "String" },
                            { " " },
                            { "│", hl = "String" },
                        })
                    end

                    local function add_rule()
                        add_line({ { separator, hl = "NonText" } })
                    end

                    local function add_help(command, suffix, prefix)
                        add_line({
                            { prefix or "type  " },
                            { ":", hl = "SpecialKey" },
                            { command, hl = "Identifier" },
                            { "<Enter>", hl = "SpecialKey" },
                            { suffix or "" },
                        })
                    end

                    if dashboard_width >= 9 and level > 0 then
                        add_logo()
                    end

                    if level >= 3 then
                        add_plain_line(" ")
                        add_line({ { version_text, hl = "String" } })
                        add_rule()
                        add_plain_line("Nvim is open source and freely distributable")
                        add_plain_line("https://neovim.io/#chat")
                        add_rule()
                        add_help("help nvim", "     if you are new! ")
                        add_help("checkhealth", "   to optimize Nvim")
                        add_help("q", "             to exit         ")
                        add_help("help", "          for help        ")
                        add_rule()
                        add_help("help news", string.format("     for v%d.%d notes ", version.major, version.minor))
                        add_rule()
                        add_plain_line("Help poor children in Uganda!")
                        add_help("help Kuwasha", "  for information ")
                    elseif level >= 2 then
                        add_plain_line(" ")
                        add_line({ { version_text, hl = "String" } })
                        add_rule()
                        add_plain_line("Nvim is open source")
                        add_plain_line("https://neovim.io/#chat")
                        add_rule()
                        add_help("help nvim", "", "")
                        add_help("checkhealth", "", "")
                        add_help("q", " to exit", "")
                    elseif level >= 1 then
                        add_line({ { version_text, hl = "String" } })
                        add_rule()
                        add_help("help nvim", "", "")
                    elseif level >= 0.5 then
                        add_line({ { version_text, hl = "String" } })
                    end

                    if #text == 0 then
                        return {}
                    end

                    text[#text][1] = text[#text][1]:sub(1, -2)

                    return {
                        align = "center",
                        text = text,
                        padding = 1,
                    }
                end,
                function(self)
                    local gap = self.clean_nvim_dashboard and self.clean_nvim_dashboard.gap or 1
                    return {
                        section = "keys",
                        gap = gap,
                        padding = gap,
                    }
                end,
                { section = "startup" },
            }
        end,
    },
}
