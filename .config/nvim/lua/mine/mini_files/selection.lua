local M = {}

local namespace = vim.api.nvim_create_namespace('mine.mini_files.selection')
local selected = {}
local order = {}
local rendered = {}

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
    virt_text = { { '✓ ', 'DiagnosticOk' } },
    virt_text_pos = 'inline',
  })
  rendered[buf_id] = rendered[buf_id] or {}
  table.insert(rendered[buf_id], { path = path, mark_id = mark_id })
end

local function unmark_path(path)
  for buf_id, marks in pairs(rendered) do
    if not vim.api.nvim_buf_is_valid(buf_id) then
      rendered[buf_id] = nil
    else
      local remaining = {}
      for _, mark in ipairs(marks) do
        if mark.path == path then
          pcall(vim.api.nvim_buf_del_extmark, buf_id, namespace, mark.mark_id)
        else
          table.insert(remaining, mark)
        end
      end
      rendered[buf_id] = remaining
    end
  end
  selected[path] = nil
end

local function move_down_one_row()
  local win_id = vim.api.nvim_get_current_win()
  local cursor = vim.api.nvim_win_get_cursor(win_id)
  local line_count = vim.api.nvim_buf_line_count(vim.api.nvim_win_get_buf(win_id))
  if cursor[1] < line_count then
    vim.api.nvim_win_set_cursor(win_id, { cursor[1] + 1, 0 })
  end
end

--- Render selected paths in a mini.files buffer.
function M.render(plugin, buf_id)
  if not vim.api.nvim_buf_is_valid(buf_id) then return end

  vim.api.nvim_buf_clear_namespace(buf_id, namespace, 0, -1)
  rendered[buf_id] = {}

  for old_buf_id in pairs(rendered) do
    if not vim.api.nvim_buf_is_valid(old_buf_id) then rendered[old_buf_id] = nil end
  end

  for row = 0, vim.api.nvim_buf_line_count(buf_id) - 1 do
    local entry = plugin.get_fs_entry(buf_id, row + 1)
    if entry and entry.path then
      local path = normalize(entry.path)
      if selected[path] then mark_path(path, buf_id, row) end
    end
  end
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
    move_down_one_row()
    return
  end

  local buf_id = vim.api.nvim_get_current_buf()
  local row = vim.api.nvim_win_get_cursor(0)[1] - 1
  selected[path] = true
  mark_path(path, buf_id, row)
  order[#order + 1] = path
  move_down_one_row()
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
  for buf_id in pairs(rendered) do
    if vim.api.nvim_buf_is_valid(buf_id) then
      vim.api.nvim_buf_clear_namespace(buf_id, namespace, 0, -1)
    end
  end
  selected = {}
  order = {}
  rendered = {}
end

return M
