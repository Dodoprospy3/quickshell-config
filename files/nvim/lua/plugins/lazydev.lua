return {
    {
        "folke/lazydev.nvim",
        ft = "lua", -- only load on lua files
        opts = {
            library = {
                -- See the configuration section for more details
                -- Load LuaLS's bundled luv types when `vim.uv` is found (Neovim < 0.12).
                { path = "${lua_ls}/luv/library", words = { "vim%.uv" } },
                -- Load nvim-lspconfig's generated types for `lspconfig.settings.*` annotations.
                { path = "nvim-lspconfig/lua/lspconfig/types/lsp", words = { "lspconfig%.settings%." } },
            },
        },
    },
    { -- optional blink completion source for require statements and module annotations
        "saghen/blink.cmp",
        opts = {
            sources = {
                -- add lazydev to your completion providers
                default = { "lazydev", "lsp", "path", "snippets", "buffer" },
                providers = {
                    lazydev = {
                        name = "LazyDev",
                        module = "lazydev.integrations.blink",
                        -- make lazydev completions top priority (see `:h blink.cmp`)
                        score_offset = 100,
                    },
                },
            },
        },
    }
    -- { "folke/neodev.nvim", enabled = false }, -- make sure to uninstall or disable neodev.nvim
}
