local M = {}

local namespace = vim.api.nvim_create_namespace('mine.mini_files.selection')
local selected = {}
local order = {}

local function normalize(path)
  return vim.fs.normalize(path)
end

local function remove_path(path)
  for i, selected_path in ipairs(order) do
    if selected_path == path then
      table.remove(order, i)
      return
    end
  end
end

local function mark_path(path, buf_id, row)
  local mark_id = vim.api.nvim_buf_set_extmark(buf_id, namespace, row, 0, {
    virt_text = { { '  ✓ selected', 'DiagnosticOk' } },
    virt_text_pos = 'eol',
  })
  selected[path] = { buf_id = buf_id, mark_id = mark_id }
end

local function unmark_path(path)
  local mark = selected[path]
  if mark and vim.api.nvim_buf_is_valid(mark.buf_id) then
    pcall(vim.api.nvim_buf_del_extmark, mark.buf_id, namespace, mark.mark_id)
  end
  selected[path] = nil
end

local function move_to_next_entry(plugin)
  local win_id = vim.api.nvim_get_current_win()
  local cursor = vim.api.nvim_win_get_cursor(win_id)
  local line_count = vim.api.nvim_buf_line_count(vim.api.nvim_win_get_buf(win_id))

  for offset = 1, line_count - 1 do
    local row = ((cursor[1] - 1 + offset) % line_count) + 1
    vim.api.nvim_win_set_cursor(win_id, { row, 0 })
    local entry = plugin.get_fs_entry()
    if entry and not selected[normalize(entry.path)] then return end
  end

  vim.api.nvim_win_set_cursor(win_id, cursor)
end

function M.toggle(plugin)
  local entry = plugin.get_fs_entry()
  if not entry then
    vim.notify('No filesystem entry under cursor', vim.log.levels.WARN)
    return
  end

  local path = normalize(entry.path)
  if selected[path] then
    unmark_path(path)
    remove_path(path)
    move_to_next_entry(plugin)
    return
  end

  local buf_id = vim.api.nvim_get_current_buf()
  local row = vim.api.nvim_win_get_cursor(0)[1] - 1
  mark_path(path, buf_id, row)
  order[#order + 1] = path
  move_to_next_entry(plugin)
end

--- Return explicitly toggled paths, in the order they were selected.
function M.get_selected_paths()
  return vim.deepcopy(order)
end

--- Remove selections for paths that no longer exist.
function M.prune()
  for path in pairs(selected) do
    if not vim.uv.fs_lstat(path) then
      unmark_path(path)
      remove_path(path)
    end
  end
end

--- Return toggled paths, or the cursor path when nothing is toggled.
function M.get_paths(plugin)
  if #order > 0 then return M.get_selected_paths() end

  local entry = plugin.get_fs_entry()
  if not entry then return {} end
  return { normalize(entry.path) }
end

function M.clear()
  for path in pairs(selected) do
    unmark_path(path)
  end
  order = {}
end

return M
