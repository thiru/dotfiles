local M = {}

function M.setup(plugin)
  local view_module = require('mine.mini_files.view')
  view_module.setup(plugin)
  local view = view_module.new(plugin)
  local actions = require('mine.mini_files.actions')
  local selection = require('mine.mini_files.selection')

  local function change_directory()
    local state = plugin.get_explorer_state()
    local base_path = state and state.branch[state.depth_focus]
    if not base_path then
      vim.notify('Could not determine mini.files directory', vim.log.levels.WARN)
      return
    end

    require('tabnv').actions.change_directory({
      label = vim.fn.fnamemodify(base_path, ':~'),
      path = base_path,
    }, function(path)
      -- Let tabnv's vim.ui.select picker close before reopening mini.files.
      vim.schedule(function() plugin.open(path) end)
    end)
  end

  local function bind_action(action, needs_refresh)
    return function()
      if needs_refresh then
        action(plugin, view.refresh)
      else
        action(plugin)
      end
    end
  end

  vim.api.nvim_create_autocmd('User', {
    pattern = 'MiniFilesBufferUpdate',
    callback = function(args)
      selection.prune()
      selection.render(plugin, args.data.buf_id)
    end,
  })

  vim.api.nvim_create_autocmd('User', {
    pattern = 'MiniFilesBufferCreate',
    callback = function(args)
      local buf_id = args.data.buf_id
      vim.keymap.set('n', '<ESC>', plugin.close, { buffer = buf_id, desc = 'Close' })
      vim.keymap.set('n', '<C-c>', plugin.close, { buffer = buf_id, desc = 'Close' })
      vim.keymap.set('n', '<C-g>', change_directory,
        { buffer = buf_id, desc = 'Fuzzy change directory' })
      vim.keymap.set('n', 'H', plugin.go_out, { buffer = buf_id, desc = 'Go out' })
      vim.keymap.set('n', 'J', 'j', { buffer = buf_id, desc = 'Move down' })
      vim.keymap.set('n', 'K', 'k', { buffer = buf_id, desc = 'Move up' })
      vim.keymap.set('n', 'L', plugin.go_in, { buffer = buf_id, desc = 'Go in' })
      vim.keymap.set('n', '<CR>', function()
        local entry = plugin.get_fs_entry()
        if not entry then
          vim.notify('No filesystem entry under cursor', vim.log.levels.WARN)
          return
        end

        if entry.fs_type == 'directory' then
          plugin.go_in({ close_on_file = true })
          return
        end

        local mime_type = vim.fn.system({ 'file', '--mime-type', '-bL', entry.path }):gsub('%s+$', '')
        local is_text = vim.v.shell_error == 0
          and (vim.startswith(mime_type, 'text/') or mime_type == 'application/json'
            or mime_type == 'inode/x-empty' or mime_type == 'application/x-empty')
        if is_text then
          plugin.go_in({ close_on_file = true })
        else
          vim.ui.open(entry.path)
        end
      end, { buffer = buf_id, desc = 'Open text files in Neovim, others with default app' })
      vim.keymap.set('n', '<localleader><localleader>', view.refresh,
        { buffer = buf_id, desc = 'Refresh' })
      vim.keymap.set('n', '<localleader><leader>', bind_action(actions.open_with_os_default),
        { buffer = buf_id, desc = 'Open with default app(s)' })
      vim.keymap.set('n', '<localleader>.', view.toggle_dotfiles,
        { buffer = buf_id, desc = 'Hidden file toggle' })
      vim.keymap.set('n', '<localleader>ac', bind_action(actions.create_archive, true),
        { buffer = buf_id, desc = 'Archive - create' })
      vim.keymap.set('n', '<localleader>ae', bind_action(actions.extract_archive, true),
        { buffer = buf_id, desc = 'Archive - extract' })
      vim.keymap.set('n', '<localleader>c', bind_action(actions.change_working_directory),
        { buffer = buf_id, desc = 'CWD - set' })
      vim.keymap.set('n', 'm', function() selection.toggle(plugin) end,
        { buffer = buf_id, desc = 'Mark - for selection' })
      vim.keymap.set('n', '<localleader>m', selection.clear,
        { buffer = buf_id, desc = 'Mark - clear all' })
      vim.keymap.set('n', '<localleader>f', bind_action(actions.show_info),
        { buffer = buf_id, desc = 'File info' })
      vim.keymap.set('n', '<localleader>p', bind_action(actions.copy_to_directory, true),
        { buffer = buf_id, desc = 'Copy to dir' })
      vim.keymap.set('n', '<localleader>o', bind_action(actions.move_to_directory, true),
        { buffer = buf_id, desc = 'Move to dir' })
      vim.keymap.set('n', '<localleader>i', bind_action(actions.view_images, true),
        { buffer = buf_id, desc = 'Image viewer' })
      vim.keymap.set('n', '<localleader>x', bind_action(actions.shred, true),
        { buffer = buf_id, desc = 'Shred paths' })
      vim.keymap.set('n', '<localleader>t', bind_action(actions.open_terminal, true),
        { buffer = buf_id, desc = 'Terminal here' })
      vim.keymap.set('n', '<localleader>v', bind_action(actions.play_videos, true),
        { buffer = buf_id, desc = 'Video viewer' })
      vim.keymap.set('n', '<localleader>Y', bind_action(actions.copy_full_path),
        { buffer = buf_id, desc = 'Copy path - absolute' })
      vim.keymap.set('n', '<localleader>y', bind_action(actions.copy_relative_path),
        { buffer = buf_id, desc = 'Copy path - relative' })
      vim.keymap.set('n', '<localleader>q', plugin.close,
        { buffer = buf_id, desc = 'Close' })

      require('mini.clue').ensure_buf_triggers(buf_id)
    end,
  })

  vim.keymap.set('n', '<leader>o', function()
    plugin.open(vim.api.nvim_buf_get_name(0), true)
  end, { desc = 'Open mini.files (Directory of Current File)' })
  vim.keymap.set('n', '<leader>O', function()
    plugin.open(vim.uv.cwd(), false)
  end, { desc = 'Open mini.files (cwd)' })

end

return M
