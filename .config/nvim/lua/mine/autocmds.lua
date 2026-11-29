--- Highlight yanked text briefly.
local function highlight_on_yank()
  local group = vim.api.nvim_create_augroup('YankHighlight', { clear = true })
  vim.api.nvim_create_autocmd('TextYankPost', {
    callback = function()
      vim.hl.on_yank()
    end,
    group = group,
    pattern = '*',
  })
end

--- Show whitespace chars outside insert mode and in appropriate buffers.
local function maybe_show_listchars()
  local group = vim.api.nvim_create_augroup('maybe-show-listchars', { clear = true })

  local should_show_listchars = function()
    if not vim.opt.diff:get()
      and vim.bo.buftype ~= 'help'
      and vim.bo.buftype ~= 'nofile'
      and vim.bo.buftype ~= 'terminal'
    then
      vim.wo.list = true
    end
  end

  vim.api.nvim_create_autocmd('WinEnter', {
    desc = 'Show whitespace chars for appropriate buffers',
    pattern = '*',
    group = group,
    callback = should_show_listchars,
  })

  vim.api.nvim_create_autocmd('InsertEnter', {
    desc = 'Hide whitespace (listchars) while editing',
    pattern = '*',
    group = group,
    command = ':set nolist',
  })

  vim.api.nvim_create_autocmd('InsertLeave', {
    desc = 'Show whitespace chars for appropriate buffers',
    pattern = '*',
    group = group,
    callback = should_show_listchars,
  })
end

highlight_on_yank()
maybe_show_listchars()
