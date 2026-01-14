local P = {}
local U = require("home.util")

local function fmt_saved_at(ts)
  if not ts then return "" end
  return os.date("%Y-%m-%d %H:%M", ts)
end

function P.open(opts)
  -- opts = { session = session_module, on_load = function(i) ..., width_ratio = 0.45 }
  local session = assert(opts.session, "picker.open: opts.session is required")
  local on_load = assert(opts.on_load, "picker.open: opts.on_load is required")
  local max = session.MAX or 8

  -- Prefer session.list() if available (new session.lua), else fall back to read_meta(i)
  local rows = {}
  if type(session.list) == "function" then
    local list = session.list()
    for i = 0, max - 1 do
      local r = list[i + 1] -- list is 1-indexed
      rows[#rows + 1] = {
        idx = i,
        name = (r and r.name) or "(empty)",
        ts = r and r.saved_at or nil,
      }
    end
  else
    for i = 0, max - 1 do
      local meta = (type(session.read_meta) == "function") and session.read_meta(i) or nil
      rows[#rows + 1] = {
        idx = i,
        name = (meta and meta.name) or "(empty)",
        ts = meta and meta.saved_at or nil,
      }
    end
  end

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.bo[buf].modifiable = true

  local columns = vim.o.columns
  local lines = vim.o.lines
  local win_w = math.max(50, math.floor(columns * (opts.width_ratio or 0.45)))
  local win_h = math.max(8, math.min(#rows + 4, math.floor(lines * 0.6)))
  local row = math.floor((lines - win_h) / 2)
  local col = math.floor((columns - win_w) / 2)

  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    row = row,
    col = col,
    width = win_w,
    height = win_h,
    border = "rounded",
    style = "minimal",
  })

  local function pad_right(s, w)
    local dw = U.dw(s)
    if dw >= w then return s end
    return s .. string.rep(" ", w - dw)
  end

  local function pad_left(s, w)
    local dw = U.dw(s)
    if dw >= w then return s end
    return string.rep(" ", w - dw) .. s
  end

  local idx_w = 2
  local time_w = U.dw("YYYY-MM-DD HH:MM")
  local gap = 2
  local name_w = math.max(10, win_w - idx_w - time_w - (gap * 2))

  local header =
    pad_right("ID", idx_w) .. string.rep(" ", gap) ..
    pad_right("Session", name_w) .. string.rep(" ", gap) ..
    pad_left("Last edited", time_w)

  local sep = string.rep("─", win_w)

  local out = { header, sep }
  for _, r in ipairs(rows) do
    local name = r.name
    while U.dw(name) > name_w do
      name = name:sub(1, #name - 1)
    end
    local t = fmt_saved_at(r.ts)

    out[#out + 1] =
      pad_right(tostring(r.idx), idx_w) .. string.rep(" ", gap) ..
      pad_right(name, name_w) .. string.rep(" ", gap) ..
      pad_left(t, time_w)
  end

  vim.api.nvim_buf_set_lines(buf, 0, -1, false, out)
  vim.bo[buf].modifiable = false

  local function close_picker()
    if win and vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_close(win, true)
    end
  end

  local function load_from_cursor()
    local lnum = vim.api.nvim_win_get_cursor(win)[1]
    if lnum <= 2 then return end
    local idx = lnum - 3
    if idx < 0 or idx >= max then return end
    close_picker()
    on_load(idx)
  end

  vim.keymap.set("n", "q", close_picker, { buffer = buf, silent = true })
  vim.keymap.set("n", "<Esc>", close_picker, { buffer = buf, silent = true })
  vim.keymap.set("n", "<CR>", load_from_cursor, { buffer = buf, silent = true })

  for i = 0, max - 1 do
    vim.keymap.set("n", tostring(i), function()
      close_picker()
      on_load(i)
    end, { buffer = buf, silent = true })
  end
end

return P
