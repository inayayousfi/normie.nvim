-- Popup menus at the mouse, used by the Menu button, the right-click menu
-- and vim.ui.select.

local M = {}

local pending = {}

local function label(text)
  return (tostring(text):gsub("[\n\r]", " "):gsub("&", "&&"):gsub("([%s%.\\|])", "\\%1"))
end

-- Entries are defined per mode with the same command, because a selection
-- made while typing runs the Insert-mode entry, and :anoremenu would end the
-- selection (<C-C>) before running it. Separators are left out: Neovim draws
-- them even when disabled, and a disabled one shifts which entry a click runs.
--- @param items {label: string, run: function}[] entries; nil or false ones are skipped
function M.open(items)
  local given = items
  items = {}
  for i = 1, table.maxn(given) do
    if given[i] then
      items[#items + 1] = given[i]
    end
  end
  pending = items
  pcall(vim.cmd, "aunmenu ]NormiePick")
  for i, item in ipairs(items) do
    for _, mode in ipairs({ "n", "i", "v" }) do
      vim.cmd(
        ("%snoremenu 1.%d ]NormiePick.%s <Cmd>lua require('normie.menu').pick(%d)<CR>"):format(
          mode,
          i,
          label(item.label),
          i
        )
      )
    end
  end
  vim.cmd("popup! ]NormiePick")
end

function M.pick(i)
  local item = pending[i]
  pending = {}
  if item then
    vim.schedule(item.run)
  end
end

function M.ui_select(choices, opts, on_choice)
  opts = opts or {}
  local format_item = opts.format_item or tostring
  local items = {}
  for i, choice in ipairs(choices) do
    items[i] = {
      label = format_item(choice),
      run = function()
        on_choice(choice, i)
      end,
    }
  end
  if #items == 0 then
    on_choice(nil, nil)
    return
  end
  M.open(items)
end

return M
