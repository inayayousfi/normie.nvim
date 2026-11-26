-- normie.nvim: use Neovim with the mouse, like a desktop editor.

local config = require("normie.config")

local M = {}

-- Colors are defined with `default`, so a color scheme or the user can
-- override any of them. The bars have no background of their own: only the
-- buttons, the mode label and the current tab do, so they seem to float over
-- the editor and over a see-through terminal.
local colors = {
  NormieBar = { fg = "#a0aabe" },
  NormieButton = { fg = "#e6e9ef", bg = "#1f1f1f" },
  NormieButtonOff = { fg = "#5a5f6a" },
  NormieModeNormie = { fg = "#ff4ead", bg = "#2a0016", bold = true },
  NormieModeNormal = { fg = "#000000", bg = "#ff4ead", bold = true },
  NormieModeInsert = { fg = "#000000", bg = "#7ee0a1", bold = true },
  NormieModeVisual = { fg = "#000000", bg = "#b48cff", bold = true },
  NormieModeReplace = { fg = "#000000", bg = "#ff8a5c", bold = true },
  NormieModeCommand = { fg = "#000000", bg = "#ffd36e", bold = true },
  NormieTab = { fg = "#8a90a0" },
  NormieTabCurrent = { fg = "#ffffff", bg = "#2a0016", bold = true },
  NormieTabClose = { fg = "#ff4ead", bg = "#2a0016" },
  NormieTabFill = {},
  NormieTabNew = { fg = "#ff4ead", bold = true },
  NormieMenuBorder = { fg = "#ff4ead" },
  NormieDropZone = { bg = "#ff4ead" },
  NormieScrollTrack = { bg = "#262626" },
  NormieScrollThumb = { bg = "#d9439a" },
}

local function set_colors()
  for name, spec in pairs(colors) do
    vim.api.nvim_set_hl(0, name, vim.tbl_extend("force", spec, { default = true }))
  end
  -- satellite.nvim draws the scrollbar with these groups when it is used.
  vim.api.nvim_set_hl(0, "SatelliteBar", { link = "NormieScrollThumb" })
  vim.api.nvim_set_hl(0, "SatelliteBackground", { link = "NormieScrollTrack" })
  -- Neovim links PmenuBorder to Pmenu; a color scheme that sets its own keeps it.
  local border = vim.api.nvim_get_hl(0, { name = "PmenuBorder" })
  if next(border) == nil or border.link == "Pmenu" then
    vim.api.nvim_set_hl(0, "PmenuBorder", { link = "NormieMenuBorder" })
  end
end

M.did_setup = false

--- @param opts? table see `:help normie-options`
function M.setup(opts)
  if M.did_setup then
    return
  end
  M.did_setup = true
  opts = config.set(opts)

  vim.o.mouse = "a"
  vim.o.mousemodel = "popup_setpos"
  vim.o.selectmode = "mouse,key" -- dragging or Shift+arrows select; typing replaces
  vim.o.keymodel = "startsel,stopsel"
  -- A border sets the menus apart from the text without a solid background.
  if vim.o.pumborder == "" then
    vim.o.pumborder = "rounded"
  end

  set_colors()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("normie.colors", {}),
    callback = set_colors,
  })

  -- Statusline and tabline clicks call global functions by name.
  local bar, tabs = require("normie.bar"), require("normie.tabs")
  _G.Normie = {
    statusline = bar.render,
    bar_click = bar.click,
    tabline = tabs.render,
    open_tab = tabs.open,
    close_tab = tabs.close,
    new_tab = tabs.new,
  }

  require("normie.mode").setup(opts)
  if opts.bar then
    bar.setup()
  end
  if opts.tabs then
    tabs.setup()
  end
  if opts.bar or opts.tabs then
    vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI", "BufModifiedSet" }, {
      group = vim.api.nvim_create_augroup("normie.redraw", {}),
      callback = function()
        vim.cmd("redrawstatus | redrawtabline")
      end,
    })
  end
  if opts.ui_select then
    vim.ui.select = require("normie.menu").ui_select
  end
  if opts.context_menu then
    require("normie.context").setup()
  end
  if opts.scrollbar then
    require("normie.scrollbar").setup()
  end
  require("normie.input").setup(opts)
  require("normie.integrations").setup(opts)
end

--- Switches between Normie mode and Vim mode.
function M.toggle()
  require("normie.mode").toggle()
end

return M
