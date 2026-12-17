local M = {}

function M.setup(plugin)
  local view = require('mine.mini_files.view').new(plugin)
  local actions = require('mine.mini_files.actions')
  local selection = require('mine.mini_files.selection')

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
    callback = selection.prune,
  })

  vim.api.nvim_create_autocmd('User', {
    pattern = 'MiniFilesBufferCreate',
    callback = function(args)
      local buf_id = args.data.buf_id
      vim.keymap.set('n', '<ESC>', plugin.close, { buffer = buf_id, desc = 'Close' })
      vim.keymap.set('n', '<C-c>', plugin.close, { buffer = buf_id, desc = 'Close' })
      vim.keymap.set('n', '<Right>', plugin.go_in, { buffer = buf_id, desc = 'Go in' })
      vim.keymap.set('n', '<Left>', plugin.go_out, { buffer = buf_id, desc = 'Go out' })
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
          and (vim.startswith(mime_type, 'text/') or mime_type == 'application/json')
        if is_text then
          plugin.go_in({ close_on_file = true })
        else
          vim.ui.open(entry.path)
        end
      end, { buffer = buf_id, desc = 'Open text files in Neovim, others with default app' })
      vim.keymap.set('n', 'm', function() selection.toggle(plugin) end,
        { buffer = buf_id, desc = 'Select path and move to next entry' })
      vim.keymap.set('n', '<localleader><localleader>', bind_action(actions.open_with_os_default),
        { buffer = buf_id, desc = 'Open selected with default app' })
      vim.keymap.set('n', '<localleader>.', view.toggle_dotfiles,
        { buffer = buf_id, desc = 'Toggle hidden files' })
      vim.keymap.set('n', '<localleader>M', selection.clear,
        { buffer = buf_id, desc = 'Clear selections' })
      vim.keymap.set('n', '<localleader>t', bind_action(actions.open_terminal, true),
        { buffer = buf_id, desc = 'Open terminal' })
      vim.keymap.set('n', '<localleader>e', bind_action(actions.extract_archive, true),
        { buffer = buf_id, desc = 'Extract archive(s)' })
      vim.keymap.set('n', '<localleader>a', bind_action(actions.create_archive, true),
        { buffer = buf_id, desc = 'Create archive from selection' })
      vim.keymap.set('n', '<localleader>y', bind_action(actions.copy_relative_path),
        { buffer = buf_id, desc = 'Copy path (relative)' })
      vim.keymap.set('n', '<localleader>Y', bind_action(actions.copy_full_path),
        { buffer = buf_id, desc = 'Copy path (absolute)' })
      vim.keymap.set('n', '<localleader>f', bind_action(actions.show_info),
        { buffer = buf_id, desc = 'Show file info and size' })
      vim.keymap.set('n', '<localleader>p', bind_action(actions.copy_to_directory, true),
        { buffer = buf_id, desc = 'Copy selected to directory' })
      vim.keymap.set('n', '<localleader>m', bind_action(actions.move_to_directory, true),
        { buffer = buf_id, desc = 'Move selected to directory' })
      vim.keymap.set('n', '<localleader>i', bind_action(actions.view_images, true),
        { buffer = buf_id, desc = 'View images' })
      vim.keymap.set('n', '<localleader>r', view.refresh, { buffer = buf_id, desc = 'Refresh' })
      vim.keymap.set('n', '<localleader>c', bind_action(actions.change_working_directory),
        { buffer = buf_id, desc = 'Set CWD' })
      vim.keymap.set('n', '<localleader>x', bind_action(actions.shred, true),
        { buffer = buf_id, desc = 'Shred files' })
      vim.keymap.set('n', '<localleader>v', bind_action(actions.play_videos, true),
        { buffer = buf_id, desc = 'Play videos' })
      vim.keymap.set('n', '<localleader>q', plugin.close,
        { buffer = buf_id, desc = 'Close' })

      require('mini.clue').ensure_buf_triggers(buf_id)
    end,
  })

  vim.keymap.set('n', '<leader>o', function()
    plugin.open(vim.api.nvim_buf_get_name(0), true)
  end, { desc = 'Open mini.files (Directory of Current File)' })
  vim.keymap.set('n', '<leader>O', function()
    plugin.open(vim.uv.cwd(), true)
  end, { desc = 'Open mini.files (cwd)' })

end

return M
