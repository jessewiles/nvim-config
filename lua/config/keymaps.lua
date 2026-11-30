local map = vim.keymap.set

-- jj to escape
map("i", "jj", "<ESC>", { desc = "Escape insert mode" })

-- Kill line
map("n", "<C-k>", "dd", { desc = "Kill line" })
map("i", "<C-k>", "<Esc>dd", { desc = "Kill line in insert" })

-- Jump to end/start of line during insert
map("i", "<C-e>", "<Esc>A", { desc = "Jump to end of line" })
map("i", "<C-a>", "<Esc>I", { desc = "Jump to start of line" })

-- Select all
map("n", "<leader>a", "ggVG", { desc = "Select all" })

-- Window navigation
map("n", "<leader>wn", ":new %:p:h<CR>", { desc = "New window with directory listing" })
map("n", "<leader>cdc", ":cd %:p:h<CR>", { desc = "Change to current file directory" })
map("n", "<leader>cdd", ":sil :cd ~<CR>", { desc = "Change to home directory" })

-- The old Windows-only <leader>ee (`! explorer .`) and <leader>go (`!"%:p"` to
-- execute the current file) are gone. <leader>go is webify's OpenFileInRepo,
-- which registers its mapping at startup as a lazy-load trigger and so silently
-- won that collision anyway.

-- Fold methods
map("n", "<leader>ind", ":set foldmethod=indent<CR>", { desc = "Set fold method to indent" })
map("n", "<leader>und", ":set foldmethod=manual<CR>", { desc = "Set fold method to manual" })

-- Python debugger
map("n", "<leader>pdb", "o# HACK JESSE: debugger: begin<CR>import pdb; pdb.set_trace()<CR># HACK JESSE: debugger: end<Esc>", { desc = "Insert pdb breakpoint" })
map("n", "<leader>hj", "oLOG.debug('HACKYJ')<CR>LOG.debug()<ESC>i", { desc = "Insert debug log" })

-- Search shortcuts (project-wide, via ripgrep)
local definition = require("util.definition")

-- Mapped globally, not in the LSP on_attach: filetypes with no language server
-- are exactly the ones that need the ripgrep fallback. Vim's builtin `gd` only
-- looks within the current function, which is never what we want here.
map("n", "gd", definition.goto_definition, { desc = "Goto definition (LSP, ripgrep fallback)" })
map("n", "<leader>gd", definition.goto_definition, { desc = "Goto definition (LSP, ripgrep fallback)" })
map("n", "<leader>gw", function()
  definition.grep_occurrences(vim.fn.expand("<cword>"))
end, { desc = "Grep project for word under cursor" })
map("n", "<leader>gW", function()
  definition.grep_occurrences(vim.fn.expand("<cWORD>"))
end, { desc = "Grep project for WORD under cursor" })
map("v", "<leader>gw", function()
  vim.cmd('noautocmd normal! "vy')
  definition.grep_occurrences(vim.fn.getreg("v"))
end, { desc = "Grep project for selection" })

-- Same searches scoped to the current file only (the old <leader>g* behaviour)
map("n", "<leader>gs", ":vimgrep /<C-r>// %<CR>:ccl<CR>:cwin<CR><C-W>J:nohls<CR>", { silent = true, desc = "Search current file for search register" })
map("n", "<leader>gcw", ":vimgrep /<C-r><C-w>/ %<CR>:ccl<CR>:cwin<CR><C-W>J:nohls<CR>", { silent = true, desc = "Search current file for word under cursor" })
map("n", "<leader>gcW", ":vimgrep /<C-r><C-a>/ %<CR>:ccl<CR>:cwin<CR><C-W>J:nohls<CR>", { silent = true, desc = "Search current file for WORD under cursor" })

-- Format with LSP. For Python this sorts imports then runs ruff format.
map("n", "<leader>f", function() require("util.format").format() end, { desc = "Format buffer" })
map("v", "<leader>f", function() require("util.format").format_range() end, { desc = "Format selection" })