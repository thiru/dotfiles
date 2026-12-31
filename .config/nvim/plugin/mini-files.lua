local u = require('mine.utils')

if u.diff_mode() then return end

vim.pack.add({'https://github.com/nvim-mini/mini.files'})

local plugin = require('mini.files')

plugin.setup({
  mappings = {
    go_in = '<Right>',
    go_out = '<Left>',
    synchronize = '<C-s>',
  },
  options = {
    permanent_delete = true,
    use_as_default_explorer = true,
  },
  windows = {
    preview = true,
  },
})

require('mine.mini_files').setup(plugin)

