vim.pack.add({{
  name = 'substitute',
  src = 'https://github.com/gbprod/substitute.nvim',
}})

local plugin = require('substitute')
plugin.setup()

vim.keymap.set('n', '<localleader>p', plugin.operator, {desc = 'Substitute with motion'})
vim.keymap.set('x', '<localleader>p', plugin.visual, {desc = 'Substitute in visual mode'})
vim.keymap.set('n', '<localleader>pp', plugin.line, {desc = 'Substitute line'})
vim.keymap.set('n', '<localleader>P', plugin.eol, {desc = 'Substitute to end of line'})
