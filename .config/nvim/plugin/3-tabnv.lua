local u = require('mine.utils')
local globals = require('mine.globals')

local local_dir = vim.fn.stdpath("config") .. '/pack/mine/opt/tabnv.nvim'

if vim.fn.isdirectory(local_dir) == 1 then
  vim.cmd.packadd('tabnv.nvim')
else
  vim.pack.add({{
    name = 'tabnv',
    src = 'https://github.com/thiru/tabnv.nvim',
  }})
end

require('tabnv').setup({
  neovide_term_opacity = u.is_linux() and globals.terminal_opacity_override or globals.opacity_default,
  neovide_non_term_opacity = globals.opacity_default,
})
