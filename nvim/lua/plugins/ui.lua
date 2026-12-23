return {
  -- colorscheme
  {
    "folke/tokyonight.nvim",
    lazy = false,
    priority = 1000,
    config = function()
      vim.cmd.colorscheme("tokyonight")
    end,
  },

  -- bufferline
  { "akinsho/bufferline.nvim", opts = {} },

  -- lualine
  { "nvim-lualine/lualine.nvim", opts = {} },

  -- devicons
  { "nvim-tree/nvim-web-devicons", opts = {} },

  -- noice
  {
    "folke/noice.nvim",
    dependencies = { "MunifTanjim/nui.nvim" },
    opts = {},
  },

  -- indent-blankline
  {
    "lukas-reineke/indent-blankline.nvim",
    main = "ibl",
    opts = {
      indent = { char = "│" },
      scope = {
        show_start = false,
        show_end = false,
        show_exact_scope = true,
      },
      exclude = {
        filetypes = { "", "checkhealth", "help", "lspinfo", "packer", "TelescopePrompt", "TelescopeResults", "yaml" },
        buftypes = { "terminal", "quickfix" },
      },
    },
  },

  -- which-key
  { "folke/which-key.nvim", opts = {} },

  -- trouble
  {
    "folke/trouble.nvim",
    opts = { use_diagnostic_signs = true },
  },
}
