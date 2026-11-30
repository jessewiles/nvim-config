-- Bootstrap lazy.nvim (modern plugin manager)
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable",
    lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

-- Set Python host
vim.g.python3_host_prog = vim.fn.expand("$HOME") .. "/.local/venv/nvim/bin/python"

-- Leader key
vim.g.mapleader = ","
vim.g.maplocalleader = ","

-- Load core settings
require("config.options")
require("config.keymaps")
require("config.autocmds")

-- Setup plugins (auto-loads all lua/plugins/*.lua specs)
require("lazy").setup("plugins", {
  change_detection = {
    notify = false,
  },
})
