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

local archive_creation_formats = {
  ['.tar'] = { 'tar', '-cvf' },
  ['.tar.gz'] = { 'tar', '-czvf' },
  ['.tgz'] = { 'tar', '-czvf' },
  ['.tar.bz'] = { 'tar', '-cjvf' },
  ['.tar.bz2'] = { 'tar', '-cjvf' },
  ['.tbz'] = { 'tar', '-cjvf' },
  ['.tbz2'] = { 'tar', '-cjvf' },
  ['.tar.xz'] = { 'tar', '-cJvf' },
  ['.txz'] = { 'tar', '-cJvf' },
  ['.tar.zst'] = { 'tar', '--zstd', '-cvf' },
  ['.tzst'] = { 'tar', '--zstd', '-cvf' },
  ['.zip'] = { 'zip', '-r' },
}
local archive_creation_extensions = vim.tbl_keys(archive_creation_formats)
table.sort(archive_creation_extensions, function(a, b) return #a > #b end)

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

local function copy_path(source, destination)
  local stat, err = vim.uv.fs_lstat(source)
  if not stat then return false, err end

  if stat.type == 'link' then
    local target
    target, err = vim.uv.fs_readlink(source)
    if not target then return false, err end

    local target_stat = vim.uv.fs_stat(source)
    local flags
    if vim.fn.has('win32') == 1 and target_stat and target_stat.type == 'directory' then
      target = vim.uv.fs_realpath(source) or target
      flags = { junction = true }
    end
    return vim.uv.fs_symlink(target, destination, flags)
  end

  if stat.type == 'directory' then
    local ok
    ok, err = vim.uv.fs_mkdir(destination, stat.mode % 4096)
    if not ok then return false, err end

    local scanner
    scanner, err = vim.uv.fs_scandir(source)
    if not scanner then
      vim.fn.delete(destination, 'rf')
      return false, err
    end

    while true do
      local name = vim.uv.fs_scandir_next(scanner)
      if not name then break end
      ok, err = copy_path(vim.fs.joinpath(source, name), vim.fs.joinpath(destination, name))
      if not ok then
        vim.fn.delete(destination, 'rf')
        return false, err
      end
    end
    return true
  end

  if stat.type == 'file' then
    return vim.uv.fs_copyfile(source, destination, { excl = true })
  end
  return false, 'Unsupported filesystem entry type: ' .. tostring(stat.type)
end

local function move_path(source, destination)
  local ok, err, err_name = vim.uv.fs_rename(source, destination)
  if ok then return true end
  if err_name ~= 'EXDEV' then return false, err end

  ok, err = copy_path(source, destination)
  if not ok then return false, err end
  if vim.fn.delete(source, 'rf') ~= 0 then
    vim.fn.delete(destination, 'rf')
    return false, 'Could not remove source after copying it'
  end
  return true
end

local function transfer_paths(plugin, refresh_view, operation)
  local paths = selection.get_paths(plugin)
  if #paths == 0 then
    vim.notify('No filesystem entry under cursor', vim.log.levels.WARN)
    return
  end

  local verb = operation == 'copy' and 'Copy' or 'Move'
  vim.ui.input({
    prompt = verb .. ' to directory: ',
    default = vim.fn.getcwd(),
    completion = 'dir',
  }, function(input)
    if not input or input == '' then return end

    local destination = vim.fs.normalize(vim.fn.fnamemodify(input, ':p'))
    local destination_stat = vim.uv.fs_stat(destination)
    if not destination_stat or destination_stat.type ~= 'directory' then
      vim.notify('Destination must be an existing directory', vim.log.levels.ERROR)
      return
    end

    local completed, failures = 0, {}
    for _, source in ipairs(paths) do
      local name = vim.fs.basename(source)
      local target = vim.fs.joinpath(destination, name)
      local source_stat = vim.uv.fs_stat(source)
      local destination_real = vim.uv.fs_realpath(destination)
      local source_real = source_stat and source_stat.type == 'directory' and vim.uv.fs_realpath(source)
      local target_exists = vim.uv.fs_lstat(target) ~= nil
      local inside_source = source_real
        and destination_real
        and (source_real == destination_real or vim.fs.relpath(source_real, destination_real) ~= nil)

      local ok, err
      if name == '' then
        err = 'Cannot transfer filesystem root'
      elseif target_exists then
        err = 'Destination already exists'
      elseif inside_source then
        err = 'Cannot transfer a directory into itself'
      else
        if operation == 'copy' then
          ok, err = copy_path(source, target)
        else
          ok, err = move_path(source, target)
        end
      end

      if ok then
        completed = completed + 1
      else
        failures[#failures + 1] = ('%s: %s'):format(name, err or 'transfer failed')
      end
    end

    if completed > 0 then refresh_view() end
    local message = ('%s %d of %d item%s'):format(
      operation == 'copy' and 'Copied' or 'Moved',
      completed,
      #paths,
      #paths == 1 and '' or 's'
    )
    if #failures > 0 then message = message .. '\n' .. table.concat(failures, '\n') end
    vim.notify(message, #failures > 0 and vim.log.levels.WARN or vim.log.levels.INFO)
  end)
end

function M.copy_to_directory(plugin, refresh_view)
  transfer_paths(plugin, refresh_view, 'copy')
end

function M.move_to_directory(plugin, refresh_view)
  transfer_paths(plugin, refresh_view, 'move')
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

local function format_size(bytes)
  local units = { 'B', 'KiB', 'MiB', 'GiB', 'TiB', 'PiB' }
  local size = bytes
  for i, unit in ipairs(units) do
    if size < 1024 or i == #units then
      return i == 1 and ('%d %s'):format(size, unit) or ('%.1f %s'):format(size, unit)
    end
    size = size / 1024
  end
end

local function is_descendant(path, parent)
  if path == parent then return false end
  local prefix = parent == '/' and '/' or (parent .. '/')
  return vim.startswith(path, prefix)
end

local function get_directory_size(path)
  local scanner, err = vim.uv.fs_scandir(path)
  if not scanner then return nil, err end

  local total = 0
  while true do
    local name = vim.uv.fs_scandir_next(scanner)
    if not name then return total end

    local child = vim.fs.joinpath(path, name)
    local stat, stat_err = vim.uv.fs_lstat(child)
    if not stat then return nil, stat_err end

    local size = stat.size or 0
    if stat.type == 'directory' then
      size, stat_err = get_directory_size(child)
      if not size then return nil, stat_err end
    end
    total = total + size
  end
end

function M.show_info(plugin)
  local paths = selection.get_paths(plugin)
  if #paths == 0 then
    vim.notify('No filesystem entry under cursor', vim.log.levels.WARN)
    return
  end

  local details, remaining = {}, #paths
  local function finish_one(index, detail)
    details[index] = detail
    remaining = remaining - 1
    if remaining > 0 then return end

    local total, has_missing_size = 0, false
    for i, item in ipairs(details) do
      if item.size then
        local nested = false
        for j, parent in ipairs(details) do
          if i ~= j and parent.kind == 'directory' and parent.size and is_descendant(item.path, parent.path) then
            nested = true
            break
          end
        end
        if not nested then total = total + item.size end
      else
        has_missing_size = true
      end
    end

    local output = (has_missing_size and '~' or '') .. format_size(total)
    if #details == 1 and details[1].kind == 'file' and details[1].modified ~= 'unknown' then
      output = output .. ' │ ' .. details[1].modified
    end
    vim.notify(output, vim.log.levels.INFO)
  end

  for i, path in ipairs(paths) do
    local index, item_path = i, path
    local stat = vim.uv.fs_stat(item_path)
    if not stat then
      finish_one(index, { path = item_path, kind = 'missing', modified = 'unknown', error = 'Path no longer exists' })
    else
      local detail = {
        path = item_path,
        kind = stat.type or 'unknown',
        size = stat.size,
        modified = stat.mtime and os.date('%Y-%m-%d %H:%M:%S', stat.mtime.sec) or 'unknown',
      }
      if detail.kind == 'directory' then
        detail.size, detail.error = get_directory_size(item_path)
      end
      finish_one(index, detail)
    end
  end
end

function M.open_with_os_default(plugin)
  local paths = selection.get_paths(plugin)
  if #paths == 0 then
    vim.notify('No filesystem entry under cursor', vim.log.levels.WARN)
    return
  end

  local failures = {}
  for _, path in ipairs(paths) do
    local _, err = vim.ui.open(path)
    if err then failures[#failures + 1] = ('%s: %s'):format(path, err) end
  end
  if #failures > 0 then
    vim.notify(table.concat(failures, '\n'), vim.log.levels.ERROR)
  end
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

local function common_parent(paths)
  local parent = vim.fs.dirname(paths[1])
  for i = 2, #paths do
    while not vim.fs.relpath(parent, paths[i]) do
      local next_parent = vim.fs.dirname(parent)
      if next_parent == parent then return nil end
      parent = next_parent
    end
  end
  return parent
end

function M.create_archive(plugin, refresh_view)
  local paths = selection.get_paths(plugin)
  if #paths == 0 then
    vim.notify('No filesystem entry under cursor', vim.log.levels.WARN)
    return
  end

  local root = common_parent(paths)
  if not root then
    vim.notify('Selected items must share a filesystem root', vim.log.levels.ERROR)
    return
  end

  local base_name = #paths == 1 and vim.fs.basename(paths[1]) or 'archive'
  local default_path = vim.fs.joinpath(vim.fs.dirname(paths[1]), base_name .. '.tar.gz')
  vim.ui.input({
    prompt = 'Create archive (.tar.gz, .zip): ',
    default = default_path,
    completion = 'file',
  }, function(input)
    if not input or input == '' then return end

    local archive_path = vim.fs.normalize(vim.fn.fnamemodify(input, ':p'))
    local archive_format
    for _, extension in ipairs(archive_creation_extensions) do
      if vim.endswith(archive_path:lower(), extension) then
        archive_format = archive_creation_formats[extension]
        break
      end
    end
    if not archive_format then
      vim.notify(
        'Archive name must end in .tar, .tar.gz, .tgz, .tar.bz, .tar.bz2, .tbz, .tbz2, .tar.xz, .txz, .tar.zst, .tzst, or .zip',
        vim.log.levels.ERROR
      )
      return
    end

    local archive_parent = vim.fs.dirname(archive_path)
    local parent_stat = vim.uv.fs_stat(archive_parent)
    if not parent_stat or parent_stat.type ~= 'directory' then
      vim.notify('Archive destination must be an existing directory', vim.log.levels.ERROR)
      return
    end
    if vim.uv.fs_lstat(archive_path) then
      vim.notify('Archive already exists: ' .. archive_path, vim.log.levels.ERROR)
      return
    end

    local archive_real = vim.fs.joinpath(vim.uv.fs_realpath(archive_parent) or archive_parent,
      vim.fs.basename(archive_path))
    local members = {}
    for _, path in ipairs(paths) do
      local relative = vim.fs.relpath(root, path)
      if not relative then
        vim.notify('Could not make selected paths relative to a common directory', vim.log.levels.ERROR)
        return
      end

      local stat = vim.uv.fs_stat(path)
      local real_path = stat and stat.type == 'directory' and vim.uv.fs_realpath(path)
      if real_path and (real_path == archive_real or vim.fs.relpath(real_path, archive_real)) then
        vim.notify('Archive cannot be created inside a selected directory', vim.log.levels.ERROR)
        return
      end
      if relative:sub(1, 1) == '-' then relative = './' .. relative end
      members[#members + 1] = relative
    end

    local command = vim.deepcopy(archive_format)
    command[#command + 1] = archive_path
    if command[1] == 'tar' then
      vim.list_extend(command, { '-C', root, '--' })
    else
      command[#command + 1] = '--'
    end
    vim.list_extend(command, members)

    run_interactive_command(
      plugin,
      refresh_view,
      command,
      root,
      'Failed to create ' .. vim.fs.basename(archive_path)
    )
  end)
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
