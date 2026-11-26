-- One key watcher (vim.on_key) for the mouse. A watcher, not mappings: in
-- Select mode a mapping on a mouse button ends the selection first, and
-- popup menus read clicks through mappings, so mappings would break both.
-- The watcher swallows a press by returning an empty string.

local bar = require("normie.bar")
local context = require("normie.context")
local drag = require("normie.drag")
local scrollbar = require("normie.scrollbar")

local api, fn = vim.api, vim.fn
local key = vim.keycode
local M = {}

-- The window under the last left press, read by integrations that act on a
-- release and must ignore a release whose press happened elsewhere.
M.press_win = nil

local left_mouse, left_drag, left_release = key("<LeftMouse>"), key("<LeftDrag>"), key("<LeftRelease>")
local right_mouse = key("<RightMouse>")

-- Double, triple and quadruple clicks arrive as their own keys. They count
-- as plain presses, drags and releases here.
local multi = {}
for _, n in ipairs({ "2", "3", "4" }) do
  multi[key("<" .. n .. "-LeftMouse>")] = left_mouse
  multi[key("<" .. n .. "-LeftDrag>")] = left_drag
  multi[key("<" .. n .. "-LeftRelease>")] = left_release
end

-- The typed keys can carry, in front of the mouse key, keys typed earlier
-- that Neovim had not reported yet, such as the "<Cmd>…<CR>" of a menu
-- entry. Only the mouse key at the end counts. A double click is a 6-byte
-- key, a modifier code then the click, so the longer match is tried first.
local function known(k)
  return multi[k] or k == left_mouse or k == left_drag or k == left_release or k == right_mouse
end

local function last_mouse_key(typed)
  local long = typed:sub(-6)
  if #long == 6 and multi[long] then
    return long
  end
  local short = typed:sub(-3)
  -- A modifier code right before it makes it another key, such as Ctrl+click.
  if #typed > 3 and known(short) and typed:sub(-6, -5) ~= "\128\252" then
    return short
  end
  return typed
end

function M.setup(opts)
  local drag_win

  vim.on_key(function(_, typed)
    typed = last_mouse_key(typed)
    typed = multi[typed] or typed

    if typed == left_mouse then
      local pos = fn.getmousepos()
      M.press_win = pos.winid
      if opts.drag then
        drag.on_press(pos)
      end
    elseif typed == left_drag then
      if drag.on_drag(fn.getmousepos()) then
        return ""
      end
    elseif typed == left_release then
      bar.on_release()
      if drag.on_release(fn.getmousepos()) then
        return ""
      end
    elseif typed == right_mouse and opts.context_menu then
      return context.on_right_mouse() and "" or nil
    end

    if not opts.scrollbar then
      return
    end
    if typed == left_mouse then
      drag_win = fn.pumvisible() == 0 and scrollbar.window_at(fn.getmousepos()) or nil
    elseif typed ~= left_drag and typed ~= left_release then
      return
    end
    if not drag_win then
      return
    end
    local win, row = drag_win, fn.getmousepos().screenrow
    if typed == left_release then
      drag_win = nil
    end
    vim.schedule(function()
      if api.nvim_win_is_valid(win) then
        scrollbar.scroll_to(win, row)
      end
    end)
    return ""
  end, api.nvim_create_namespace("normie.input"))
end

return M
