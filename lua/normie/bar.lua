-- The bottom bar: the mode label, then buttons, then the file and position.
-- Buttons whose action cannot run are dimmed; buttons whose supporting
-- plugin is missing are left out.

local actions = require("normie.actions")
local menu = require("normie.menu")
local mode = require("normie.mode")

local api = vim.api
local M = {}

local vim_modes = {
  n = { "NORMAL", "NormieModeNormal" },
  no = { "PENDING", "NormieModeNormal" },
  i = { "INSERT", "NormieModeInsert" },
  ic = { "INSERT", "NormieModeInsert" },
  v = { "VISUAL", "NormieModeVisual" },
  V = { "V-LINE", "NormieModeVisual" },
  ["\22"] = { "V-BLOCK", "NormieModeVisual" },
  s = { "SELECT", "NormieModeVisual" },
  S = { "S-LINE", "NormieModeVisual" },
  ["\19"] = { "S-BLOCK", "NormieModeVisual" },
  R = { "REPLACE", "NormieModeReplace" },
  c = { "COMMAND", "NormieModeCommand" },
  t = { "TERMINAL", "NormieModeInsert" },
}

-- Icons are written as code points so that no editor can drop them. They
-- come from Nerd Fonts.
local function mode_label()
  if not mode.vim_mode then
    return "%#NormieModeNormie# \u{f037d} NORMIE "
  end
  local m = api.nvim_get_mode().mode
  local entry = vim_modes[m] or vim_modes[m:sub(1, 2)] or vim_modes[m:sub(1, 1)] or { m, "NormieModeNormal" }
  return ("%%#%s# \u{e62b} %s "):format(entry[2], entry[1])
end

local function split(command)
  return function()
    vim.cmd(command)
  end
end

local function command_menu()
  local autosave = actions.autosave_running()
  menu.open({
    {
      label = "Type a command…",
      run = function()
        api.nvim_feedkeys(vim.keycode("<C-\\><C-n>:"), "n", false)
      end,
    },
    {
      label = "Save",
      run = function()
        vim.cmd("silent! update")
      end,
    },
    autosave ~= nil and {
      label = autosave and "Stop saving automatically" or "Save automatically",
      run = actions.toggle_autosave,
    } or nil,
    {
      label = vim.wo.wrap and "Stop wrapping lines" or "Wrap long lines",
      run = function()
        vim.wo.wrap = not vim.wo.wrap
      end,
    },
    { label = "Split right", run = split("rightbelow vsplit") },
    { label = "Split down", run = split("rightbelow split") },
    vim.fn.winnr("$") > 1 and {
      label = "Close split",
      run = function()
        pcall(vim.cmd.close)
      end,
    } or nil,
    vim.fn.exists(":Mason") == 2 and {
      label = "Language tools (Mason)",
      run = split("Mason"),
    } or nil,
    {
      label = "Quit",
      run = function()
        vim.cmd("confirm qall")
      end,
    },
  })
end

-- shown: whether the button appears at all; enabled: whether it can act now.
local buttons = {
  { icon = "\u{f0c9}", label = "Menu", run = command_menu },
  { icon = "\u{f024b}", label = "Files", run = actions.files, shown = actions.can_files },
  { icon = "\u{f002}", label = "Search", run = actions.search, shown = actions.can_search },
  { icon = "\u{f0335}", label = "Fix", run = actions.fix, enabled = actions.can_fix },
  {
    icon = "\u{f027c}",
    label = "Format",
    run = function()
      actions.format()
    end,
    enabled = actions.can_format,
  },
  {
    icon = "\u{f054c}",
    label = "Undo",
    run = function()
      vim.cmd.undo()
    end,
    enabled = actions.can_undo,
  },
  {
    icon = "\u{f044e}",
    label = "Redo",
    run = function()
      vim.cmd.redo()
    end,
    enabled = actions.can_redo,
  },
}

-- Neovim calls a bar click on the press. The button's action waits for the
-- release, so the release cannot land in what the action opened, such as a
-- file tree, where a release opens the file under the cursor.
local pending

function M.click(index)
  local b = buttons[index]
  if index == 0 then
    mode.toggle()
  elseif b and (not b.enabled or b.enabled()) then
    pending = b.run
  end
end

-- Called by the key watcher on every left release.
function M.on_release()
  if pending then
    vim.schedule(pending)
    pending = nil
  end
end

function M.render()
  local parts = { "%0@v:lua.Normie.bar_click@" .. mode_label() .. "%X%#NormieBar# " }
  for i, b in ipairs(buttons) do
    if not b.shown or b.shown() then
      local on = not b.enabled or b.enabled()
      parts[#parts + 1] = ("%%%d@v:lua.Normie.bar_click@%s %s %s %%X%%#NormieBar# "):format(
        i,
        on and "%#NormieButton#" or "%#NormieButtonOff#",
        b.icon,
        b.label
      )
    end
  end
  parts[#parts + 1] = "%=%<%f%m  Ln %l, Col %c "
  return table.concat(parts)
end

function M.setup()
  vim.o.laststatus = 3
  vim.o.showmode = false
  vim.o.statusline = "%!v:lua.Normie.statusline()"
end

return M
