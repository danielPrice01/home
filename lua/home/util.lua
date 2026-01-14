local U = {}

function U.win_showing_buf(buf)
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.api.nvim_win_get_buf(win) == buf then
      return win
    end
  end
  return nil
end

function U.dw(s) return vim.fn.strdisplaywidth(s) end
function U.spaces(n) return string.rep(" ", math.max(n or 0, 0)) end

function U.center(text, width)
  local left = math.floor((width - U.dw(text)) / 2)
  return U.spaces(left) .. text
end

function U.right(text, width)
  return U.spaces(width - U.dw(text)) .. text
end

function U.center_lines(lines, width)
  local out = {}
  for _, line in ipairs(lines) do
    if line == "" then
      table.insert(out, "")
    else
      table.insert(out, U.center(line, width))
    end
  end
  return out
end

return U
