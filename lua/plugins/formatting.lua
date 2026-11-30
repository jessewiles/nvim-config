return {
  -- Formatting with none-ls (null-ls successor).
  --
  -- Python is NOT handled here: the ruff language server does it, replacing
  -- black (`ruff format`) and isort (`source.organizeImports`). See
  -- lua/util/format.lua and the format-on-save autocmd in lua/plugins/lsp.lua.
  -- none-ls only covers formatters that have no language server of their own.
  {
    "nvimtools/none-ls.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    config = function()
      local null_ls = require("null-ls")

      null_ls.setup({
        sources = {
          -- Lua formatting
          null_ls.builtins.formatting.stylua,
        },
        on_attach = function(client, bufnr)
          -- Colon call, not client.supports_method(...): the dot form is
          -- deprecated in Neovim 0.11+ and removed in 0.13.
          if client:supports_method("textDocument/formatting") then
            require("util.format").on_save(bufnr)
          end
        end,
      })
    end,
  },
}
