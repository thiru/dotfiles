local M = {
  found_rust = nil,
}

local function find_link_destination(node)
  local node_type = node:type()
  if node_type == 'link_destination' or node_type == 'uri_autolink' then
    return node
  end

  for child in node:iter_children() do
    local destination = find_link_destination(child)
    if destination then return destination end
  end
end

local function link_node_text(node)
  local text = vim.treesitter.get_node_text(node, 0)
  if text:sub(1, 1) == '<' and text:sub(-1) == '>' then
    return text:sub(2, -2)
  end
  return text
end

--- Get the Markdown link destination under the cursor, or the cfile as a fallback.
function M.link_at_cursor()
  local ok, node
  if vim.bo.filetype == 'markdown' then
    -- Markdown's inline links live in the markdown_inline parser, not markdown.
    local parser_ok, parser = pcall(vim.treesitter.get_parser, 0, 'markdown_inline')
    if parser_ok then
      pcall(function() parser:parse() end)
      ok, node = pcall(vim.treesitter.get_node, { lang = 'markdown_inline' })
    else
      ok, node = false, nil
    end
  else
    ok, node = pcall(vim.treesitter.get_node)
  end
  if ok then
    while node do
      local node_type = node:type()
      if node_type == 'link_destination' or node_type == 'uri_autolink' then
        return link_node_text(node)
      elseif node_type == 'link' or node_type == 'inline_link' or node_type == 'image' then
        local destination = find_link_destination(node)
        if destination then
          return link_node_text(destination)
        end
      end
      node = node:parent()
    end
  end

  return vim.fn.expand('<cfile>')
end

--- Determine if running in diff mode.
function M.diff_mode()
  return vim.opt.diff:get() or vim.wo.diff or vim.env.VIMDIFF_MODE == '1'
end

--- Detect if we're running Linux.
function M.is_linux()
  return vim.uv.os_uname().sysname == 'Linux'
end

--- Detect if we're running macOS.
function M.is_macos()
  return vim.uv.os_uname().sysname == 'Darwin'
end

--- Detect if we're running Windows.
function M.is_windows()
  return vim.fn.has('win64') ~= 0
end

--- Check if rust is installed (and cache check).
function M.has_rust()
  if M.found_rust ~= nil then
    return M.found_rust
  else
    M.found_rust = vim.fn.executable("rustc") == 1
    return M.found_rust
  end
end

local function visual_selection_marks()
  local orig_cur_pos = vim.fn.getpos('.')

  -- Escape visual mode so '< and '> refer to the current selection.
  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<esc>", true, false, true), 'x', true)
  vim.fn.setpos('.', orig_cur_pos)

  return vim.fn.getpos("'<"), vim.fn.getpos("'>")
end

--- Get visually selected text (char-wise or line-wise).
function M.selected_text()
  local mode = vim.fn.mode()
  local start_pos, end_pos = visual_selection_marks()
  local lines

  if mode == 'V' then
    lines = vim.api.nvim_buf_get_lines(0, math.max(0, start_pos[2] - 1), end_pos[2], false)
  else
    lines = vim.api.nvim_buf_get_text(
      0,
      start_pos[2] - 1,
      start_pos[3] - 1,
      end_pos[2] - 1,
      end_pos[3],
      {}
    )
  end

  return vim.trim(table.concat(lines, ' '))
end

return M
