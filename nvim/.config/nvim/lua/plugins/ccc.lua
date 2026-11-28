return {
  "uga-rosa/ccc.nvim",
  -- load on any file
  event = { "BufReadPost", "BufNewFile" },
  config = function()
    local ccc = require("ccc")

    ccc.setup({
      highlighter = {
        auto_enable = true, -- highlight colors
        lsp = true, -- lsp colors
      },
    })

    -- <leader>cp opens the picker (<leader>c alone is lazyvim's code group)
    vim.keymap.set("n", "<leader>cp", "<cmd>CccPick<cr>", { desc = "Selector de Color (CCC)" })
  end,
}
