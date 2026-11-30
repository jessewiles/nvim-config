-- Tree-wide "go to definition" with LSP-first, ripgrep fallback.
--
-- vim.lsp.buf.definition() only works when a language server is attached and
-- has indexed the symbol. This module wraps it so that when LSP is unavailable
-- (no server for the filetype, server still starting, symbol defined in a file
-- the server doesn't own) we fall back to a ripgrep search across the project
-- for *declaration-shaped* matches, rather than every occurrence of the word.

local M = {}

-- Declaration patterns per filetype. %s is replaced with the escaped symbol.
-- These are ripgrep (Rust regex) patterns, matched case-sensitively.
local patterns = {
  python = {
    [[^\s*(async\s+)?def\s+%s\b]],
    [[^\s*class\s+%s\b]],
    [[^\s*%s\s*(:[^=]+)?=]],
  },
  lua = {
    [[function\s+([\w.]+[.:])?%s\s*\(]],
    [[(local\s+)?%s\s*=\s*function]],
    [[local\s+%s\b]],
    [[\[?['"]?%s['"]?\]?\s*=\s*function]],
  },
  javascript = {
    [[(export\s+)?(default\s+)?(async\s+)?function\s+\*?%s\b]],
    [[(export\s+)?class\s+%s\b]],
    [[(export\s+)?(const|let|var)\s+%s\b]],
    [[%s\s*[:=]\s*(async\s+)?(function|\()]],
  },
  rust = {
    [[(pub(\([^)]*\))?\s+)?(async\s+)?(unsafe\s+)?fn\s+%s\b]],
    [[(pub(\([^)]*\))?\s+)?(struct|enum|trait|union|type|const|static|mod)\s+%s\b]],
    [[impl(<[^>]*>)?\s+(\w+\s+for\s+)?%s\b]],
    [[macro_rules!\s+%s\b]],
  },
  go = {
    [[func\s+(\([^)]*\)\s*)?%s\b]],
    [[type\s+%s\b]],
    [[(const|var)\s+%s\b]],
    [[%s\s*:=]],
  },
  sh = {
    [[(function\s+)?%s\s*\(\s*\)]],
    [[^\s*%s=]],
  },
  fish = {
    [[function\s+%s\b]],
    [[set\s+(-\w+\s+)*%s\b]],
  },
}

-- Filetypes that share another filetype's patterns.
local aliases = {
  typescript = "javascript",
  javascriptreact = "javascript",
  typescriptreact = "javascript",
  svelte = "javascript",
  vue = "javascript",
  bash = "sh",
  zsh = "sh",
}

-- Used when the filetype is unknown: a broad "some keyword then the symbol"
-- net that covers most C-family and scripting languages.
-- NOTE: these use [==[ ]==] because a `]]` inside a regex character class
-- would otherwise close a plain [[ ]] Lua long string.
local generic = {
  [==[\b(def|class|function|fn|func|struct|enum|trait|interface|type|impl|module|namespace|const|let|var|local|public|private|protected|static)\s+[\w*&<>:\[\]]*\s*%s\b]==],
  [==[^\s*%s\s*[:=]]==],
  [==[^[\w\s*&<>:,\[\]]+\s+\*?%s\s*\(]==], -- C/C++/Java-style `ReturnType name(`
}

local function patterns_for(ft)
  return patterns[ft] or patterns[aliases[ft] or ""] or generic
end

-- Project root: prefer the attached LSP client's root, then common project
-- markers, then the file's directory. Never silently falls back to a cwd that
-- has nothing to do with the buffer.
local function project_root(bufnr)
  for _, client in ipairs(vim.lsp.get_clients({ bufnr = bufnr })) do
    if client.config.root_dir then
      return client.config.root_dir
    end
  end

  local markers = {
    ".git",
    "pyproject.toml",
    "setup.py",
    "package.json",
    "Cargo.toml",
    "go.mod",
    "Makefile",
  }
  local root = vim.fs.root(bufnr, markers)
  if root then
    return root
  end

  local name = vim.api.nvim_buf_get_name(bufnr)
  return name ~= "" and vim.fs.dirname(name) or vim.uv.cwd()
end

local function rg_escape(symbol)
  return (symbol:gsub("[%.%^%$%*%+%?%(%)%[%]%{%}%|\\/%-]", "\\%1"))
end

-- Run ripgrep and return quickfix-shaped entries.
local function rg_search(pattern, root)
  local result = vim.system({
    "rg",
    "--vimgrep",
    "--no-heading",
    "--color=never",
    "--max-count=200",
    "--regexp",
    pattern,
    root,
  }, { text = true }):wait()

  -- rg exits 1 for "no matches", which is not an error worth reporting.
  if result.code > 1 then
    vim.notify("ripgrep failed: " .. (result.stderr or "unknown error"), vim.log.levels.ERROR)
    return {}
  end

  local items = {}
  for line in (result.stdout or ""):gmatch("[^\n]+") do
    local file, lnum, col, text = line:match("^(.-):(%d+):(%d+):(.*)$")
    if file then
      table.insert(items, {
        filename = file,
        lnum = tonumber(lnum),
        col = tonumber(col),
        text = vim.trim(text),
      })
    end
  end
  return items
end

local function show(items, title)
  if #items == 1 then
    local item = items[1]
    vim.cmd("edit " .. vim.fn.fnameescape(item.filename))
    vim.api.nvim_win_set_cursor(0, { item.lnum, item.col - 1 })
    vim.cmd("normal! zz")
    return
  end

  vim.fn.setqflist({}, " ", { title = title, items = items })

  local ok, builtin = pcall(require, "telescope.builtin")
  if ok then
    builtin.quickfix({ prompt_title = title })
  else
    vim.cmd("copen")
  end
end

--- Search the project tree for declarations of `symbol`.
--- Falls back to every occurrence of the symbol if no declaration is found.
function M.grep(symbol)
  if not symbol or symbol == "" then
    vim.notify("No symbol under cursor", vim.log.levels.WARN)
    return
  end

  if vim.fn.executable("rg") == 0 then
    vim.notify("ripgrep (rg) is not installed — cannot search the tree", vim.log.levels.ERROR)
    return
  end

  local bufnr = vim.api.nvim_get_current_buf()
  local root = project_root(bufnr)
  local escaped = rg_escape(symbol)

  -- One alternation of all declaration patterns, so results stay in file order
  -- instead of being grouped by which pattern happened to match.
  local alts = {}
  for _, p in ipairs(patterns_for(vim.bo[bufnr].filetype)) do
    table.insert(alts, "(" .. p:format(escaped) .. ")")
  end

  local items = rg_search(table.concat(alts, "|"), root)
  if #items > 0 then
    show(items, "Definitions: " .. symbol)
    return
  end

  -- No declaration-shaped match. Show plain occurrences rather than nothing —
  -- the symbol may be defined by a macro, codegen, or a pattern we don't model.
  items = rg_search([[\b]] .. escaped .. [[\b]], root)
  if #items == 0 then
    vim.notify("No definition or occurrence of '" .. symbol .. "' under " .. root, vim.log.levels.WARN)
    return
  end
  vim.notify("No declaration found for '" .. symbol .. "' — showing occurrences", vim.log.levels.INFO)
  show(items, "Occurrences: " .. symbol)
end

--- Go to definition: try LSP, fall back to a tree-wide ripgrep search.
function M.goto_definition()
  local symbol = vim.fn.expand("<cword>")
  local bufnr = vim.api.nvim_get_current_buf()

  local has_lsp = false
  for _, client in ipairs(vim.lsp.get_clients({ bufnr = bufnr })) do
    if client:supports_method("textDocument/definition") then
      has_lsp = true
      break
    end
  end

  if not has_lsp then
    M.grep(symbol)
    return
  end

  local params = vim.lsp.util.make_position_params(0, "utf-8")
  vim.lsp.buf_request_all(bufnr, "textDocument/definition", params, function(results)
    local locations = {}
    local offset_encoding = "utf-8"

    for client_id, response in pairs(results) do
      local result = response.result
      if result then
        local client = vim.lsp.get_client_by_id(client_id)
        if client then
          offset_encoding = client.offset_encoding
        end
        vim.list_extend(locations, vim.islist(result) and result or { result })
      end
    end

    if #locations == 0 then
      -- LSP is attached but knows nothing about this symbol. This is the case
      -- the old current-file-only mapping never covered.
      M.grep(symbol)
      return
    end

    if #locations == 1 then
      vim.lsp.util.show_document(locations[1], offset_encoding, { focus = true })
      vim.cmd("normal! zz")
      return
    end

    vim.fn.setqflist({}, " ", {
      title = "LSP definitions: " .. symbol,
      items = vim.lsp.util.locations_to_items(locations, offset_encoding),
    })
    local ok, builtin = pcall(require, "telescope.builtin")
    if ok then
      builtin.quickfix({ prompt_title = "LSP definitions: " .. symbol })
    else
      vim.cmd("copen")
    end
  end)
end

--- Tree-wide grep for a literal string (all occurrences, not just declarations).
function M.grep_occurrences(symbol)
  if not symbol or symbol == "" then
    vim.notify("No symbol under cursor", vim.log.levels.WARN)
    return
  end
  if vim.fn.executable("rg") == 0 then
    vim.notify("ripgrep (rg) is not installed — cannot search the tree", vim.log.levels.ERROR)
    return
  end

  local root = project_root(vim.api.nvim_get_current_buf())
  local items = rg_search([[\b]] .. rg_escape(symbol) .. [[\b]], root)
  if #items == 0 then
    vim.notify("No occurrences of '" .. symbol .. "' under " .. root, vim.log.levels.WARN)
    return
  end
  show(items, "Occurrences: " .. symbol)
end

return M
