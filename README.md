# nvim-config

My Neovim config. Plugins are managed by [lazy.nvim](https://github.com/folke/lazy.nvim), which installs itself on first launch.

## Install

```sh
git clone git@github.com:jessewiles/nvim-config.git ~/.config/nvim
nvim
```

The Python provider expects a virtualenv at `~/.local/venv/nvim` with `pynvim` installed:

```sh
python3 -m venv ~/.local/venv/nvim
~/.local/venv/nvim/bin/pip install pynvim
```

Plugin versions are pinned in `lazy-lock.json`. Run `:Lazy restore` to match them, or `:Lazy update` to move them forward.

## Layout

```
init.lua            bootstrap lazy.nvim, leader key, load everything else
lua/config/         options, keymaps, autocmds
lua/plugins/        one lazy.nvim spec per file, loaded automatically
lua/util/           helpers for formatting and go-to-definition
```

## What's in it

- **LSP:** nvim-lspconfig with Mason, set up for `pyright`, `ruff` and `lua_ls`. Python formatting and import sorting come from ruff.
- **Completion:** nvim-cmp with LuaSnip.
- **Formatting:** format on save. none-ls runs stylua for Lua.
- **Navigation:** Telescope, NERDTree, ripgrep, and a `gd` that tries LSP first and falls back to ripgrep.
- **Git:** fugitive, lazygit, and webify for opening the current file or line on GitHub.
- **Syntax:** nvim-treesitter.
- **Colors:** awesome-vim-colorschemes, molokai by default. Change it in `lua/plugins/ui.lua`.
- **Learning plugins:** [optimus](https://github.com/microlearn-university/optimus-nlp-nvim), [rosetta](https://github.com/microlearn-university/rosetta-nvim), [ferris](https://github.com/microlearn-university/ferris-nvim) and [french-verbs](https://github.com/microlearn-university/french-verbs-nvim).

## Keymaps

Leader is `,`.

| Keys | Action |
| --- | --- |
| `,ff` `,fg` `,fb` | Telescope: find files, live grep, buffers |
| `gd` | Go to definition (LSP, ripgrep fallback) |
| `gr` `gi` `K` | References, implementation, hover |
| `,rn` `,ca` | Rename, code action |
| `[d` `]d` `,d` | Previous/next diagnostic, show diagnostic |
| `,gw` | Grep the project for the word under the cursor |
| `,f` | Format the buffer or selection |
| `,lg` | LazyGit |
| `,go` `,gy` | Open or yank the file's GitHub URL |
| `jj` | Leave insert mode |

The full list is in `lua/config/keymaps.lua` and `lua/plugins/lsp.lua`.
