local M = {}

function M.setup()
  local dashboard = require("home.dashboard")
  local session = require("home.session")

  -- Command
  pcall(vim.api.nvim_del_user_command, "LoadingScreen")
  vim.api.nvim_create_user_command("LoadingScreen", function()
    dashboard.open()
  end, {})

  -- Startup: open only when no args
  local group = vim.api.nvim_create_augroup("HomeStartup", { clear = true })
  vim.api.nvim_create_autocmd("VimEnter", {
    group = group,
    callback = function()
      if vim.fn.argc() > 0 then return end
      if vim.fn.exists("g:started_with_stdin") == 1 and vim.g.started_with_stdin then return end
      dashboard.open()
    end,
  })

  -- Save MRU session on exit
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = group,
    callback = function()
      session.save_mru()
    end,
  })
end

return M
