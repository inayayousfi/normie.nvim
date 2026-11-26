-- What the buttons and menus do, using whichever supporting plugin is
-- installed and falling back to Neovim's own features.

local M = {}

local found = {} -- [name] = module
local missing_until = {} -- [name] = time before which a missing module is not looked up again

-- The bar asks on every redraw, so a found module is kept and a missing one
-- is looked up again at most every two seconds, in case a plugin manager
-- loads it later.
local function module(name)
  if found[name] then
    return found[name]
  end
  local now = vim.uv.now()
  if (missing_until[name] or 0) > now then
    return nil
  end
  local ok, mod = pcall(require, name)
  if ok then
    found[name] = mod
    return mod
  end
  missing_until[name] = now + 2000
end

M.module = module

function M.has_lsp(buf)
  return vim.lsp.get_clients({ bufnr = buf or 0 })[1] ~= nil
end

local function is_file_buffer(buf)
  return vim.bo[buf or 0].buftype == "" and vim.bo[buf or 0].modifiable
end

M.is_file_buffer = is_file_buffer

function M.can_format(buf)
  buf = buf or vim.api.nvim_get_current_buf()
  if not is_file_buffer(buf) then
    return false
  end
  return module("conform") ~= nil or vim.lsp.get_clients({ bufnr = buf, method = "textDocument/formatting" })[1] ~= nil
end

function M.format(buf)
  buf = buf or vim.api.nvim_get_current_buf()
  local conform = module("conform")
  if conform then
    conform.format({ bufnr = buf, lsp_format = "fallback" })
  elseif M.can_format(buf) then
    vim.lsp.buf.format({ bufnr = buf })
  end
end

function M.can_files()
  return module("nvim-tree.api") ~= nil or vim.fn.exists(":Lexplore") == 2
end

function M.files()
  local tree = module("nvim-tree.api")
  if tree then
    tree.tree.toggle()
  elseif vim.fn.exists(":Lexplore") == 2 then
    vim.cmd("Lexplore")
  end
end

local searches = {
  {
    "fff",
    function(mod)
      mod.live_grep()
    end,
  },
  {
    "telescope.builtin",
    function(mod)
      mod.live_grep()
    end,
  },
  {
    "fzf-lua",
    function(mod)
      mod.live_grep()
    end,
  },
  {
    "snacks",
    function(mod)
      mod.picker.grep()
    end,
  },
}

local function search_tool()
  for _, entry in ipairs(searches) do
    local mod = module(entry[1])
    if mod then
      return mod, entry[2]
    end
  end
end

function M.can_search()
  return search_tool() ~= nil
end

function M.search()
  local mod, run = search_tool()
  if mod then
    run(mod)
  end
end

function M.can_fix()
  return M.has_lsp()
end

function M.fix()
  vim.lsp.buf.code_action()
end

function M.can_undo()
  return vim.fn.undotree().seq_cur > 0
end

function M.can_redo()
  local tree = vim.fn.undotree()
  return tree.seq_cur < tree.seq_last
end

-- Whether auto-save.nvim saves on its own: true or false, or nil when it is
-- not installed. It keeps its state private, so this reads whether its
-- autocommands exist.
function M.autosave_running()
  if not module("auto-save") then
    return nil
  end
  local ok, cmds = pcall(vim.api.nvim_get_autocmds, { group = "AutoSave" })
  return ok and #cmds > 0
end

function M.toggle_autosave()
  local autosave = module("auto-save")
  if autosave then
    autosave.toggle()
  end
end

-- Closes the completion menu of blink.cmp when it is installed.
function M.hide_completion()
  local blink = module("blink.cmp")
  if blink and blink.is_visible and blink.is_visible() then
    blink.hide()
    return true
  end
  return false
end

return M
