-- clang-format with a global Allman style, wherever the file is (sshfs too)
return {
  {
    "mason-org/mason.nvim",
    opts = { ensure_installed = { "clang-format" } },
  },
  {
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = {
        c = { "clang-format" },
        cpp = { "clang-format" },
      },
      formatters = {
        ["clang-format"] = {
          -- ReflowComments false so it leaves commented code alone
          -- ColumnLimit 120, llvm default is 80
          prepend_args = {
            "--style={BasedOnStyle: LLVM, BreakBeforeBraces: Allman, IndentWidth: 4, ReflowComments: false, ColumnLimit: 120}",
          },
        },
      },
    },
  },
}
