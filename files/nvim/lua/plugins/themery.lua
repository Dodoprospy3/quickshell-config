return {
    {
        "zaldih/themery.nvim",
        lazy = false,
        config = function()
            local themery = require("themery")
            local persistence = require("themery.persistence")

            local themes = {
                "rose-pine",
                "vague",
                "gruvbox",
                "default",
                "tokyonight",
                "catppuccin",
                "kanagawa",
            }

            -- Git-tracked file that remembers the selected theme everywhere your
            -- config is synced. Themery's own state.json only lives in the local
            -- data directory.
            local selected_path = vim.fn.stdpath("config") .. "/lua/config/themery-selected.lua"

            local function read_selected_theme()
                -- Prefer the local state.json on the very first run so we don't
                -- clobber the theme you already had selected; afterwards both
                -- stay in sync.
                local state_path = vim.fn.stdpath("data") .. "/themery/state.json"
                local ok, content = pcall(vim.fn.readfile, state_path)
                if ok and #content > 0 then
                    local data = vim.json.decode(table.concat(content, "\n"))
                    if data and data.colorscheme then
                        return data.colorscheme
                    end
                end

                -- Fall back to the git-tracked selection file.
                local fn, err = loadfile(selected_path)
                if fn then
                    local name = fn()
                    if type(name) == "string" and name ~= "" then
                        return name
                    end
                end

                return themes[1]
            end

            local selected_theme = read_selected_theme()

            -- Write the chosen theme back into the git-tracked file so it
            -- persists everywhere, not only in the local state.json.
            local function persist_theme(name)
                selected_theme = name
                vim.fn.writefile({ 'return "' .. name .. '"' }, selected_path)
            end

            -- Hook every save path (Themery menu, setThemeByName/setThemeByIndex,
            -- and the fallback) so the selection is written to both the local
            -- state.json and this git-tracked file.
            local original_save_theme = persistence.saveTheme
            persistence.saveTheme = function(theme, theme_id)
                original_save_theme(theme, theme_id)
                if theme and theme.name then
                    persist_theme(theme.name)
                end
            end

            themery.setup({
                themes = themes,
                livePreview = true,
            })

            -- Make this config the source of truth: apply the persisted theme on
            -- startup (state.json may not exist yet on a new machine) and keep it
            -- in sync with state.json.
            themery.setThemeByName(selected_theme, true)
        end,
    },
}
