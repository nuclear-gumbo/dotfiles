-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

-- Ctrl+h/j/k/l moves between splits, and on to the next tmux pane at the edge
if vim.env.TMUX then
  for key, direction in pairs({ h = { "L", "left" }, j = { "D", "bottom" }, k = { "U", "top" }, l = { "R", "right" } }) do
    vim.keymap.set("n", "<C-" .. key .. ">", function()
      local window = vim.api.nvim_get_current_win()
      vim.cmd.wincmd(key)
      if vim.api.nvim_get_current_win() == window then
        local pane = vim.env.TMUX_PANE
        local edge = "#{pane_at_" .. direction[2] .. "}"
        vim.system({ "tmux", "if", "-F", "-t", pane, edge, "", "select-pane -t " .. pane .. " -" .. direction[1] })
      end
    end, { desc = "Go to split or tmux pane" })
  end
end
