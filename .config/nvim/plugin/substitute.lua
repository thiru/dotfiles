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

vim.keymap.set('n', 'p<leader>', 'p', {desc = 'Regular paste'})
vim.keymap.set('n', 'p', plugin.operator, {desc = 'Substitute with motion'})
vim.keymap.set('x', 'p', plugin.visual, {desc = 'Substitute in visual mode'})
vim.keymap.set('n', 'pl', plugin.eol, {desc = 'Substitute to end of line'})
vim.keymap.set('n', 'pL', plugin.line, {desc = 'Substitute entire line'})

vim.keymap.set('n', 'px', exchange.operator, {desc = 'Exchange with motion'})
vim.keymap.set('n', 'pxx', exchange.line, {desc = 'Exchange entire line' })
vim.keymap.set('n', 'pxc', exchange.cancel, {desc = 'Exchange cancel'})
