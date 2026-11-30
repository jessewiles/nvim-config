return {
  -- LSP Configuration
  {
    "neovim/nvim-lspconfig",
    dependencies = {
      -- LSP installer
      { "williamboman/mason.nvim", config = true },
      { "williamboman/mason-lspconfig.nvim" },

      -- Useful status updates for LSP
      { "j-hui/fidget.nvim", opts = {} },

      -- Additional lua configuration
      { "folke/neodev.nvim", opts = {} },
    },
    config = function()
      -- Setup mason
      require("mason").setup()
      require("mason-lspconfig").setup({
        ensure_installed = {
          "pyright",  -- Python
          "ruff",     -- Python linter/formatter (updated from ruff_lsp)
          "lua_ls",   -- Lua
        },
      })

      -- LSP keymaps, driven by LspAttach rather than a per-server on_attach.
      --
      -- mason-lspconfig v2 auto-enables every installed server (its
      -- `automatic_enable` default), so the servers are already started from
      -- nvim-lspconfig's shipped configs by the time anything here runs. A
      -- hand-rolled vim.lsp.start() would just find the matching client and
      -- attach the buffer to it, silently discarding our on_attach. LspAttach
      -- fires for every client no matter who started it.
      local on_attach = function(client, bufnr)
        local map = function(keys, func, desc)
          vim.keymap.set("n", keys, func, { buffer = bufnr, desc = "LSP: " .. desc })
        end

        -- `gd` is mapped globally in config/keymaps.lua (LSP-first with a
        -- ripgrep fallback), so it is deliberately not re-mapped here.
        map("gr", vim.lsp.buf.references, "Goto References")
        map("gi", vim.lsp.buf.implementation, "Goto Implementation")
        map("gy", vim.lsp.buf.type_definition, "Type Definition")

        -- Documentation. Signature help lives on <C-s> in insert mode; the
        -- old normal-mode <C-k> binding shadowed the global "kill line".
        map("K", vim.lsp.buf.hover, "Hover Documentation")
        vim.keymap.set("i", "<C-s>", vim.lsp.buf.signature_help, {
          buffer = bufnr,
          desc = "LSP: Signature Documentation",
        })


        -- Actions
        map("<leader>rn", vim.lsp.buf.rename, "Rename")
        map("<leader>ca", vim.lsp.buf.code_action, "Code Action")
        map("<leader>oi", function()
          require("util.format").organize_imports()
        end, "Organize Imports")

        -- Python format-on-save: ruff replaces black + isort. Registered here
        -- rather than in none-ls, which no longer has any Python sources.
        if client.name == "ruff" then
          require("util.format").on_save(bufnr)
        end

        -- Diagnostics. jump() rather than goto_prev/goto_next: those are
        -- deprecated as of 0.11 and removed in 0.13.
        map("[d", function() vim.diagnostic.jump({ count = -1 }) end, "Previous Diagnostic")
        map("]d", function() vim.diagnostic.jump({ count = 1 }) end, "Next Diagnostic")
        map("<leader>d", vim.diagnostic.open_float, "Show Diagnostic")
        map("<leader>q", vim.diagnostic.setloclist, "Diagnostic List")
      end

      -- Run the keymap/format setup for every client that attaches.
      vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("UserLspAttach", { clear = true }),
        callback = function(args)
          local client = vim.lsp.get_client_by_id(args.data.client_id)
          if client then
            on_attach(client, args.buf)
          end
        end,
      })

      -- Configure servers. vim.lsp.config() merges into the config that
      -- nvim-lspconfig ships, so cmd / filetypes / root markers come from
      -- there and only the overrides live here.
      vim.lsp.config("*", {
        capabilities = require("cmp_nvim_lsp").default_capabilities(),
      })

      -- Python. pyright and ruff both attach, so the two are given separate
      -- jobs: pyright does type checking, ruff does linting. Without this
      -- split every Pyflakes-class problem is reported twice, once by each.
      --
      -- Each override below is disabled only because ruff reports the same
      -- thing by default (ruff's default select is E4, E7, E9, F — verified
      -- that all four rules named here fire out of the box). Anything ruff
      -- does NOT cover — reportMissingImports, reportAttributeAccessIssue,
      -- and every type error — is deliberately left on.
      vim.lsp.config("pyright", {
        -- diagnosticSeverityOverrides does not reach pyright's "X is not
        -- accessed" hints: those are a separate feature (HINT severity tagged
        -- DiagnosticTag.Unnecessary, used to grey out dead code) and they
        -- restate ruff's F401/F841. Filter them out here.
        --
        -- Matched on the message as well as the tag on purpose. Pyright also
        -- tags unreachable code Unnecessary, and ruff has no unreachable-code
        -- rule by default, so dropping every Unnecessary hint would lose real
        -- coverage. If pyright ever rewords this, the hint simply comes back.
        -- Pyright uses PULL diagnostics (textDocument/diagnostic, registered
        -- dynamically, which is why server_capabilities.diagnosticProvider is
        -- nil). publishDiagnostics is handled too, so this keeps working if
        -- that ever changes.
        handlers = (function()
          local function keep(d)
            local unnecessary = vim.tbl_contains(
              d.tags or {},
              vim.lsp.protocol.DiagnosticTag.Unnecessary
            )
            return not (unnecessary and d.message:match("is not accessed"))
          end

          return {
            ["textDocument/diagnostic"] = function(err, result, ctx)
              if result and result.items then
                result.items = vim.tbl_filter(keep, result.items)
              end
              for _, related in pairs((result or {}).relatedDocuments or {}) do
                if related.items then
                  related.items = vim.tbl_filter(keep, related.items)
                end
              end
              return vim.lsp.handlers["textDocument/diagnostic"](err, result, ctx)
            end,

            ["textDocument/publishDiagnostics"] = function(err, result, ctx)
              if result and result.diagnostics then
                result.diagnostics = vim.tbl_filter(keep, result.diagnostics)
              end
              return vim.lsp.handlers["textDocument/publishDiagnostics"](err, result, ctx)
            end,
          }
        end)(),
        settings = {
          python = {
            analysis = {
              typeCheckingMode = "basic",
              autoSearchPaths = true,
              useLibraryCodeForTypes = true,
              diagnosticSeverityOverrides = {
                reportUnusedImport = "none", -- ruff F401
                reportRedeclaration = "none", -- ruff F811
                reportUndefinedVariable = "none", -- ruff F821
                reportUnusedVariable = "none", -- ruff F841
              },
            },
          },
        },
      })

      -- Ruff: Python linter AND formatter (replaces black + isort).
      -- lineLength 99 carries over the old black --line-length 99 setting. A
      -- project's own pyproject.toml / ruff.toml overrides everything here.
      vim.lsp.config("ruff", {
        init_options = {
          settings = {
            lineLength = 99,
            organizeImports = true,
            lint = { enable = true },
          },
        },
      })

      -- Lua
      vim.lsp.config("lua_ls", {
        settings = {
          Lua = {
            workspace = { checkThirdParty = false },
            telemetry = { enable = false },
          },
        },
      })

      -- mason-lspconfig's automatic_enable already enables installed servers;
      -- listing them explicitly keeps the set obvious and is idempotent.
      vim.lsp.enable({ "pyright", "ruff", "lua_ls" })
    end,
  },

  -- Autocompletion
  {
    "hrsh7th/nvim-cmp",
    dependencies = {
      "hrsh7th/cmp-nvim-lsp",
      "hrsh7th/cmp-buffer",
      "hrsh7th/cmp-path",
      "L3MON4D3/LuaSnip",
      "saadparwaiz1/cmp_luasnip",
    },
    config = function()
      local cmp = require("cmp")
      local luasnip = require("luasnip")

      cmp.setup({
        snippet = {
          expand = function(args)
            luasnip.lsp_expand(args.body)
          end,
        },
        mapping = cmp.mapping.preset.insert({
          ["<C-d>"] = cmp.mapping.scroll_docs(-4),
          ["<C-f>"] = cmp.mapping.scroll_docs(4),
          ["<C-Space>"] = cmp.mapping.complete(),
          ["<CR>"] = cmp.mapping.confirm({
            behavior = cmp.ConfirmBehavior.Replace,
            select = true,
          }),
          ["<Tab>"] = cmp.mapping(function(fallback)
            if cmp.visible() then
              cmp.select_next_item()
            elseif luasnip.expand_or_jumpable() then
              luasnip.expand_or_jump()
            else
              fallback()
            end
          end, { "i", "s" }),
          ["<S-Tab>"] = cmp.mapping(function(fallback)
            if cmp.visible() then
              cmp.select_prev_item()
            elseif luasnip.jumpable(-1) then
              luasnip.jump(-1)
            else
              fallback()
            end
          end, { "i", "s" }),
        }),
        sources = {
          { name = "nvim_lsp" },
          { name = "luasnip" },
          { name = "buffer" },
          { name = "path" },
        },
      })
    end,
  },
}