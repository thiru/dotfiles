local u = require('mine.utils')

if u.diff_mode() then return end

vim.pack.add({'https://github.com/nvim-mini/mini.files'})

local plugin = require('mini.files')

plugin.setup({
  mappings = {
    go_in = '<C-l>',
    go_in_plus = '<CR>',
    go_out = '<C-h>',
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
