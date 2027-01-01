-- ============================================================
-- Diagnostic configuration
-- ============================================================

local normal_config = {
    update_in_insert = false,
    severity_sort = true,
    float = { border = 'rounded', source = 'if_many' },
    underline = true,
    signs = vim.g.have_nerd_fonts and {
        Error = "Error",
        Warn = "Warn",
        Info = "",
        Hint = "",
    } or { Error = "E", Warn = "W", Info = "I", Hint = "H" },
    virtual_text = {
        spacing = 4,
        source = "if_many",
    },
    virtual_lines = false,

    -- Auto open the float, so you can easily read the errors when jumping with `[d` and `]d`
    jump = {
        on_jump = function(_, bufnr)
            vim.diagnostic.open_float {
                bufnr = bufnr,
                scope = 'cursor',
                focus = false,
            }
        end,
    },
}

vim.diagnostic.config(normal_config)

-- Straight diagnostic underlines instead of squiggles
for _, type in ipairs({ "Error", "Warn", "Info", "Hint" }) do
    vim.api.nvim_set_hl(0, "DiagnosticUnderline" .. type, {
        undercurl = false,
        underline = true,
    })
end

local diag_group = vim.api.nvim_create_augroup("config.diagnostics.normal_only", { clear = true })

vim.api.nvim_create_autocmd("ModeChanged", {
    group = diag_group,
    callback = function()
        local mode = vim.fn.mode()
        if mode == "n" then
            vim.diagnostic.config(normal_config)
        elseif not mode:match("^no") then
            vim.diagnostic.config({
                virtual_text = false,
                signs = false,
                underline = false,
            })
        end
    end,
})

-- DEEZ:

--[[
vim.diagnostic.config {
    update_in_insert = false,
    severity_sort = true,
    underline = { severity = { min = vim.diagnostic.severity.WARN } },

    -- Can switch between these as you prefer
    virtual_text = true, -- Text shows up at the end of the line
    virtual_lines = false, -- Text shows up underneath the line, with virtual lines

    -- Auto open the float, so you can easily read the errors when jumping with `[d` and `]d`
    jump = {
        on_jump = function(_, bufnr)
            vim.diagnostic.open_float {
                bufnr = bufnr,
                scope = 'cursor',
                focus = false,
            }
        end,
    },
}
]]--

--[[
vim.diagnostic.config({
    underline = true,
})

vim.api.nvim_set_hl(0, 'DiagnosticUnderlineError', {
    undercurl = false,
    underline = true,
})

vim.api.nvim_set_hl(0, 'DiagnosticUnderlineWarn', {
    undercurl = false,
    underline = true,
})

vim.api.nvim_set_hl(0, 'DiagnosticUnderlineInfo', {
    undercurl = false,
    underline = true,
})

vim.api.nvim_set_hl(0, 'DiagnosticUnderlineHint', {
    undercurl = false,
    underline = true,
})
]]--



