-- Open files as clickable tabs at the top. A click switches to a file; the
-- cross or a middle click closes it, saving it first.

local api, fn = vim.api, vim.fn
local M = {}

function M.close(buf)
  vim.schedule(function()
    if not api.nvim_buf_is_valid(buf) then
      return
    end
    api.nvim_buf_call(buf, function()
      vim.cmd("silent! update")
    end)
    pcall(vim.cmd.bdelete, buf)
  end)
end

function M.open(buf, _, button)
  if button == "m" then
    return M.close(buf)
  end
  vim.schedule(function()
    vim.cmd("silent! update")
    if api.nvim_buf_is_valid(buf) then
      api.nvim_set_current_buf(buf)
    end
  end)
end

function M.render()
  local parts = {}
  local current = api.nvim_get_current_buf()
  for _, buf in ipairs(api.nvim_list_bufs()) do
    if vim.bo[buf].buflisted then
      local name = fn.fnamemodify(api.nvim_buf_get_name(buf), ":t")
      if name == "" then
        name = "New file"
      end
      local here = buf == current
      local hl = here and "%#NormieTabCurrent#" or "%#NormieTab#"
      local close = here and "%#NormieTabClose#" or hl
      local dot = vim.bo[buf].modified and " ●" or ""
      parts[#parts + 1] = ("%%%d@v:lua.Normie.open_tab@%s  %s%s %%X%%%d@v:lua.Normie.close_tab@%s× %%X"):format(
        buf,
        hl,
        name:gsub("%%", "%%%%"),
        dot,
        buf,
        close
      )
    end
  end
  return table.concat(parts, "%#NormieTabFill# ") .. "%#NormieTabFill#"
end

function M.setup()
  vim.o.showtabline = 2
  vim.o.tabline = "%!v:lua.Normie.tabline()"
end

return M
