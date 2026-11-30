local opt = vim.opt

-- General
vim.cmd("syntax on")
opt.showmode = true
opt.wrap = false
opt.tabstop = 4
opt.softtabstop = 4
opt.expandtab = true
opt.shiftwidth = 4
opt.shiftround = true
opt.backspace = "indent,eol,start"
opt.autoindent = true
opt.smartindent = true
opt.copyindent = true
opt.number = true
opt.showmatch = true
opt.smartcase = true
opt.scrolloff = 4
opt.sidescrolloff = 2
opt.ruler = true
opt.foldmethod = "manual"
opt.encoding = "utf-8"
opt.fileencoding = "utf-8"

-- Spell check (disabled by default)
opt.spell = false
opt.spelllang = "en_us"

-- Display
opt.termguicolors = true
opt.background = "dark"
opt.lazyredraw = true
opt.laststatus = 2
opt.cmdheight = 2
opt.updatetime = 300
opt.shortmess:append("c")
opt.signcolumn = "yes"

-- Files
opt.backup = false
opt.swapfile = false
opt.writebackup = false
opt.hidden = true

-- Wild menu
opt.wildmenu = true
opt.wildmode = "list:full"
opt.wildignore = "*.swp,*.bak,*.pyc,__pycache__"

-- Show
opt.showcmd = true
opt.showfulltag = true
opt.list = true
opt.listchars = "tab:»·,trail:·,extends:…,nbsp:‗"

-- Colorscheme will be set after plugins load
