local u = require('mine.utils')

-- Disable a leader/localleader key-press
vim.keymap.set({ 'n', 'v' }, '<Space>', '<Nop>', { silent = true })
vim.keymap.set({ 'n', 'v' }, 's', '<Nop>', { silent = true })

-- Enter command-line mode
vim.keymap.set({'n', 'x'}, '<leader>;', ':', {desc='Enter command-linemode'})

-- Evaluate Lua under the cursor/selection and show its output
local function evaluate_lua(code)
  local chunk = loadstring('return ' .. code) or loadstring(code)
  if not chunk then
    vim.notify('Invalid Lua code', vim.log.levels.ERROR, { title = 'Lua evaluation' })
    return
  end

  local ok, result = pcall(chunk)
  if not ok then
    vim.notify(tostring(result), vim.log.levels.ERROR, { title = 'Lua evaluation' })
    return
  end

  vim.notify(vim.inspect(result), vim.log.levels.INFO, { title = 'Lua evaluation' })
end

vim.keymap.set('n', '<leader>l', function()
  evaluate_lua(vim.api.nvim_get_current_line())
end, { desc = 'Evaluate Lua line' })
vim.keymap.set('x', '<leader>l', function()
  local mode = vim.fn.mode()
  local lines = vim.fn.getregion(vim.fn.getpos('v'), vim.fn.getpos('.'), { type = mode })
  evaluate_lua(table.concat(lines, '\\n'))
end, { desc = 'Evaluate Lua selection' })

-- Clear notifications, cmdline message, highlight, multicursor
vim.keymap.set({'n', 'v'}, '<leader>/',
  function()
    vim.cmd('silent echo ""')
    vim.cmd('silent nohlsearch')
    require('mini.notify').clear()
    local mc_ns = vim.api.nvim_create_namespace('nvim.multicursor')
    vim.api.nvim_buf_clear_namespace(0, mc_ns, 0, -1)
  end,
  {desc='Clear stuff...', silent=true})

-- Buffer (prev) / Diff (next)
vim.keymap.set(
  {'n', 'v'},
  '<C-j>',
  function()
    local count = vim.v.count > 0 and vim.v.count or 1
    if vim.wo.diff then
      vim.cmd('normal! ' .. count .. ']czz')
    else
      vim.cmd('bp ' .. count)
    end
  end,
  { desc = 'Go to next buffer/diff' })

-- Buffer (next) / Diff (prev)
vim.keymap.set(
  {'n', 'v'},
  '<C-k>',
  function()
    local count = vim.v.count > 0 and vim.v.count or 1
    if vim.wo.diff then
      vim.cmd('normal! ' .. count .. '[czz')
    else
      vim.cmd('bn ' .. count)
    end
  end,
  { desc = 'Go to previous buffer/diff' })

-- Down arrow / Diff (next)
vim.keymap.set(
  {'n', 'v'},
  '<Down>',
  function()
    if vim.wo.diff then
      vim.cmd('normal! ]czz')
    else
      vim.cmd('normal! j')
    end
  end,
  { desc = 'Go to next buffer/diff' })

-- Up arrow / Diff (prev)
vim.keymap.set(
  {'n', 'v'},
  '<Up>',
  function()
    if vim.wo.diff then
      vim.cmd('normal! [czz')
    else
      vim.cmd('normal! k')
    end
  end,
  { desc = 'Go to previous buffer/diff' })

-- Reload file
vim.keymap.set('n', '<leader>r', '<CMD>edit!<CR>', { desc = 'Reload file (forcefully)' })

vim.keymap.set({'n', 'v'}, '<leader>a', '<CMD>b#<CR>', { desc = 'Go to alternate buffer' })

-- Remap for dealing with word wrap
vim.keymap.set('n', 'k', 'v:count == 0 ? "gk" : "k"', { expr = true, silent = true })
vim.keymap.set('n', 'j', 'v:count == 0 ? "gj" : "j"', { expr = true, silent = true })

-- Open link
vim.keymap.set('n', '<C-space>', function()
  local link = u.link_at_cursor()
  if link and link ~= '' then vim.ui.open(link) end
end, { desc = 'Open link under cursor' })

-- Diagnostics - prev/next
vim.keymap.set('n', '<leader>j',
  function() vim.diagnostic.jump({count=1, float=true}) end,
  {desc = 'Previous diagnostic'})
vim.keymap.set('n', '<leader>k',
  function() vim.diagnostic.jump({count=-1, float=true}) end,
  {desc = 'Next diagnostic'})

-- PWD
vim.keymap.set('n', '<leader>wd', function() vim.notify(vim.fn.getcwd()) end, { desc = 'Print current working directory', silent = true })

-- Save file
vim.keymap.set({'n', 'i'}, '<C-s>', '<CMD>silent write<CR>', { desc = 'Save current file', silent = true })

-- Execute current file
vim.keymap.set('n', '<leader>!', function() vim.cmd('!./%') end, {desc = 'Execute current script (shell)'})

-- Mouse click disable
vim.keymap.set('t', '<LeftMouse>', '<Nop>', { desc = 'Disable mouse left-click' })
vim.keymap.set('t', '<2-LeftMouse>', '<Nop>', { desc = 'Disable mouse double left-click' })

-- Centre screen on find next/previous
vim.keymap.set('n', 'n', 'nzzzv', { desc = 'Go to next match and centre screen' })
vim.keymap.set('n', 'N', 'Nzzzv', { desc = 'Go to previous match and centre screen' })

-- Matching bracket
vim.keymap.set({'n', 'v'}, '<TAB>', '%', { desc = 'Go to matching bracket, etc.', remap = true })

-- Search highlight off
vim.keymap.set('n', '<leader>ho', '<CMD>silent nohlsearch<CR>', { desc = 'Search highlight off', silent = true })

-- Toggle - cursor column
vim.keymap.set('n', '<leader>tc', function() vim.o.cursorcolumn = not vim.o.cursorcolumn end, {desc = 'Toggle cursor column'})

-- Toggle - diagnostics
vim.keymap.set('n', '<leader>td',
  function()
    local bufnr = vim.api.nvim_get_current_buf()
    vim.diagnostic.enable(not vim.diagnostic.is_enabled({ bufnr = bufnr }), { bufnr = bufnr })
  end,
  { desc = 'Toggle diagnostics in current buffer' })

-- Toggle - diagnostic virtual lines
vim.keymap.set('n', '<leader>tv',
  function() vim.diagnostic.config({ virtual_lines = not vim.diagnostic.config().virtual_lines }) end,
  { desc = 'Toggle diagnostic virtual lines' })

-- Toggle - LSP hints
vim.keymap.set('n', '<leader>th',
  function()
    vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled())
    vim.notify(vim.lsp.inlay_hint.is_enabled() and 'Inlay hints enabled' or 'Inlay hints disabled')
  end,
  {desc = 'Toggle LSP inlay hints'})

-- Toggle - relative line numbers
vim.keymap.set('n', '<leader>tn', function()
  local enabled = not (vim.wo.number or vim.wo.relativenumber)
  vim.wo.number = enabled
  vim.wo.relativenumber = enabled
end, { desc = 'Toggle line numbers' })

-- Toggle - sign column
vim.keymap.set('n', '<leader>ts', function()
  vim.wo.signcolumn = vim.wo.signcolumn == 'no' and 'yes' or 'no'
end, { desc = 'Toggle sign column' })

-- Toggle - word wrap
vim.keymap.set('n', '<leader>tw', '<CMD>setlocal wrap!<CR>', { desc = 'Toggle word wrap' })

-- Toggle - light/dark theme
vim.keymap.set('n', '<leader>tt',
  function ()
    if vim.o.background == 'dark' then
      vim.o.background = 'light'
    else
      vim.o.background = 'dark'
    end
  end,
  { desc = 'Toggle light/dark theme' })

-- Copy text to system clipboard
if u.is_windows() then
  vim.keymap.set('x', '<C-c>', '"+y', { desc = 'Copy to system clipboard' })
  vim.keymap.set('n', '<leader>yl', '"+yy', { desc = 'Copy line to system clipboard' })
  vim.keymap.set('n', '<leader>Y', '"+y$', { desc = 'Copy to EOL to system clipboard' })
  vim.keymap.set('n', '<leader>yy', ':let @+ = @"<CR>', { desc = 'Copy default register to system clipboard' })
end

-- Copy everything to system clipboard
vim.keymap.set('n', '<leader>ya', '<CMD>%y+<CR>', { desc = 'Copy everything to system clipboard' })

-- Copy file path to system clipboard
vim.keymap.set('n', '<leader>yf', ':let @+ = expand("%")<CR>',
       { desc = 'Copy relative file path to system clipboard' })
vim.keymap.set('n', '<leader>yF',
  function()
    local path = vim.fn.fnamemodify(vim.fn.expand('%'), ':p:~')
    vim.fn.setreg('+', path)
  end,
  { desc = 'Copy full file path to system clipboard' })

-- Copy directory to system clipboard
vim.keymap.set('n', '<leader>yd', ':let @+ = expand("%:h")<CR>',
       { desc = 'Copy relative directory path to system clipboard' })
vim.keymap.set('n', '<leader>yD', function()
  local path = vim.fn.fnamemodify(vim.fn.expand('%:h'), ':p:~')
  vim.fn.setreg('+', path)
end, { desc = 'Copy full directory path to system clipboard' })

-- Copy statusline to system clipboard
vim.keymap.set('n', '<leader>ys',
       function ()
         local sl = vim.api.nvim_eval_statusline(vim.o.statusline, {}).str
         vim.fn.setreg('+', sl)
       end,
       { desc = 'Copy statusline output to system clipboard' })

-- Paste from system clipboard
vim.keymap.set('i', '<C-v>', '<C-o>"+P', { desc = 'Paste from system clipboard' })
vim.keymap.set('c', '<C-v>', '<C-r>+', { desc = 'Paste from system clipboard' })
vim.keymap.set({'n', 'x'}, '<C-v>', '"+p', { desc = 'Paste from system clipboard' })

-- Enter visual block mode (need this in nested vim where ctrl-q doesn't work)
vim.keymap.set('n', '<leader><C-v>', '<C-v>', {desc = 'Enter visual block mode'})

-- Window nav - left/down/up/right
vim.keymap.set({'i', 't'}, '<A-h>', '<C-\\><C-N><C-w>hi')
vim.keymap.set({'i', 't'}, '<A-j>', '<C-\\><C-N><C-w>ji')
vim.keymap.set({'i', 't'}, '<A-k>', '<C-\\><C-N><C-w>ki')
vim.keymap.set({'i', 't'}, '<A-l>', '<C-\\><C-N><C-w>li')
vim.keymap.set({'n', 'v'}, '<A-h>', '<C-w>h')
vim.keymap.set({'n', 'v'}, '<A-j>', '<C-w>j')
vim.keymap.set({'n', 'v'}, '<A-k>', '<C-w>k')
vim.keymap.set({'n', 'v'}, '<A-l>', '<C-w>l')

-- Window resizing
vim.keymap.set('n', '<C-Left>', '<CMD>vertical resize -1<CR>', {desc = 'Decrease window size vertically', silent=true})
vim.keymap.set('n', '<C-Right>', '<CMD>vertical resize +1<CR>', {desc = 'Increase window size vertically', silent=true})
vim.keymap.set('n', '<C-Up>', '<CMD>resize -1<CR>', {desc = 'Decrease window size horizontally', silent=true})
vim.keymap.set('n', '<C-Down>', '<CMD>resize +1<CR>', {desc = 'Increase window size horizontally', silent=true})

-- vim.pack
vim.keymap.set('n', '<leader>pi', function() vim.pack.update(nil, {offline=true}) end, {desc = 'Package info'})
vim.keymap.set('n', '<leader>pd', ':lua vim.pack.del({"', {desc = 'Package delete'})
vim.keymap.set('x', '<leader>pd',
  function()
    vim.cmd('normal! y')
    vim.pack.del({vim.fn.getreg('"')}, {force=true})
  end,
  {desc = 'Package delete'})
vim.keymap.set('n', '<leader>pu', vim.pack.update, {desc = 'Package update'})

-- Close tab
vim.keymap.set('n', '<leader>q', function()
  if #vim.api.nvim_list_tabpages() <= 1 then
    vim.cmd.quitall()
  else
    vim.cmd.tabclose()
  end
end, { desc = 'Close tab (exit if last)' })

-- Exit forcefully
vim.keymap.set('n', '<leader>Q', '<CMD>qa!<CR>', { desc = 'Forceful exit (ignore unsaved changes)' })
