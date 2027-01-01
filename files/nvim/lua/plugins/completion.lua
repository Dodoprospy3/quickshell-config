
return {
    {
        "saghen/blink.cmp",
        version = "1.*",

        dependencies = {
            "rafamadriz/friendly-snippets",
            "folke/lazydev.nvim",
        },

        opts = {
            snippets = {
                preset = "default",
            },

            keymap = {
                preset = "none",

                -- Snippet navigation / completion menu
                ["<Tab>"] = {
                    "snippet_forward",
                    "select_next",
                    "fallback",
                },

                ["<S-Tab>"] = {
                    "snippet_backward",
                    "select_prev",
                    "fallback",
                },

                -- Accept completion
                ["<CR>"] = {
                    "accept",
                    "fallback",
                },

                -- Completion menu navigation
                ["<C-n>"] = {
                    "select_next",
                    "fallback",
                },

                ["<C-p>"] = {
                    "select_prev",
                    "fallback",
                },

                -- Manual completion trigger
                ["<C-space>"] = {
                    "show",
                    "fallback",
                },

                -- Dismiss completion menu
                ["<C-e>"] = {
                    "cancel",
                    "fallback",
                },

                ["<C-k>"] = { "fallback" },

                ["<C-f>"] = {},
            },

            appearance = {
                use_nvim_cmp_as_default = false,
                nerd_font_variant = "normal",

                -- Text-only kind labels
                kind_icons = {},
            },

            signature = {
                enabled = true,
            },

            sources = {
                default = {
                    "lazydev",
                    "lsp",
                    "path",
                    "snippets",
                    "buffer",
                },

                providers = {
                    lazydev = {
                        name = "LazyDev",
                        module = "lazydev.integrations.blink",
                        score_offset = 100,
                    },

                    cmdline = {
                        min_keyword_length = 1,
                    },
                },
            },

            cmdline = {
                enabled = false,

                completion = {
                    menu = {
                        auto_show = true,
                    },
                },

                keymap = {
                    ["<CR>"] = {
                        "accept_and_enter",
                        "fallback",
                    },
                },
            },

            completion = {
                menu = {
                    -- Main completion menu: no rounded border
                    scrolloff = 1,
                    scrollbar = true,

                    draw = {
                        padding = 1,
                        gap = 1,

                        columns = {
                            { "label", "label_description", gap = 1 },
                            { "kind" },
                            { "source_name" },
                        },
                    },
                },

                documentation = {
                    auto_show = true,
                    auto_show_delay_ms = 500,

                    window = {
                        -- Documentation popup: rounded border
                        border = "rounded",
                        scrollbar = false,
                        winhighlight =
                            "Normal:BlinkCmpDoc,FloatBorder:BlinkCmpDocBorder,EndOfBuffer:BlinkCmpDoc",
                    },
                },
            },
        },
    },
}
