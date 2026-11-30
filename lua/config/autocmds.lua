-- Nothing here creates an autocommand yet: the ones we have are registered
-- where they belong (format-on-save in util/format.lua, LSP keymaps in
-- plugins/lsp.lua). This file is for plugin globals that must be set before
-- the plugin loads.

-- Terraform formatting
vim.g.terraform_fmt_on_save = 1

-- Svelte plugin settings
vim.g.vim_svelte_plugin_use_typescript = 1
vim.g.vim_svelte_plugin_debug = 1