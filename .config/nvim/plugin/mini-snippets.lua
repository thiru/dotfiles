local u = require('mine.utils')

if u.diff_mode() then return end

vim.pack.add({'https://github.com/nvim-mini/mini.snippets'})
local plugin = require('mini.snippets')
local gen_loader = plugin.gen_loader

plugin.setup({
  snippets = { gen_loader.from_lang() },
  mappings = { expand = '<C-space>' },
})
