-- Normie mode: file buffers go back to insert mode whenever they land in
-- normal mode, so typing always types. Vim mode turns this off. Read-only
-- buffers, such as file trees, always leave insert mode, because their
-- clicks are normal-mode mappings.

local actions = require("normie.actions")

local api = vim.api
local M = {}

M.vim_mode = false

local function settle()
  vim.schedule(function()
    local mode = api.nvim_get_mode().mode
    if not vim.bo.modifiable and mode == "i" then
      vim.cmd.stopinsert()
    elseif not M.vim_mode and mode == "n" and actions.is_file_buffer() then
      vim.cmd.startinsert()
    end
  end)
end

M.settle = settle

function M.toggle()
  M.vim_mode = not M.vim_mode
  if M.vim_mode then
    vim.cmd.stopinsert()
  else
    settle()
  end
  vim.cmd.redrawstatus()
end

-- In Normie mode a selection is a Select-mode one, so typing replaces it.
function M.select_all()
  api.nvim_feedkeys(vim.keycode("<C-\\><C-n>gg0vG$" .. (M.vim_mode and "" or "<C-g>")), "n", false)
end

function M.setup(opts)
  M.vim_mode = not opts.start_in_normie
  local group = api.nvim_create_augroup("normie.mode", {})

  api.nvim_create_autocmd("ModeChanged", {
    group = group,
    callback = function()
      if vim.v.event.new_mode == "n" then
        settle()
      end
      vim.cmd.redrawstatus()
    end,
  })
  api.nvim_create_autocmd({ "BufEnter", "WinEnter", "VimEnter" }, { group = group, callback = settle })
  if vim.v.vim_did_enter == 1 then
    settle()
  end

  local map = vim.keymap.set
  if opts.toggle_key then
    map({ "n", "i", "v" }, opts.toggle_key, M.toggle, { desc = "Normie: switch Normie and Vim mode" })
  end

  -- Escape only closes the completion menu in Normie mode. Popup menus read
  -- keys through mappings, so Escape passes through to close them.
  map("i", "<Esc>", function()
    if M.vim_mode or vim.fn.pumvisible() == 1 then
      return "<Esc>"
    end
    actions.hide_completion()
    return ""
  end, { expr = true, desc = "Normie: close the completion menu" })

  if opts.shortcuts then
    map("i", "<C-z>", "<Cmd>undo<CR>", { desc = "Undo" })
    map("i", "<C-y>", "<Cmd>redo<CR>", { desc = "Redo" })
    map("i", "<C-s>", "<Cmd>update<CR>", { desc = "Save" })
    map("i", "<C-a>", M.select_all, { desc = "Select all" })
    map("i", "<C-v>", "<C-r><C-o>+", { desc = "Paste" })
    map("v", "<C-c>", '"+y', { desc = "Copy" })
    map("v", "<C-x>", '"+d', { desc = "Cut" })
    map("v", "<C-v>", '"+P', { desc = "Paste" })
    map("v", "<BS>", '"_d', { desc = "Delete" })
    map("v", "<Del>", '"_d', { desc = "Delete" })
  end

  if opts.format_on_leave then
    api.nvim_create_autocmd({ "BufLeave", "FocusLost" }, {
      group = group,
      callback = function(ev)
        if vim.bo[ev.buf].buftype == "" and vim.bo[ev.buf].modified then
          if actions.can_format(ev.buf) then
            actions.format(ev.buf)
          end
          api.nvim_buf_call(ev.buf, function()
            vim.cmd("silent! update")
          end)
        end
      end,
    })
  end
end

return M
