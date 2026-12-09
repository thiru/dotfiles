local M = {}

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
