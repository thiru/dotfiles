-- Shared user-configurable defaults.
return {
  font_family_default = 'Maple Mono NL NF CN',
  font_size_default = 15,
  opacity_default = 1.0,
  opacity_step = 0.05,
  scale_factor_delta_default = 1.025,
  terminal_opacity_override = vim.env.NEOVIM_TERM_OPACITY or 0.95,
}
