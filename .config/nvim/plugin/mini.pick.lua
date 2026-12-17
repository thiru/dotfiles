local u = require('mine.utils')

if u.diff_mode() then return end

vim.pack.add({'https://github.com/nvim-mini/mini.pick'})

---@module 'mini.pick'
local plugin = require('mini.pick')
plugin.setup({
  mappings = {
    choose_marked = '<C-CR>',
    mark = '<Tab>',
    move_down = '<C-j>',
    move_start = '<C-g>',
    move_up = '<C-k>',
    paste = '<C-S-v>',
    toggle_preview = '<C-Tab>',
  },
  window = {
    config = function()
      local height = math.floor(0.5 * vim.o.lines)
      local width = math.floor(0.6 * vim.o.columns)
      return {
        anchor = 'NW',
        height = height,
        width = width,
        row = math.floor(0.5 * (vim.o.lines - height)),
        col = math.floor(0.5 * (vim.o.columns - width)),
      }
    end,
  },
})

vim.keymap.set('n', '<leader>sb', plugin.builtin.buffers, {desc = 'Search buffers'})
vim.keymap.set('n', '<leader>sh', plugin.builtin.help, {desc = 'Search help'})

-- NOTE: we use fff in Windows
if not u.is_windows() then
  vim.keymap.set('n', '<leader>sf', plugin.builtin.files, { desc = 'Search files' })
  vim.keymap.set('n', '<leader>sp', plugin.builtin.grep_live, { desc = 'Search project' })
  vim.keymap.set('n', '<leader>sr', plugin.builtin.resume, { desc = 'Search resume' })
  vim.keymap.set('n', '<leader>sw',
    function()
      plugin.builtin.grep({ pattern = vim.fn.expand('<cword>'), method = 'plain' })
    end,
    { desc = 'Search word/selection' })
  vim.keymap.set('x', '<leader>sw',
    function()
      plugin.builtin.grep({ pattern = u.selected_text(), method = 'plain' })
    end,
    { desc = 'Search word/selection' })
  vim.keymap.set('n', '<leader>sv',
    function()
      plugin.builtin.files({}, { source = { cwd = vim.fn.stdpath('config') } })
    end,
    { desc = 'Search Neovim configs' })
end

vim.keymap.set('n', '<C-g>', function()
  local cwd = vim.fn.getcwd()
  local scopes = {
    { label = '$HOME', path = vim.fn.expand('$HOME'), max_depth = 4, prioritize_git = true },
    { label = cwd, path = cwd },
    { label = '/', path = '/', max_depth = 4, prioritize_git = true },
  }
  local scope_index = 1

  local function picker_name()
    return 'Searching: ' .. scopes[scope_index].label
  end

  local function get_dirs()
    local scope = scopes[scope_index]
    local command = 'fd --follow --type directory --hidden'
    if scope.max_depth then command = command .. ' --max-depth ' .. scope.max_depth end
    local dirs = vim.fn.systemlist(command .. ' . ' .. vim.fn.shellescape(scope.path))

    if not scope.prioritize_git then return dirs end
    -- Prefer git repositories (directories containing a .git subdirectory)
    local repos, rest = {}, {}
    for _, dir in ipairs(dirs) do
      table.insert(vim.uv.fs_stat(dir .. '/.git') and repos or rest, dir)
    end
    return vim.list_extend(repos, rest)
  end

  plugin.start({
    source = {
      items = get_dirs,
      name = picker_name(),
      choose = function(item)
        vim.cmd('tcd ' .. vim.fn.fnameescape(item))
      end,
    },
    mappings = {
      cycle_root = {
        char = '<C-r>',
        func = function()
          scope_index = scope_index % #scopes + 1
          plugin.set_picker_items(get_dirs())
          plugin.set_picker_opts({ source = { name = picker_name() } })
        end,
      },
    },
  })
end, {desc = 'Change directory (cycle $HOME, CWD, /)'})
