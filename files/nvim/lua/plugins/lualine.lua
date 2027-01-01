return {
    {
        'nvim-lualine/lualine.nvim',
        config = function()
            local ok, vague_theme = pcall(require, 'lualine.themes.vague')
            if not ok then
                vague_theme = {
                    normal = {
                        a = { fg = '#141415', bg = '#aeaed0', gui = 'bold' },
                        b = { fg = '#cdcdcd', bg = '#252530' },
                        c = { fg = '#909098', bg = '#18181c' },
                    },
                    insert = {
                        a = { fg = '#141415', bg = '#b4d4cf', gui = 'bold' },
                    },
                    visual = {
                        a = { fg = '#141415', bg = '#d27e99', gui = 'bold' },
                    },
                    replace = {
                        a = { fg = '#141415', bg = '#e8b589', gui = 'bold' },
                    },
                    inactive = {
                        a = { fg = '#606068', bg = '#18181c' },
                        b = { fg = '#606068', bg = '#18181c' },
                        c = { fg = '#606068', bg = '#18181c' },
                    },
                }
            end

            require('lualine').setup {
                options = {
                    icons_enabled = false,
                    theme = vague_theme,
                    component_separators = { left = '', right = '' },
                    section_separators = { left = '', right = '' },
                    disabled_filetypes = {
                        statusline = {},
                        winbar = {},
                    },
                    ignore_focus = {},
                    always_divide_middle = true,
                    always_show_tabline = true,
                    globalstatus = false,
                    refresh = {
                        statusline = 1000,
                        tabline = 1000,
                        winbar = 1000,
                        refresh_time = 16,
                        events = {
                            'WinEnter',
                            'BufEnter',
                            'BufWritePost',
                            'SessionLoadPost',
                            'FileChangedShellPost',
                            'VimResized',
                            'Filetype',
                            'CursorMoved',
                            'CursorMovedI',
                            'ModeChanged',
                        },
                    },
                },
                sections = {
                    lualine_a = { 'mode' },
                    lualine_b = { 'branch', 'diff', 'diagnostics' },
                    lualine_c = { 'filename' },
                    lualine_x = {},
                    lualine_y = { 'progress' },
                    lualine_z = { 'location' },
                },
                inactive_sections = {
                    lualine_a = {},
                    lualine_b = {},
                    lualine_c = { 'filename' },
                    lualine_x = { 'location' },
                    lualine_y = {},
                    lualine_z = {},
                },
                tabline = {},
                winbar = {},
                inactive_winbar = {},
                extensions = {},
            }
        end,
    },
}

