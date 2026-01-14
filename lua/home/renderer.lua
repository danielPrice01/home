local R = {}
local U = require("home.util")

local function action_lines(window_width)
  local actions = {
    { icon = "󰋚", text = "Restore Most Recent Session", key = "s" },
    { icon = "󰘍", text = "Open Session Picker",         key = "S" },
  }

  local left_texts, max_left_w = {}, 0
  for _, a in ipairs(actions) do
    local left = string.format("%s  %s", a.icon, a.text)
    left_texts[#left_texts + 1] = { left = left, key = a.key }
    max_left_w = math.max(max_left_w, U.dw(left))
  end

  local key_block_w = U.dw("  [x]")
  local block_w = max_left_w + key_block_w
  local left_pad = math.max(math.floor((window_width - block_w) / 2), 0)
  local prefix = U.spaces(left_pad)

  local out = { "" }
  local key_rows = {}

  for _, item in ipairs(left_texts) do
    local pad = max_left_w - U.dw(item.left)
    out[#out + 1] = prefix .. item.left .. U.spaces(pad) .. "  [" .. item.key .. "]"
    key_rows[#key_rows + 1] = #out - 1 -- relative row inside out (0-based)
  end

  return out, key_rows
end

function R.render(state)
  if not (state.buf and vim.api.nvim_buf_is_valid(state.buf)) then
    return
  end

  local win = U.win_showing_buf(state.buf)
  if not win then return end

  local h = vim.api.nvim_win_get_height(win)
  local w = vim.api.nvim_win_get_width(win)

  local header = {
    U.right(os.date("%B %d, %Y"), w),
    U.right(os.date("%H:%M:%S"), w),
  }

  local logo = state.logos[state.logo_index]
  local centered_logo = U.center_lines(logo, w)

  local v = vim.version()
  local version = string.format("Neovim v%d.%d.%d", v.major, v.minor, v.patch)
  local body = { U.center(version, w) }

  local action_block, key_rows = action_lines(w)

  local remaining = math.max(h - #header, 0)
  local block_h = #centered_logo + #body + #action_block
  local pad_between = math.max(math.floor((remaining - block_h) / 2), 0)

  local lines = {}
  vim.list_extend(lines, header)
  for _ = 1, pad_between do lines[#lines + 1] = "" end
  vim.list_extend(lines, centered_logo)
  vim.list_extend(lines, body)

  local action_start_row0 = #lines
  vim.list_extend(lines, action_block)
  while #lines < h do lines[#lines + 1] = "" end

  vim.bo[state.buf].modifiable = true
  vim.api.nvim_buf_set_lines(state.buf, 0, -1, false, lines)
  vim.bo[state.buf].modifiable = false

  -- highlight keys
  vim.api.nvim_buf_clear_namespace(state.buf, state.hl_ns, 0, -1)
  for _, rel_row0 in ipairs(key_rows) do
    local row0 = action_start_row0 + rel_row0
    local line = vim.api.nvim_buf_get_lines(state.buf, row0, row0 + 1, false)[1] or ""
    local lb = line:find("%[")
    if lb then
      local key_col0 = lb
      vim.api.nvim_buf_add_highlight(state.buf, state.hl_ns, "HomeLoadingKey", row0, key_col0, key_col0 + 1)
    end
  end
end

return R
