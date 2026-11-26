-- Mouse behavior inside other plugins' windows.

local api = vim.api
local M = {}

-- nvim-tree: a single click opens the file or folder under the mouse. The
-- release opens it, and only when the press happened in the tree too.
local function nvim_tree(buf)
  vim.keymap.set("n", "<LeftRelease>", function()
    local ok, tree = pcall(require, "nvim-tree.api")
    if ok and require("normie.input").press_win == api.nvim_get_current_win() and tree.tree.get_node_under_cursor() then
      tree.node.open.edit()
    end
  end, { buffer = buf, nowait = true, desc = "Normie: open the item under the mouse" })
end

-- fff.nvim: its own double click opens the file but loses the matched line,
-- so a double click selects like a single click, then presses Enter.
local function fff(buf)
  vim.keymap.set({ "n", "i" }, "<2-LeftMouse>", function()
    vim.schedule(function()
      api.nvim_feedkeys(vim.keycode("<CR>"), "m", false)
    end)
    return "<LeftMouse>"
  end, { buffer = buf, expr = true, remap = true, desc = "Normie: open the result under the mouse" })
end

function M.setup(opts)
  local group = api.nvim_create_augroup("normie.integrations", {})
  local by_filetype = {}
  if opts.integrations.nvim_tree then
    by_filetype.NvimTree = nvim_tree
  end
  if opts.integrations.fff then
    by_filetype.fff_input = fff
    by_filetype.fff_list = fff
  end
  api.nvim_create_autocmd("FileType", {
    group = group,
    pattern = vim.tbl_keys(by_filetype),
    callback = function(ev)
      -- Plugins map their keys after setting the filetype, so these mappings
      -- wait until that is done.
      vim.schedule(function()
        if api.nvim_buf_is_valid(ev.buf) then
          by_filetype[ev.match](ev.buf)
        end
      end)
    end,
  })
end

return M
