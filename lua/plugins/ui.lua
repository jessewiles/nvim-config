return {
  -- File explorer
  {
    "preservim/nerdtree",
    keys = {
      { "<leader>kff", "<cmd>NERDTreeFind<CR>", desc = "Find file in NERDTree" },
      { "<leader>kfc", "<cmd>NERDTreeClose<CR>", desc = "Close NERDTree" },
    },
    config = function()
      vim.g.NERDTreeWinPos = "right"
      vim.g.NERDTreeIgnore = { "__pycache__$", "\\.pyc$", "\\.pyo$" }
      vim.g.NERDTreeShowHidden = 1
    end,
  },

  -- Fuzzy finder
  {
    "nvim-telescope/telescope.nvim",
    branch = "0.1.x",
    dependencies = { "nvim-lua/plenary.nvim" },
    keys = {
      { "<leader>ff", "<cmd>Telescope find_files<CR>", desc = "Find files" },
      { "<leader>fg", "<cmd>Telescope live_grep<CR>", desc = "Live grep" },
      { "<leader>fb", "<cmd>Telescope buffers<CR>", desc = "Find buffers" },
      { "<leader>fh", "<cmd>Telescope help_tags<CR>", desc = "Help tags" },
    },
  },

  -- Git integration
  {
    "tpope/vim-fugitive",
  },
  {
    "kdheepak/lazygit.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    keys = {
      { "<leader>lg", "<cmd>LazyGit<CR>", desc = "Open LazyGit" },
    },
  },

  -- Ripgrep
  {
    "jremmen/vim-ripgrep",
    config = function()
      vim.g.rg_command = "rg --vimgrep -S"
    end,
  },

  -- Colorschemes
  { "rafi/awesome-vim-colorschemes" },
  { "rainglow/vim" },
  { "jdkanani/vim-material-theme" },
  { "sainnhe/sonokai" },
  { "sickill/vim-monokai" },

  -- Treesitter for better syntax highlighting
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",
    config = function()
      local parsers = {
        "python",
        "lua",
        "vim",
        "vimdoc",
        "javascript",
        "typescript",
        "svelte",
        "rust",
        "go",
        "json",
        "yaml",
        "toml",
        "markdown",
        "markdown_inline",
      }
      require("nvim-treesitter").install(parsers)

      -- Highlighting stays off; only use treesitter for indent
      vim.api.nvim_create_autocmd("FileType", {
        callback = function(ev)
          local lang = vim.treesitter.language.get_lang(ev.match)
          if lang and vim.list_contains(parsers, lang) then
            vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
          end
        end,
      })
    end,
  },

  -- Language-specific plugins
  { "leafOfTree/vim-svelte-plugin" },
  { "alx741/vim-rustfmt" },

  -- Load colorscheme after all plugins
  {
    "startup-nvim/startup.nvim",
    lazy = false,
    priority = 1000,
    config = function()
      -- Change your colorscheme here
      -- Available from your installed themes:
      -- From awesome-vim-colorschemes: afterglow, alduin, anderson, angr,
      --   apprentice, archery, atlas, ayu-dark, ayu-light, ayu-mirage,
      --   carbonized-dark, carbonized-light, challenger_deep, deep-space,
      --   deus, dogrun, flattened_dark, flattened_light, github, gotham,
      --   gruvbox, happy_hacking, hybrid, hybrid_material, hybrid_reverse,
      --   iceberg, jellybeans, lightning, lucid, lucius, materialbox,
      --   meta5, minimalist, molokai, molokayo, mountaineer, nord,
      --   oceanicnext, one-dark, onedark, onehalfdark, onehalflight,
      --   orbital, paramount, pink-moon, purify, pyte, rakr, rdark-terminal2,
      --   rigel, scheakur, seoul256, sierra, solarized8, sonokai, space-vim-dark,
      --   spacecamp, stellarized, tender, termschool, twilight256, two-firewatch
      -- From rainglow/vim: many options like hyrule-light, peacock, frontier, etc.
      -- Others: material-theme, sonokai, monokai

      local colorscheme = "molokai"  -- Change this to your preferred colorscheme

      -- Use different colorscheme for diff mode if desired
      if vim.o.diff then
        colorscheme = "harlequin"
      end

      vim.cmd(string.format([[try | colorscheme %s | catch | colorscheme default | endtry]], colorscheme))
    end,
  },
}
