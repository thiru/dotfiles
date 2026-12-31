local M = {}

function M.setup(plugin)
  -- Center mini.files as a group of floating columns.
  vim.api.nvim_create_autocmd('User', {
    pattern = 'MiniFilesWindowUpdate',
    callback = function()
      local state = plugin.get_explorer_state()
      if not state or #state.windows == 0 then return end

      local windows = {}
      local min_col, max_col = math.huge, -math.huge
      for _, window in ipairs(state.windows) do
        local config = vim.api.nvim_win_get_config(window.win_id)
        min_col = math.min(min_col, config.col)
        max_col = math.max(max_col, config.col + config.width + 2)
        table.insert(windows, { win_id = window.win_id, config = config })
      end

      local col = math.floor((vim.o.columns - (max_col - min_col)) / 2)
      local height = math.floor(0.7 * vim.o.lines)
      local row = math.floor((vim.o.lines - height) / 2)

      for _, window in ipairs(windows) do
        window.config.col = window.config.col + col - min_col
        window.config.row = row
        window.config.height = height
        vim.api.nvim_win_set_config(window.win_id, window.config)
      end
    end,
  })
end

function M.new(plugin)
  local show_dotfiles = true

  local function filter_show_all()
    return true
  end

  local function filter_hide_dotfiles(fs_entry)
    return not vim.startswith(fs_entry.name, '.')
  end

  local function refresh()
    plugin.refresh({
      content = {
        filter = show_dotfiles and filter_show_all or filter_hide_dotfiles,
      },
    })
  end

  local function toggle_dotfiles()
    show_dotfiles = not show_dotfiles
    local new_filter = show_dotfiles and filter_show_all or filter_hide_dotfiles
    plugin.refresh({ content = { filter = new_filter } })
  end

  return {
    refresh = refresh,
    toggle_dotfiles = toggle_dotfiles,
  }
end

return M
