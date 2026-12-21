--- Generic functions around dealing with whitespace characters.

--- Quickly enter text and copy to clipboard on exit
local function quick_edit()
  vim.o.titlestring = 'quick-edit'
  vim.g.neovide_opacity = 0.8

  vim.schedule(function()
    vim.cmd.startinsert()
  end)

  local yank_quit = function()
    local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
    local content = table.concat(lines, '\n')

    -- trim whitespace
    content = content:gsub('%s+$', '')

    -- copy to system clipboard
    vim.fn.setreg('+', content)

    vim.cmd('quitall!')
  end

  vim.keymap.set({'n', 'v'}, '<leader>q', yank_quit, {desc = 'Copy everything to clipboard and quit'})
  vim.keymap.set({'i', 'n', 'v'}, '<C-cr>', yank_quit, {desc = 'Copy everything to clipboard and quit'})
end

local function line_endings_as_dos()
  vim.cmd([[
    edit ++ff=dos
    write
  ]])
end

local function line_endings_as_unix()
  vim.cmd([[
    edit ++ff=dos
    setlocal ff=unix
    write
  ]])
end

local function strip_trailing_whitespace()
  vim.cmd(':%s/\\s\\+$//e')
  vim.cmd('nohlsearch')
end

vim.api.nvim_create_user_command(
  'QuickEdit',
  quick_edit,
  {bang = true,
   desc = 'Quickly enter text and copy to clipboard on exit'})
vim.api.nvim_create_user_command(
  'ConvertLineEndingsToDos',
  line_endings_as_dos,
  {bang = true,
   desc = 'Convert line endings in current file to DOS format'})

vim.api.nvim_create_user_command(
  'ConvertLineEndingsToUnix',
  line_endings_as_unix,
  {bang = true,
   desc = 'Convert line endings in current file to Unix format'})

vim.api.nvim_create_user_command(
  'StripTrailingWhitespace',
  strip_trailing_whitespace,
  {bang = true,
   desc = 'Strip trailing whitespace chars in current buffer'})
