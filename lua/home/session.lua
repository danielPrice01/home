local S = {}

S.MAX = 8
S.DIR = vim.fn.stdpath("config") .. "/sessions"

local function ensure_dir()
  if vim.fn.isdirectory(S.DIR) == 0 then
    vim.fn.mkdir(S.DIR, "p")
  end
end

local function sp(i) return string.format("%s/%d.vim", S.DIR, i) end
local function mp(i) return string.format("%s/%d.json", S.DIR, i) end

local function write_file(path, s)
  local f = assert(io.open(path, "w"))
  f:write(s)
  f:close()
end

local function read_file(path)
  local f = io.open(path, "r")
  if not f then return nil end
  local s = f:read("*a")
  f:close()
  return s
end

local function normalise_path(p)
  if not p or p == "" then return "" end

  p = vim.fn.fnamemodify(p, ":p")

  local rp = vim.loop.fs_realpath(p)
  if rp then p = rp end

  p = p:gsub("/+$", "")
  return p
end

local function project_name_from_cwd(cwd)
  return vim.fn.fnamemodify(cwd, ":t")
end

-- Public: read metadata for slot i (or nil if missing/invalid)
function S.read_meta(i)
  local s = read_file(mp(i))
  if not s then return nil end
  local ok, meta = pcall(vim.json.decode, s)
  if not ok or type(meta) ~= "table" then
    return nil
  end
  return meta
end

local function find_session_index_by_cwd(cwd)
  cwd = normalise_path(cwd)

  for i = 0, S.MAX - 1 do
    local meta = S.read_meta(i)
    if meta and normalise_path(meta.cwd) == cwd then
      return i
    end
  end

  return nil
end

local function shift_range_up(last)
  for i = last, 0, -1 do
    local src_v, dst_v = sp(i), sp(i + 1)
    if vim.loop.fs_stat(src_v) then
      if vim.loop.fs_stat(dst_v) then os.remove(dst_v) end
      os.rename(src_v, dst_v)
    end

    local src_j, dst_j = mp(i), mp(i + 1)
    if vim.loop.fs_stat(src_j) then
      if vim.loop.fs_stat(dst_j) then os.remove(dst_j) end
      os.rename(src_j, dst_j)
    end
  end
end

function S.save_mru()
  ensure_dir()

  local cwd = normalise_path(vim.fn.getcwd())
  local existing = find_session_index_by_cwd(cwd)

  if existing ~= nil then
    pcall(os.remove, sp(existing))
    pcall(os.remove, mp(existing))

    if existing > 0 then
      shift_range_up(existing - 1)
    end
  else
    shift_range_up(S.MAX - 2)
  end

  local meta = {
    cwd = cwd,
    name = project_name_from_cwd(cwd),
    saved_at = os.time(),
  }
  write_file(mp(0), vim.json.encode(meta))

  local old = vim.o.sessionoptions
  vim.o.sessionoptions = "buffers,curdir,folds,help,tabpages,winsize,winpos"
  vim.cmd("silent! mksession! " .. vim.fn.fnameescape(sp(0)))
  vim.o.sessionoptions = old
end

function S.load(i)
  local path = sp(i)
  if vim.loop.fs_stat(path) then
    vim.cmd("silent! source " .. vim.fn.fnameescape(path))
    return true
  end
  return false
end

function S.label(i)
  local meta = S.read_meta(i)
  if not meta then
    return string.format("%d-(empty)", i)
  end
  return string.format("%d-%s", i, meta.name or "session")
end

-- Public: list all session slots in a structured way
function S.list()
  local out = {}
  for i = 0, S.MAX - 1 do
    local meta = S.read_meta(i)
    out[#out + 1] = {
      idx = i,
      name = meta and meta.name or "(empty)",
      cwd = meta and meta.cwd or "",
      saved_at = meta and meta.saved_at or nil,
      exists = meta ~= nil,
    }
  end
  return out
end

return S
