local local_dir = vim.fn.stdpath("config") .. '/pack/mine/opt/tabnv.nvim'

vim.pack.add({ 'https://github.com/nvim-lualine/lualine.nvim' })

if vim.fn.isdirectory(local_dir) == 1 then
  vim.cmd.packadd('tabnv.nvim')
else
  vim.pack.add({{
    name = 'tabnv',
    src = 'https://github.com/thiru/tabnv.nvim',
  }})
end

require('tabnv').setup()
