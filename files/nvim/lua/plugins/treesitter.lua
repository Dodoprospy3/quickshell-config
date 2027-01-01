return {
    {
        "nvim-treesitter/nvim-treesitter",
        branch = "main",
        build = ":TSUpdate",

        config = function()
            require("nvim-treesitter").setup({
                install_dir = vim.fn.stdpath("data") .. "/site",
            })

            require("nvim-treesitter").install({
                "lua",
                "vim",
                "vimdoc",
                "bash",
                "python",
                "javascript",
                "typescript",
                "tsx",
                "jsx",
                "html",
                "css",
                "json",
                "markdown",
                "nix",

                -- QML (Qt): tree-sitter-qmljs grammar for syntax highlighting.
                "qmljs",
            })

            -- Map the `qml` filetype (set in config/lsp.lua) to the `qmljs`
            -- parser so treesitter highlighting kicks in for .qml files.
            vim.treesitter.language.register("qmljs", "qml")

            vim.api.nvim_create_autocmd("FileType", {
                pattern = "*",
                callback = function()
                    pcall(vim.treesitter.start)
                end,
            })
        end,
    },
}
