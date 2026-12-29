return {
    {
        "folke/snacks.nvim",
        opts = function(_, opts)
            opts.dashboard = opts.dashboard or {}

            vim.api.nvim_create_autocmd("FileType", {
                pattern = "snacks_dashboard",
                callback = function(event)
                    vim.keymap.set({ "n", "x" }, {
                        "h",
                        "j",
                        "k",
                        "l",
                        "w",
                        "W",
                        "b",
                        "B",
                        "e",
                        "E",
                        "0",
                        "^",
                        "$",
                        "gg",
                        "G",
                        "%",
                        "{",
                        "}",
                        "(",
                        ")",
                        "H",
                        "M",
                        "L",
                        "<Left>",
                        "<Down>",
                        "<Up>",
                        "<Right>",
                        "<Home>",
                        "<End>",
                        "<C-b>",
                        "<C-d>",
                        "<C-f>",
                        "<C-u>",
                        "<C-y>",
                        "<C-e>",
                        "<PageDown>",
                        "<PageUp>",
                        "<ScrollWheelDown>",
                        "<ScrollWheelUp>",
                        "<S-ScrollWheelDown>",
                        "<S-ScrollWheelUp>",
                        "<C-ScrollWheelDown>",
                        "<C-ScrollWheelUp>",
                    }, "<Nop>", {
                        buffer = event.buf,
                        silent = true,
                    })

                    vim.keymap.set("n", "<LeftMouse>", "<Nop>", {
                        buffer = event.buf,
                        silent = true,
                    })
                end,
            })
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

                    preset_keys = vim.tbl_filter(function(item)
                        local key = item.key or item[1]
                        return key ~= "l" and key ~= "x" and key ~= "q"
                    end, type(preset_keys) == "table" and preset_keys or {})
                    self.opts.preset.keys = preset_keys

                    for _, item in ipairs(type(preset_keys) == "table" and preset_keys or {}) do
                        local enabled = item.enabled
                        if type(enabled) == "function" then
                            enabled = enabled(self.opts)
                        end
                        local key = item.key or item[1]
                        if enabled ~= false and not item.hidden and key ~= "l" and key ~= "x" and key ~= "q" then
                            key_count = key_count + 1
                        end
                    end

                    self.opts.width = dashboard_width

                    local function banner_level(gap)
                        local key_rows = gap == 1 and key_count * 2 or key_count
                        local available = screen_height - key_rows - 2

                        if screen_width >= 50 and available >= 18 then
                            return 3
                        elseif dashboard_width >= 30 and available >= 12 then
                            return 2
                        elseif dashboard_width >= 9 and available >= 6 then
                            return 1
                        elseif dashboard_width >= 9 and available >= 4 then
                            return 0.5
                        end

                        return 0
                    end

                    local spaced_level = banner_level(1)
                    local compact_level = banner_level(0)
                    local key_gap = (compact_level > spaced_level or spaced_level == 0) and 0 or 1
                    local level = banner_level(key_gap)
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

                    if level >= 1 then
                        add_plain_line(" ")
                        add_line({ { version_text, hl = "String" } })
                        add_rule()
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
