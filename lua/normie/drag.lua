-- Drag and drop: press on a tab or on a file in nvim-tree, drag it over a
-- window and release. The window's left, right, top or bottom edge opens the
-- file in a split on that side; its center opens it in that window. A pink
-- overlay shows where it will go while dragging.

local api, fn = vim.api, vim.fn
local M = {}

local source -- { buf = n } for a tab, { tree = true, path = p } for a tree file
local dragged = false
local overlay -- { win, buf }

local function hide_overlay()
  if overlay then
    pcall(api.nvim_win_close, overlay.win, true)
    pcall(api.nvim_buf_delete, overlay.buf, { force = true })
    overlay = nil
  end
end

local function show_overlay(rect)
  local config = {
    relative = "editor",
    row = rect.row,
    col = rect.col,
    width = math.max(1, rect.width),
    height = math.max(1, rect.height),
  }
  if overlay and api.nvim_win_is_valid(overlay.win) then
    api.nvim_win_set_config(overlay.win, config)
    return
  end
  local buf = api.nvim_create_buf(false, true)
  local win = api.nvim_open_win(
    buf,
    false,
    vim.tbl_extend("force", config, {
      focusable = false,
      mouse = false,
      style = "minimal",
      zindex = 60,
      noautocmd = true,
    })
  )
  vim.wo[win].winhighlight = "Normal:NormieDropZone"
  vim.wo[win].winblend = 60
  overlay = { win = win, buf = buf }
end

local function is_target(win)
  if win == 0 or not api.nvim_win_is_valid(win) or api.nvim_win_get_config(win).relative ~= "" then
    return false
  end
  local buftype = vim.bo[api.nvim_win_get_buf(win)].buftype
  return buftype == "" or buftype == "help"
end

--- @return string? zone, table? rect on the screen for the overlay
local function zone_at(pos)
  local win = pos.winid
  -- On the tab line, getmousepos() names the window below with winrow 0.
  if not is_target(win) or pos.winrow < 1 or pos.winrow > api.nvim_win_get_height(win) then
    return nil
  end
  local row, col = unpack(api.nvim_win_get_position(win))
  local width, height = api.nvim_win_get_width(win), api.nvim_win_get_height(win)
  local x = (pos.screencol - 1 - col) / width
  local y = (pos.screenrow - 1 - row) / height
  local half_w, half_h = math.floor(width / 2), math.floor(height / 2)
  if x < 0.25 then
    return "left", { row = row, col = col, width = half_w, height = height }
  elseif x > 0.75 then
    return "right", { row = row, col = col + width - half_w, width = half_w, height = height }
  elseif y < 0.25 then
    return "top", { row = row, col = col, width = width, height = half_h }
  elseif y > 0.75 then
    return "bottom", { row = row + height - half_h, col = col, width = width, height = half_h }
  end
  return "center", { row = row, col = col, width = width, height = height }
end

local splits = {
  left = "leftabove vsplit",
  right = "rightbelow vsplit",
  top = "leftabove split",
  bottom = "rightbelow split",
}

local function open(what, win, zone)
  api.nvim_set_current_win(win)
  if zone ~= "center" then
    vim.cmd(splits[zone])
  end
  if what.buf then
    if api.nvim_buf_is_valid(what.buf) then
      api.nvim_set_current_buf(what.buf)
    end
  else
    vim.cmd.edit(fn.fnameescape(what.path))
  end
end

-- Called when a tab is pressed. The tab switches on release, unless the
-- press turns into a drag.
function M.press_tab(buf)
  source = { buf = buf }
end

function M.is_dragging()
  return source ~= nil
end

-- Called by the key watcher on a left press, before Neovim handles it.
function M.on_press(pos)
  source, dragged = nil, false
  if pos.winid ~= 0 and api.nvim_win_is_valid(pos.winid) then
    if vim.bo[api.nvim_win_get_buf(pos.winid)].filetype == "NvimTree" then
      source = { tree = true }
    end
  end
end

-- Called by the key watcher on a left drag. Returns true when the drag
-- belongs to a drag and drop, so the key watcher swallows it.
function M.on_drag(pos)
  if not source then
    return false
  end
  if source.tree and not source.path then
    -- Neovim has handled the press by now, so the cursor is on the pressed line.
    local ok, tree = pcall(require, "nvim-tree.api")
    local node = ok and tree.tree.get_node_under_cursor()
    if not node or node.type ~= "file" then
      source = { tree = true, path = false }
      return true
    end
    source.path = node.absolute_path
  end
  if source.path == false then
    return true
  end
  dragged = true
  vim.schedule(function()
    local _, rect = zone_at(pos)
    if rect then
      show_overlay(rect)
    else
      hide_overlay()
    end
    vim.cmd.redraw()
  end)
  return true
end

-- Called by the key watcher on a left release. Returns true when the
-- release ended a drag and drop, so the key watcher swallows it.
function M.on_release(pos)
  local what, moved = source, dragged
  source, dragged = nil, false
  if not what then
    return false
  end
  vim.schedule(hide_overlay)
  local zone = zone_at(pos)
  if moved and zone and what.path ~= false then
    vim.schedule(function()
      open(what, pos.winid, zone)
    end)
    return true
  end
  if what.buf and pos.screenrow == 1 and vim.o.showtabline > 0 then
    -- A plain click on a tab.
    require("normie.tabs").switch(what.buf)
  end
  return moved
end

return M
