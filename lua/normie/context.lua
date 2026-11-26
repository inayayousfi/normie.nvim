-- Right-click menu, built at each click from what lies under the mouse. It
-- replaces Neovim's PopUp menu, whose entries cannot act on a selection made
-- while typing: Neovim runs the Insert-mode version of a PopUp entry, and
-- keeps that version separately.

local actions = require("normie.actions")
local menu = require("normie.menu")
local mode = require("normie.mode")

local api, fn = vim.api, vim.fn
local key = vim.keycode
local M = {}

function M.selecting()
  return api.nvim_get_mode().mode:match("^[vVsS\22\19]") ~= nil
end

-- A mouse selection is a Select-mode one, so Ctrl+G first turns it into a
-- Visual one, where the yank and delete keys work.
local selection_keys = { cut = '"+d', copy = '"+y', paste = '"+P', delete = '"_d' }

local function on_selection(action)
  local prefix = api.nvim_get_mode().mode:match("^[sS\19]") and "<C-g>" or ""
  api.nvim_feedkeys(key(prefix .. selection_keys[action]), "n", false)
end

local function paste()
  if M.selecting() then
    on_selection("paste")
  else
    api.nvim_paste(fn.getreg("+"), true, -1)
  end
end

function M.open()
  local items = {}
  local function add(label, run)
    items[#items + 1] = { label = label, run = run }
  end
  local url = require("vim.ui")._get_urls()[1]
  if url and vim.startswith(url, "http") then
    add("Open link", function()
      vim.ui.open(url)
    end)
  end
  if actions.has_lsp() then
    add("Go to definition", vim.lsp.buf.definition)
    add("Find references", vim.lsp.buf.references)
    add("Rename symbol", vim.lsp.buf.rename)
    add("Fix or refactor…", vim.lsp.buf.code_action)
  end
  if next(vim.diagnostic.get(0, { lnum = fn.line(".") - 1 })) then
    add("Show problem", vim.diagnostic.open_float)
  end
  local selecting = M.selecting()
  if selecting then
    add("Cut", function()
      on_selection("cut")
    end)
    add("Copy", function()
      on_selection("copy")
    end)
  end
  add("Paste", paste)
  if selecting then
    add("Delete", function()
      on_selection("delete")
    end)
  end
  add("Select all", mode.select_all)
  menu.open(items)
end

-- Whether a text position lies inside the current selection.
local function in_selection(line, col)
  local m = api.nvim_get_mode().mode
  local a, b = fn.getpos("v"), fn.getpos(".")
  if a[2] > b[2] or (a[2] == b[2] and a[3] > b[3]) then
    a, b = b, a
  end
  if line < a[2] or line > b[2] then
    return false
  end
  if m:match("^[VS]") then
    return true
  end
  return (line > a[2] or col >= a[3]) and (line < b[2] or col <= b[3])
end

-- Called from the key watcher on a right press. A press on text keeps a
-- selection it lands in, otherwise places the cursor like a left click, then
-- the menu opens. Returns true when it took the press.
function M.on_right_mouse()
  local pos = fn.getmousepos()
  if
    fn.pumvisible() == 1
    or pos.winid == 0
    or pos.line == 0
    or api.nvim_win_get_config(pos.winid).relative ~= ""
    or vim.bo[api.nvim_win_get_buf(pos.winid)].buftype ~= ""
  then
    return false
  end
  if pos.winid ~= api.nvim_get_current_win() or not (M.selecting() and in_selection(pos.line, pos.column)) then
    api.nvim_feedkeys(key("<LeftMouse><LeftRelease>"), "n", false)
  end
  api.nvim_feedkeys(key("<Cmd>lua require('normie.context').open()<CR>"), "n", false)
  return true
end

function M.setup()
  pcall(api.nvim_del_augroup_by_name, "nvim.popupmenu")
  pcall(vim.cmd, "aunmenu PopUp")

  -- Ctrl+click jumps to a definition, like in other editors.
  vim.keymap.set({ "n", "i" }, "<C-LeftMouse>", function()
    api.nvim_feedkeys(key("<LeftMouse>"), "ni", false)
    vim.schedule(function()
      if actions.has_lsp() then
        vim.lsp.buf.definition()
      end
    end)
  end, { desc = "Normie: go to definition" })
end

return M
