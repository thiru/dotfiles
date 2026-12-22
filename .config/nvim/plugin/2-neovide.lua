--- Neovide config
---
--- NOTE: there are no vim.pack calls here
--- This is used merely to setup Neovide including adding some user commands and keymaps

local c = require('mine.constants')

-- local padding = 400
-- vim.g.neovide_padding_top = padding
-- vim.g.neovide_padding_bottom = padding
-- vim.g.neovide_padding_right = padding
-- vim.g.neovide_padding_left = padding

-- just need this in macos
vim.g.neovide_hide_mouse_when_typing = true

-- make the progress bar animation finish faster (higher => faster)
vim.g.neovide_progress_bar_animation_speed = 400.0

-- make the progress bar disappear faster
vim.g.neovide_progress_bar_hide_delay = 0.1

local function print_opacity(old_value)
  local new_value = vim.g.neovide_opacity
  if old_value ~= new_value then
    vim.notify('Opacity changed: ' .. old_value .. ' -> ' .. new_value)
  end
end

local function set_default_opacity()
  if vim.tbl_contains(vim.v.argv, '+TabnvStart') then
    vim.g.neovide_opacity = c.terminal_opacity_override
  else
    vim.g.neovide_opacity = c.opacity_default
  end
end

local function reset_opacity()
  local old_value = vim.g.neovide_opacity
  set_default_opacity()
  print_opacity(old_value)
end

local function inc_opacity()
  local old_value = vim.g.neovide_opacity
  vim.g.neovide_opacity = math.min(vim.g.neovide_opacity + c.opacity_step, 1)
  print_opacity(old_value)
end

local function dec_opacity()
  local old_value = vim.g.neovide_opacity
  vim.g.neovide_opacity = math.max(vim.g.neovide_opacity - c.opacity_step, 0)
  print_opacity(old_value)
end

local function scale_factor_update(delta)
  vim.g.neovide_scale_factor = vim.g.neovide_scale_factor * delta
end

local function scale_factor_reset()
  vim.g.neovide_scale_factor = 1.0
end

if vim.g.neovide then
  vim.g.neovide_scale_factor = 1.0
  set_default_opacity()
end

vim.api.nvim_create_user_command(
  'NeovideOpacityDec',
  dec_opacity,
  {bang = true, desc = 'Decrement Neovide opacity'}
)

vim.api.nvim_create_user_command(
  'NeovideOpacityInc',
  inc_opacity,
  {bang = true, desc = 'Increment Neovide opacity'}
)

vim.api.nvim_create_user_command(
  'NeovideOpacityReset',
  reset_opacity,
  {bang = true, desc = 'Reset Neovide opacity to default setting'}
)

-- Opacity
vim.keymap.set({'i', 'n', 't', 'v'}, '<A-=>', '<cmd>:NeovideOpacityInc<CR>', {desc='Increase opacity'})
vim.keymap.set({'i', 'n', 't', 'v'}, '<A-->', '<cmd>:NeovideOpacityDec<CR>', {desc='Decrease opacity'})
vim.keymap.set({'i', 'n', 't', 'v'}, '<A-0>', '<cmd>:NeovideOpacityReset<CR>', {desc='Reset opacity'})

-- Scale Factor
vim.keymap.set({'i', 'n', 't', 'v'}, '<C-=>', function() scale_factor_update(c.scale_factor_delta_default) end, {desc='Increase scale factor'})
vim.keymap.set({'i', 'n', 't', 'v'}, '<C-->', function() scale_factor_update(1 / c.scale_factor_delta_default) end, {desc='Decrease scale factor'})
vim.keymap.set({'i', 'n', 't', 'v'}, '<C-BS>', scale_factor_reset, {desc='Reset scale factor'})
