return {
  { "windwp/nvim-autopairs", event = "InsertEnter", opts = {} },
  { "nvim-mini/mini.ai", opts = {} },
  { "LiadOz/nvim-dap-repl-highlights", opts = {} }, -- skip if not needed

  -- flash
  {
    "folke/flash.nvim",
    config = function()
      require("flash").setup({})
    end,
  },

  -- ts-comments
  {
    "folke/ts-comments.nvim",
    config = function()
      require("ts-comments").setup({})
    end,
  },

  -- nix syntax
  { "LnL7/vim-nix" },
}
