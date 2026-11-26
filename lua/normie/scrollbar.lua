-- The scrollbar: a thumb on a track in the last column of each window. A
-- press anywhere on it, or one column left of it, jumps there, and dragging
-- scrolls until the release. satellite.nvim draws it, with its marks for
-- diagnostics, Git changes and search matches, when the configuration has
-- loaded satellite; otherwise normie.nvim draws a plain one. satellite
-- leaves floating windows, such as Mason's, alone, so normie.nvim always
-- draws theirs: without a mouse wheel, the bar is the only way to scroll them.

local api, fn = vim.api, vim.fn
local M = {}

local ns = api.nvim_create_namespace("normie.scrollbar")
local bars = {} -- [window] = { win = float window, buf = its buffer }
local own = {} -- [float window] = true for the bars themselves

local function floating(win)
  return api.nvim_win_get_config(win).relative ~= ""
end

local function satellite()
  return package.loaded["satellite"] ~= nil
end

--- @return integer? height, integer thumb, integer row of the thumb (0-based)
local function geometry(win)
  local height = api.nvim_win_get_height(win)
  local lines = api.nvim_buf_line_count(api.nvim_win_get_buf(win))
  if lines <= height then
    return nil, 0, 0
  end
  local thumb = math.max(1, math.floor(height * height / lines + 0.5))
  local top = fn.getwininfo(win)[1].topline
  local row = math.floor((top - 1) / (lines - height) * (height - thumb) + 0.5)
  return height, thumb, math.min(row, height - thumb)
end

local function hide(win)
  local bar = bars[win]
  if bar then
    pcall(api.nvim_win_close, bar.win, true)
    pcall(api.nvim_buf_delete, bar.buf, { force = true })
    own[bar.win] = nil
    bars[win] = nil
  end
end

-- Files and help in ordinary windows; any floating window the mouse can
-- reach, whatever it shows.
local function wants_bar(win)
  local config = api.nvim_win_get_config(win)
  if config.relative ~= "" then
    return not own[win] and config.focusable ~= false and config.mouse ~= false and not config.hide
  end
  local buftype = vim.bo[api.nvim_win_get_buf(win)].buftype
  return buftype == "" or buftype == "help"
end

local function draw(win)
  local height, thumb, row = geometry(win)
  local width = api.nvim_win_get_width(win)
  if not height or width < 3 or not wants_bar(win) then
    return hide(win)
  end
  local place = { relative = "win", win = win, row = 0, col = width - 1, width = 1, height = height }
  -- A floating window's bar sits just above it.
  local zindex = floating(win) and (api.nvim_win_get_config(win).zindex or 50) + 1 or 40
  local bar = bars[win]
  if bar and api.nvim_win_is_valid(bar.win) then
    api.nvim_win_set_config(bar.win, vim.tbl_extend("force", place, { zindex = zindex }))
  else
    local buf = api.nvim_create_buf(false, true)
    local float = api.nvim_open_win(
      buf,
      false,
      vim.tbl_extend("force", place, {
        focusable = false,
        mouse = false,
        style = "minimal",
        zindex = zindex,
        noautocmd = true,
      })
    )
    vim.wo[float].winhighlight = "Normal:NormieScrollTrack"
    own[float] = true
    bar = { win = float, buf = buf }
    bars[win] = bar
  end
  local blank = {}
  for i = 1, height do
    blank[i] = " "
  end
  api.nvim_buf_set_lines(bar.buf, 0, -1, false, blank)
  api.nvim_buf_clear_namespace(bar.buf, ns, 0, -1)
  for i = row, row + thumb - 1 do
    api.nvim_buf_set_extmark(bar.buf, ns, i, 0, { end_col = 1, hl_group = "NormieScrollThumb" })
  end
end

-- satellite redraws its own bars as windows change; after a drag it is
-- asked to, so its thumb follows at once.
local function refresh(after_drag)
  local with_satellite = satellite()
  if with_satellite and after_drag then
    pcall(function()
      require("satellite.view").refresh_bars()
    end)
  end
  local seen = {}
  for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
    if not own[win] and (floating(win) or not with_satellite) then
      seen[win] = true
      draw(win)
    end
  end
  for win in pairs(bars) do
    if not seen[win] then
      hide(win)
    end
  end
end

-- Whether a window shows a bar the mouse can grab.
local function has_bar(win)
  if own[win] or not geometry(win) then
    return false
  end
  if not floating(win) and satellite() then
    local ok, view = pcall(require, "satellite.view")
    return ok and view.get_props(win) ~= nil
  end
  return bars[win] ~= nil
end

--- @return integer? the window whose bar lies under the mouse position
function M.window_at(pos)
  -- A floating window covers the windows under it, so it is checked first.
  local wins = api.nvim_tabpage_list_wins(0)
  table.sort(wins, function(a, b)
    return (api.nvim_win_get_config(a).zindex or 0) > (api.nvim_win_get_config(b).zindex or 0)
  end)
  for _, win in ipairs(wins) do
    if has_bar(win) then
      local row, col = unpack(api.nvim_win_get_position(win))
      local right = col + api.nvim_win_get_width(win) - 1
      local r, c = pos.screenrow - 1, pos.screencol - 1
      if r >= row and r < row + api.nvim_win_get_height(win) and c >= right - 1 and c <= right then
        return win
      end
    end
  end
end

-- Scrolls so the thumb's center sits on the middle of the pointer's cell,
-- which lets the top and bottom cells reach the first and last line.
function M.scroll_to(win, screenrow)
  local height = api.nvim_win_get_height(win)
  local lines = api.nvim_buf_line_count(api.nvim_win_get_buf(win))
  if lines <= height then
    return
  end
  local thumb = math.max(1, math.floor(height * height / lines + 0.5))
  local offset = screenrow - 0.5 - api.nvim_win_get_position(win)[1] - thumb / 2
  local ratio = math.min(1, math.max(0, offset / math.max(1, height - thumb)))
  local top = 1 + math.floor(ratio * (lines - height) + 0.5)
  -- Neovim scrolls back to the cursor, so the cursor moves into the new view.
  api.nvim_win_call(win, function()
    local view = fn.winsaveview()
    local margin = math.min(vim.wo.scrolloff, math.floor(height / 2))
    local first = top == 1 and 1 or top + margin
    local last = top + height - 1 >= lines and lines or top + height - 1 - margin
    fn.winrestview({ topline = top, lnum = math.min(math.max(view.lnum, first), last) })
  end)
  refresh(true)
  vim.cmd.redraw()
end

-- satellite maps <LeftMouse> in Normal, Visual, Operator-pending and Insert
-- mode to grab its thumb. A mapping on that button ends a Select-mode
-- selection and breaks clicks in popup menus, and normie.nvim handles the
-- clicks, so satellite's mappings are removed. The Normal-mode mapping that
-- stays sends the click unchanged; satellite skips its own when it exists.
local function remove_satellite_mappings()
  if not satellite() then
    return
  end
  for _, m in ipairs({ "v", "o", "i" }) do
    if fn.maparg("<LeftMouse>", m, false, true).callback then
      pcall(vim.keymap.del, m, "<LeftMouse>")
    end
  end
  vim.keymap.set("n", "<LeftMouse>", "<LeftMouse>")
end

function M.setup()
  vim.keymap.set("n", "<LeftMouse>", "<LeftMouse>")
  local group = api.nvim_create_augroup("normie.scrollbar", {})
  local queued = false
  local function queue()
    if not queued then
      queued = true
      vim.schedule(function()
        queued = false
        refresh()
      end)
    end
  end
  api.nvim_create_autocmd({
    "WinScrolled",
    "WinResized",
    "VimResized",
    "BufWinEnter",
    "WinEnter",
    "WinClosed",
    "TabEnter",
    "TextChanged",
    "TextChangedI",
  }, { group = group, callback = queue })
  api.nvim_create_autocmd("VimEnter", { group = group, callback = remove_satellite_mappings })
  if vim.v.vim_did_enter == 1 then
    remove_satellite_mappings()
  end
  queue()
end

return M
