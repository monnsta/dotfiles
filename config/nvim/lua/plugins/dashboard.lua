return {
    {
        "folke/snacks.nvim",
        opts = function(_, opts)
            opts.dashboard = opts.dashboard or {}
            opts.dashboard.width = math.max(20, math.min(60, vim.o.columns - 4))
            opts.dashboard.sections = {
                function()
                    local width = math.max(20, vim.o.columns - 4)
                    local wide = width >= 48 and vim.o.lines >= 32
                    local compact = width >= 38
                    local rule = string.rep("─", math.max(8, math.min(width - 8, 44)))
                    local version = vim.version()
                    local lines = {
                        "│ ╲ ││",
                        "││╲╲││",
                        "││ ╲ │",
                        "",
                        string.format("NVIM v%d.%d.%d", version.major, version.minor, version.patch),
                        rule,
                    }

                    if wide then
                        vim.list_extend(lines, {
                            "Nvim is open source and freely distributable",
                            "https://neovim.io/#chat",
                            rule,
                            "type  :help nvim<Enter>     if you are new!",
                            "type  :checkhealth<Enter>   to optimize Nvim",
                            "type  :q<Enter>             to exit",
                            "type  :help<Enter>          for help",
                            rule,
                            string.format("type  :help news<Enter>     for v%d.%d notes", version.major, version.minor),
                            rule,
                            "Help poor children in Uganda!",
                            "type  :help Kuwasha<Enter>  for information",
                        })
                    elseif compact then
                        vim.list_extend(lines, {
                            "Open source and freely distributable",
                            "https://neovim.io/#chat",
                            rule,
                            "type  :help nvim<Enter>    if you are new!",
                            "type  :checkhealth<Enter>  to optimize Nvim",
                        })
                    else
                        vim.list_extend(lines, {
                            "Open source editor",
                            "https://neovim.io",
                            rule,
                            "type :help nvim for help",
                        })
                    end

                    return {
                        title = table.concat(lines, "\n"),
                        align = "center",
                        padding = 1,
                    }
                end,
                { section = "keys", gap = 1, padding = 1 },
                { section = "startup" },
            }
        end,
    },
}
