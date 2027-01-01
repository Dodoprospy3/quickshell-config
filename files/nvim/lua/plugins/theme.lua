return {
    {
        "vague-theme/vague.nvim",
        priority = 1000,
        lazy = false,
        config = function()
            require("vague").setup({})
            vim.cmd.colorscheme("vague")
        end,
    },
    { "rose-pine/neovim", name = "rose-pine", lazy = false },
    { "ellisonleao/gruvbox.nvim", lazy = false },
    { "folke/tokyonight.nvim", lazy = false },
    { "catppuccin/nvim", name = "catppuccin", lazy = false },
    { "rebelot/kanagawa.nvim", lazy = false },
}

