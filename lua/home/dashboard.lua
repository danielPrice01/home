local session = require("home.session")
local picker = require("home.picker")
local renderer = require("home.renderer")
local autocmds = require("home.autocmds")
local U = require("home.util")

local M = {}

local state = {
  buf = nil,
  win = nil,
  saved_wo = nil,
  timer = nil,
  tick = 0,
  logos = nil,
  logo_index = 1,
  augroup = vim.api.nvim_create_augroup("LoadingScreenLocal", { clear = true }),
  hl_ns = vim.api.nvim_create_namespace("HomeLoadingScreen"),
}

vim.api.nvim_set_hl(0, "HomeLoadingKey", { fg = "Red", bold = true })

local function stop_timer()
  if state.timer then
    vim.fn.timer_stop(state.timer)
    state.timer = nil
  end
end

local function get_wo(win)
  return {
    number = vim.api.nvim_get_option_value("number", { win = win }),
    relativenumber = vim.api.nvim_get_option_value("relativenumber", { win = win }),
    signcolumn = vim.api.nvim_get_option_value("signcolumn", { win = win }),
    foldcolumn = vim.api.nvim_get_option_value("foldcolumn", { win = win }),
    cursorline = vim.api.nvim_get_option_value("cursorline", { win = win }),
    fillchars = vim.api.nvim_get_option_value("fillchars", { win = win }),
  }
end

local function set_wo(win, opts)
  for k, v in pairs(opts) do
    vim.api.nvim_set_option_value(k, v, { win = win })
  end
end

local function apply_loading_win(win)
  set_wo(win, {
    number = false,
    relativenumber = false,
    signcolumn = "no",
    foldcolumn = "0",
    cursorline = false,
    fillchars = "eob: ",
  })
end

function M.close(wiped)
  stop_timer()

  if state.win and vim.api.nvim_win_is_valid(state.win) and state.saved_wo then
    set_wo(state.win, state.saved_wo)
  end

  if not wiped and state.buf and vim.api.nvim_buf_is_valid(state.buf) then
    pcall(vim.cmd, "bwipeout! " .. state.buf)
  end

  state.buf = nil
  state.win = nil
  state.saved_wo = nil
end

local function load_session(i)
  M.close(false)
  vim.schedule(function()
    session.load(i)
  end)
end

local function start_timer()
  stop_timer()
  state.tick = 0
  state.timer = vim.fn.timer_start(1000, function()
    state.tick = state.tick + 1
    if state.tick % 4 == 0 then
      state.logo_index = (state.logo_index % #state.logos) + 1
    end
    vim.schedule(function() renderer.render(state) end)
  end, { ["repeat"] = -1 })
end

local function is_real_edit_buffer(buf)
  if not (buf and vim.api.nvim_buf_is_valid(buf)) then return false end
  if vim.bo[buf].buftype ~= "" then return false end
  if not vim.bo[buf].buflisted then return false end
  if vim.api.nvim_buf_get_name(buf) == "" then return false end
  return true
end

function M.open()
  if state.buf and vim.api.nvim_buf_is_valid(state.buf) then
    renderer.render(state)
    start_timer()
    return
  end

  local logo1 = {
    "",
    "",
    "███╗   ██╗██╗   ██╗██╗███╗   ███╗",
    "████╗  ██║██║   ██║██║████╗ ████║",
    "██╔██╗ ██║██║   ██║██║██╔████╔██║",
    "██║╚██╗██║╚██╗ ██╔╝██║██║╚██╔╝██║",
    "██║ ╚████║ ╚████╔╝ ██║██║ ╚═╝ ██║",
    "╚═╝  ╚═══╝  ╚═══╝  ╚═╝╚═╝     ╚═╝",
    "",
  }

  local logo2 = {
    " ██████   █████              ███                 ",
    "▒▒██████ ▒▒███              ▒▒▒                  ",
    " ▒███▒███ ▒███  █████ █████ ████  █████████████  ",
    " ▒███▒▒███▒███ ▒▒███ ▒▒███ ▒▒███ ▒▒███▒▒███▒▒███ ",
    " ▒███ ▒▒██████  ▒███  ▒███  ▒███  ▒███ ▒███ ▒███ ",
    " ▒███  ▒▒█████  ▒▒███ ███   ▒███  ▒███ ▒███ ▒███ ",
    " █████  ▒▒█████  ▒▒█████    █████ █████▒███ █████",
    "▒▒▒▒▒    ▒▒▒▒▒    ▒▒▒▒▒    ▒▒▒▒▒ ▒▒▒▒▒ ▒▒▒ ▒▒▒▒▒ ",
    "",
  }

  state.logos = { logo1, logo2 }
  math.randomseed(os.time())
  state.logo_index = math.random(#state.logos)

  local buf = vim.api.nvim_create_buf(false, true)
  state.buf = buf

  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.bo[buf].modifiable = false

  vim.api.nvim_set_current_buf(buf)

  local win = vim.api.nvim_get_current_win()
  state.win = win
  state.saved_wo = get_wo(win)
  apply_loading_win(win)

  -- keymaps
  vim.keymap.set("n", "s", function() load_session(0) end, { buffer = buf, silent = true })
  vim.keymap.set("n", "S", function()
    picker.open({
      session = session,
      width_ratio = 0.45,
      on_load = load_session,
    })
  end, { buffer = buf, silent = true })

  for i = 0, (session.MAX or 8) - 1 do
    vim.keymap.set("n", tostring(i), function() load_session(i) end, { buffer = buf, silent = true })
  end

  vim.keymap.set("n", "q", function() M.close(false) end, { buffer = buf, silent = true })
  vim.keymap.set("n", "<Esc>", function() M.close(false) end, { buffer = buf, silent = true })

  autocmds.setup(state, {
    on_close = function(wiped) M.close(wiped) end,
    on_render = function() renderer.render(state) end,
    on_buf_enter = function(buf_entered)
      if is_real_edit_buffer(buf_entered) then
        M.close(false)
      end
    end,
  })

  renderer.render(state)
  start_timer()
end

return M
