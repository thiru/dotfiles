local u = require('mine.utils')
local c = require('mine.constants')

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
  neovide_term_opacity = u.is_linux() and c.terminal_opacity_override or c.opacity_default,
  neovide_non_term_opacity = c.opacity_default,
})
