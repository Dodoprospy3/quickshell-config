return {
    "uga-rosa/ccc.nvim",
    event = "BufReadPost",
    cmd = { "CccPick", "CccConvert", "CccHighlighterEnable", "CccHighlighterToggle" },
    opts = {
        highlighter = {
            auto_enable = true,
            lsp = true,
        },
    },
}
