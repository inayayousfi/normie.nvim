-- Open files as clickable tabs at the top. A click switches to a file, the
-- cross or a middle click closes it after saving it, and the plus after the
-- last tab opens an empty file. A tab can also be dragged over a window to
-- open it in a split (see drag.lua).

local api, fn = vim.api, vim.fn
local M = {}

-- The window where files open: the current one, or the previous one when
-- the current window shows a tool such as a file tree.
local function editing_window()
  if vim.bo.buftype ~= "" then
    vim.cmd("wincmd p")
  end
end

function M.close(buf)
  vim.schedule(function()
    if not api.nvim_buf_is_valid(buf) then
      return
    end
    api.nvim_buf_call(buf, function()
      vim.cmd("silent! update")
    end)
    if pcall(vim.cmd.bdelete, buf) or not api.nvim_buf_is_valid(buf) then
      return
    end
    -- Still modified: a file without a name, or one that could not be written.
    require("normie.menu").open({
      {
        label = "Close without saving",
        run = function()
          pcall(vim.cmd, "bdelete! " .. buf)
        end,
      },
      { label = "Keep it open", run = function() end },
    })
  end)
end

function M.switch(buf)
  vim.schedule(function()
    if not api.nvim_buf_is_valid(buf) then
      return
    end
    editing_window()
    vim.cmd("silent! update")
    api.nvim_set_current_buf(buf)
  end)
end

function M.new()
  vim.schedule(function()
    editing_window()
    vim.cmd("silent! update")
    vim.cmd.enew()
  end)
end

-- Neovim calls this on the press. A middle click closes at once; a left
-- press waits for the release, because it may start a drag.
function M.open(buf, _, button)
  if button == "m" then
    return M.close(buf)
  end
  require("normie.drag").press_tab(buf)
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
  parts[#parts + 1] = "%0@v:lua.Normie.new_tab@%#NormieTabNew# + %X"
  return table.concat(parts, "%#NormieTabFill# ") .. "%#NormieTabFill#"
end

function M.setup()
  vim.o.showtabline = 2
  vim.o.tabline = "%!v:lua.Normie.tabline()"
  -- Tabs keep unsaved files open while another one is shown, like other
  -- editors do. Without it, nvim-tree opens a file in a split whenever the
  -- shown file has unsaved changes.
  vim.o.hidden = true
end

return M
