local M = {}
local selection = require('mine.mini_files.selection')

local archive_commands = {
  ['.tar.bz'] = { 'tar', 'xjvf' },
  ['.tar.bz2'] = { 'tar', 'xjvf' },
  ['.tbz'] = { 'tar', 'xjvf' },
  ['.tbz2'] = { 'tar', 'xjvf' },
  ['.tar.gz'] = { 'tar', 'xzvf' },
  ['.tgz'] = { 'tar', 'xzvf' },
  ['.tar.xz'] = { 'tar', 'xJvf' },
  ['.txz'] = { 'tar', 'xJvf' },
  ['.tar.zst'] = { 'tar', '--zstd', '-xvf' },
  ['.tzst'] = { 'tar', '--zstd', '-xvf' },
  ['.tar'] = { 'tar', 'xvf' },
  ['.zip'] = { 'unzip' },
  ['.rar'] = { 'unrar', 'x' },
  ['.7z'] = { '7z', 'x' },
  ['.gz'] = { 'gunzip' },
  ['.bz2'] = { 'bunzip2' },
  ['.xz'] = { 'unxz' },
  ['.zst'] = { 'zstd', '-d' },
}
local archive_extensions = vim.tbl_keys(archive_commands)
table.sort(archive_extensions, function(a, b) return #a > #b end)

local function get_selected_entry(plugin)
  local entry = plugin.get_fs_entry()
  if not entry then vim.notify('No filesystem entry under cursor') end
  return entry
end

local function run_system_command(refresh_view, command, cwd, success_message, failure_message)
  vim.system(command, { cwd = cwd, text = true }, function(result)
    vim.schedule(function()
      refresh_view()

      local output = (result.stdout or '') .. (result.stderr or '')
      local succeeded = result.code == 0
      if output:match('^%s*$') then
        output = succeeded and success_message or failure_message
      end
      vim.notify(output, succeeded and vim.log.levels.INFO or vim.log.levels.ERROR)
    end)
  end)
end

local function run_interactive_command(plugin, refresh_view, command, cwd, failure_message)
  local explorer_state = plugin.get_explorer_state()
  local restore_path = explorer_state and explorer_state.anchor or plugin.get_latest_path()
  local win_id, buf_id = require('tabnv.helpers').create_centred_float_win()
  local job_id = vim.fn.jobstart(command or vim.o.shell, {
    term = true,
    cwd = cwd,
    on_exit = function(_, code)
      vim.schedule(function()
        if vim.api.nvim_win_is_valid(win_id) then
          pcall(vim.api.nvim_win_close, win_id, true)
        end
        if vim.api.nvim_buf_is_valid(buf_id) then
          pcall(vim.api.nvim_buf_delete, buf_id, { force = true })
        end
        if restore_path then
          plugin.open(restore_path, true)
          refresh_view()
        end
        if command and code ~= 0 then
          local message = failure_message or 'Command failed'
          vim.notify(('%s (exit code %s)'):format(message, code), vim.log.levels.ERROR)
        end
      end)
    end,
  })
  if job_id <= 0 then
    if vim.api.nvim_win_is_valid(win_id) then vim.api.nvim_win_close(win_id, true) end
    if vim.api.nvim_buf_is_valid(buf_id) then
      pcall(vim.api.nvim_buf_delete, buf_id, { force = true })
    end
    vim.notify('Failed to start terminal', vim.log.levels.ERROR)
    return
  end
  vim.cmd('startinsert')
end

function M.copy_relative_path(plugin)
  local paths = selection.get_paths(plugin)
  if #paths == 0 then
    vim.notify('No filesystem entry under cursor', vim.log.levels.WARN)
    return
  end

  paths = vim.tbl_map(function(path) return vim.fn.fnamemodify(path, ':.') end, paths)
  vim.fn.setreg('+', table.concat(paths, '\n'))
  vim.notify(('Copied %d path%s'):format(#paths, #paths == 1 and '' or 's'), vim.log.levels.INFO)
end

function M.copy_full_path(plugin)
  local paths = selection.get_paths(plugin)
  if #paths == 0 then
    vim.notify('No filesystem entry under cursor', vim.log.levels.WARN)
    return
  end

  paths = vim.tbl_map(function(path) return vim.fn.fnamemodify(path, ':p:~') end, paths)
  vim.fn.setreg('+', table.concat(paths, '\n'))
  vim.notify(('Copied %d path%s'):format(#paths, #paths == 1 and '' or 's'), vim.log.levels.INFO)
end

function M.open_with_os_default(plugin)
  local entry = get_selected_entry(plugin)
  if entry then vim.ui.open(entry.path) end
end

function M.open_terminal(plugin, refresh_view)
  local entry = get_selected_entry(plugin)
  if not entry then return end

  local cwd = entry.fs_type == 'directory' and entry.path or vim.fs.dirname(entry.path)
  run_interactive_command(plugin, refresh_view, nil, cwd)
end

function M.extract_archive(plugin, refresh_view)
  local paths = selection.get_paths(plugin)
  if #paths == 0 then
    vim.notify('No filesystem entry under cursor', vim.log.levels.WARN)
    return
  end

  local commands, supported_names, unsupported_names = {}, {}, {}
  for _, path in ipairs(paths) do
    local name = vim.fs.basename(path)
    local archive_command
    for _, extension in ipairs(archive_extensions) do
      if vim.endswith(name, extension) then
        archive_command = vim.deepcopy(archive_commands[extension])
        archive_command[#archive_command + 1] = name
        break
      end
    end

    if archive_command then
      local escaped_command = vim.tbl_map(function(arg) return vim.fn.shellescape(arg) end, archive_command)
      commands[#commands + 1] = ('(cd %s && %s) || status=1'):format(
        vim.fn.shellescape(vim.fs.dirname(path)),
        table.concat(escaped_command, ' ')
      )
      supported_names[#supported_names + 1] = name
    else
      unsupported_names[#unsupported_names + 1] = name
    end
  end

  if #unsupported_names > 0 then
    vim.notify('Unsupported archive(s): ' .. table.concat(unsupported_names, ', '), vim.log.levels.WARN)
  end
  if #commands == 0 then return end

  table.insert(commands, 1, 'status=0')
  commands[#commands + 1] = 'exit "$status"'
  local shell_command = { vim.o.shell, vim.o.shellcmdflag, table.concat(commands, '\n') }
  local failure_message = #supported_names == 1
    and ('Failed to extract ' .. supported_names[1])
    or 'Failed to extract selected archives'

  run_interactive_command(
    plugin,
    refresh_view,
    shell_command,
    vim.fs.dirname(paths[1]),
    failure_message
  )
end

function M.play_videos(plugin, refresh_view)
  local paths = selection.get_selected_paths()
  if #paths > 0 then
    run_system_command(refresh_view, vim.list_extend({ 'mpv' }, paths), vim.uv.cwd(), '', 'mpv error')
    return
  end

  local entry = get_selected_entry(plugin)
  if not entry then return end
  run_system_command(
    refresh_view,
    { vim.o.shell, vim.o.shellcmdflag, 'mpv ./**' },
    vim.fs.dirname(entry.path),
    '',
    'mpv error ' .. entry.name
  )
end

function M.shred(plugin, refresh_view)
  local paths = selection.get_paths(plugin)
  if #paths == 0 then
    vim.notify('No filesystem entry under cursor', vim.log.levels.WARN)
    return
  end

  local command = vim.list_extend({ 'bleachbit', '-s' }, paths)
  run_interactive_command(plugin, refresh_view, command, vim.uv.cwd(), 'shred error')
end

function M.view_images(plugin, refresh_view)
  local paths = selection.get_selected_paths()
  if #paths > 0 then
    run_system_command(refresh_view, vim.list_extend({ 'pqiv' }, paths), vim.uv.cwd(), '', 'pqiv error')
    return
  end

  local entry = get_selected_entry(plugin)
  if not entry then return end
  run_system_command(
    refresh_view,
    { vim.o.shell, vim.o.shellcmdflag, 'pqiv .' },
    vim.fs.dirname(entry.path),
    '',
    'pqiv error ' .. entry.name
  )
end

function M.change_working_directory(plugin)
  local entry = get_selected_entry(plugin)
  if not entry then return end

  local path = entry.fs_type == 'directory' and entry.path or vim.fs.dirname(entry.path)
  vim.cmd('tcd ' .. vim.fn.fnameescape(path))
  vim.notify('Tab cwd: ' .. path, vim.log.levels.INFO)
end

return M
