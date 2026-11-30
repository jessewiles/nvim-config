-- Formatting helpers.
--
-- Python is formatted by the ruff language server, which replaces both black
-- (`ruff format`) and isort (the `source.organizeImports` code action). Ruff
-- does not sort imports as part of formatting, so the code action has to be
-- applied explicitly and *before* the format pass.

local M = {}

-- Which client owns formatting for a filetype. pyright is never it — it has no
-- formatter, even though it is attached to every Python buffer.
local function formatter_for(ft)
  if ft == "python" then
    return "ruff"
  end
  return "null-ls"
end

--- Apply ruff's organize-imports code action synchronously.
--- Returns silently when ruff is not attached (e.g. a non-Python buffer).
function M.organize_imports(bufnr, timeout_ms)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  timeout_ms = timeout_ms or 2000

  local clients = vim.lsp.get_clients({ bufnr = bufnr, name = "ruff" })
  if #clients == 0 then
    return
  end
  local client = clients[1]

  local params = vim.lsp.util.make_range_params(0, client.offset_encoding)
  params.context = { only = { "source.organizeImports" }, diagnostics = {} }

  local responses = client:request_sync("textDocument/codeAction", params, timeout_ms, bufnr)
  if not responses or responses.err or not responses.result then
    return
  end

  for _, action in ipairs(responses.result) do
    -- Ruff returns the organize-imports action unresolved: no `edit`, no
    -- `command`. The actual text edit only arrives after codeAction/resolve.
    if not action.edit and not action.command then
      local resolved = client:request_sync("codeAction/resolve", action, timeout_ms, bufnr)
      if resolved and not resolved.err and resolved.result then
        action = resolved.result
      end
    end

    if action.edit then
      vim.lsp.util.apply_workspace_edit(action.edit, client.offset_encoding)
    elseif action.command then
      local command = type(action.command) == "table" and action.command or action
      client:exec_cmd(command, { bufnr = bufnr })
    end
  end
end

--- Format a buffer: sort imports (Python only), then run the formatter.
function M.format(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  local ft = vim.bo[bufnr].filetype
  local want = formatter_for(ft)

  if ft == "python" then
    M.organize_imports(bufnr)
  end

  vim.lsp.buf.format({
    bufnr = bufnr,
    timeout_ms = 3000,
    filter = function(client)
      return client.name == want
    end,
  })
end

--- Format only the visual selection. Import sorting is document-wide, so it is
--- deliberately skipped here — sorting imports from a range would be wrong.
function M.format_range()
  vim.lsp.buf.format({
    async = false,
    timeout_ms = 3000,
    filter = function(client)
      return client.name ~= "pyright"
    end,
  })
end

--- Register format-on-save for the given buffer.
function M.on_save(bufnr)
  vim.api.nvim_create_autocmd("BufWritePre", {
    group = vim.api.nvim_create_augroup("FormatOnSave" .. bufnr, { clear = true }),
    buffer = bufnr,
    callback = function()
      M.format(bufnr)
    end,
  })
end

return M
