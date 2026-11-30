return {
  -- Bridge between current file and repo's web interface
  {
    "pabloariasal/webify.nvim",
    cmd = {
      "OpenFileInRepo",
      "OpenLineInRepo",
      "YankFileUrl",
      "YankLineUrl"
    },
    keys = {
      { "<leader>go", "<cmd>OpenFileInRepo<cr>", desc = "Open file in web browser" },
      { "<leader>gO", "<cmd>OpenLineInRepo<cr>", desc = "Open file in web browser (with line)" },
      { "<leader>gy", "<cmd>YankFileUrl +<cr>", desc = "Yank file URL to clipboard" },
      { "<leader>gY", "<cmd>YankLineUrl +<cr>", desc = "Yank file URL with line to clipboard" },
    },
  },
}