if vim.g.loaded_normie then
  return
end
vim.g.loaded_normie = true

vim.api.nvim_create_user_command("Normie", function()
  require("normie").toggle()
end, { desc = "Switch between Normie mode and Vim mode" })
