local A = {}
local U = require("home.util")

function A.setup(state, opts)
  -- opts = { on_close = function(), on_render = function() }
  vim.api.nvim_clear_autocmds({ group = state.augroup })

  vim.api.nvim_create_autocmd("BufWipeout", {
    group = state.augroup,
    buffer = state.buf,
    callback = function()
      opts.on_close(true) -- wiped
    end,
  })

  vim.api.nvim_create_autocmd("VimResized", {
    group = state.augroup,
    callback = function()
      if state.buf and vim.api.nvim_buf_is_valid(state.buf) and U.win_showing_buf(state.buf) then
        opts.on_render()
      end
    end,
  })

  vim.api.nvim_create_autocmd("BufEnter", {
    group = state.augroup,
    callback = function(ev)
      if not (state.buf and vim.api.nvim_buf_is_valid(state.buf)) then return end
      if ev.buf == state.buf then return end
      opts.on_buf_enter(ev.buf)
    end,
  })
end

return A
