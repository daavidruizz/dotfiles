-- show dotfiles in the file picker (<leader><space>),
-- otherwise fd hides most of this repo
return {
  "folke/snacks.nvim",
  opts = {
    picker = {
      sources = {
        files = { hidden = true },
      },
    },
  },
}
