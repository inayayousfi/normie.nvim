local M = {}

M.defaults = {
  -- Start in Normie mode: file buffers stay in insert mode, so typing types.
  start_in_normie = true,
  -- Key that switches between Normie mode and Vim mode. false for none.
  toggle_key = "<F2>",
  -- Ctrl+C, Ctrl+X, Ctrl+V, Ctrl+Z, Ctrl+Y, Ctrl+A and Ctrl+S.
  shortcuts = true,
  -- Open files as clickable tabs at the top. Also turns on 'hidden', so
  -- unsaved files stay open in their tab.
  tabs = true,
  -- Drag a tab or an nvim-tree file over a window to open it there or in a
  -- split beside it.
  drag = true,
  -- Clickable bar at the bottom with the mode label and buttons.
  bar = true,
  -- Right-click menu built from what lies under the mouse.
  context_menu = true,
  -- vim.ui.select choices open as a menu at the mouse.
  ui_select = true,
  -- Scrollbar you can press and drag anywhere. Drawn by satellite.nvim when it
  -- is installed, otherwise by normie.nvim.
  scrollbar = true,
  -- Format and save a modified file when leaving it or when Neovim loses focus.
  format_on_leave = false,
  integrations = {
    -- A single click in nvim-tree opens the file under the mouse.
    nvim_tree = true,
    -- A double click in fff.nvim opens the result at its matched line.
    fff = true,
  },
}

M.options = vim.deepcopy(M.defaults)

function M.set(opts)
  M.options = vim.tbl_deep_extend("force", vim.deepcopy(M.defaults), opts or {})
  return M.options
end

return M
