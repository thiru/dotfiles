vim.pack.add({{
  name = 'substitute',
  src = 'https://github.com/gbprod/substitute.nvim',
}})

local plugin = require('substitute')
local modifiers = require('substitute.modifiers')
plugin.setup({
  -- HACK: plugin doesn't properly handle setting modifiers
  modifiers = modifiers.build({ 'trim' }),
})

local exchange = require('substitute.exchange')

vim.keymap.set('n', '<localleader>s', plugin.operator, {desc = 'Substitute with motion'})
vim.keymap.set('x', '<localleader>s', plugin.visual, {desc = 'Substitute in visual mode'})
vim.keymap.set('n', '<localleader>sl', plugin.eol, {desc = 'Substitute to end of line'})
vim.keymap.set('n', '<localleader>sL', plugin.line, {desc = 'Substitute entire line'})

vim.keymap.set('n', '<localleader>sx', exchange.operator, {desc = 'Exchange with motion'})
vim.keymap.set('n', '<localleader>sxx', exchange.line, {desc = 'Exchange entire line' })
vim.keymap.set('n', '<localleader>sxc', exchange.cancel, {desc = 'Exchange cancel'})
