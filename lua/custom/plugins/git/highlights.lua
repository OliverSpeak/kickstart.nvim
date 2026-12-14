local palette = require 'custom.palette'

-- sonokai links NeogitDiffAdd/Delete to plain Green/Red, so added and removed lines
-- only get a background in the hunk under the cursor. Give them that background everywhere
local function diff_backgrounds()
  for _, kind in ipairs { 'Add', 'Delete' } do
    local base = vim.api.nvim_get_hl(0, { name = 'NeogitDiff' .. kind, link = false })
    local cursor_hunk = vim.api.nvim_get_hl(0, { name = 'NeogitDiff' .. kind .. 'Highlight', link = false })
    vim.api.nvim_set_hl(0, 'NeogitDiff' .. kind, { fg = base.fg, bg = cursor_hunk.bg })
  end
  -- Unchanged lines get a grey block that doesn't match the transparent background. Drop
  -- it, keeping the grey cursor line (NeogitDiffContextCursor) so you can see where you are
  for _, name in ipairs { 'NeogitDiffContext', 'NeogitDiffContextHighlight' } do
    local context = vim.api.nvim_get_hl(0, { name = name, link = false })
    vim.api.nvim_set_hl(0, name, { fg = context.fg })
  end
  -- Hunk headers (@@ -5,3 +5,4 @@) are grey bars too, and the one under the cursor a solid
  -- pink bar with dark text, the loudest thing on screen. Drop the bars and keep their
  -- colours as bold text: grey, white for the hunk the cursor is in, and pink on the
  -- header itself. Bold, as the grey is the theme's comment colour, so plain headers read
  -- as comments (which are italic). A bar's colour moves to the text, so rerunning this
  -- keeps them
  for _, name in ipairs { 'NeogitHunkHeader', 'NeogitHunkHeaderHighlight' } do
    vim.api.nvim_set_hl(0, name, { fg = vim.api.nvim_get_hl(0, { name = name, link = false }).fg, bold = true })
  end
  local header_cursor = vim.api.nvim_get_hl(0, { name = 'NeogitHunkHeaderCursor', link = false })
  vim.api.nvim_set_hl(0, 'NeogitHunkHeaderCursor', { fg = header_cursor.bg or header_cursor.fg, bold = true })
  -- Changed words within a line: neogit's defaults are solid yellow/pink blocks that hide
  -- syntax colours. Instead, move the theme's line background 20% (0x33) towards its
  -- add/remove colour, with no fg so syntax colours show through. Monokai Pro's VS Code
  -- theme layers changed text over changed lines at 10%, but in a terminal that's barely
  -- different from the line (less than the line is from the background), so it's doubled.
  -- delta and Claude Code's theme use the same colours. codediff uses these too (its
  -- char_insert/char_delete in git/codediff.lua)
  local function mix(a, b, amount)
    local channel = function(shift) return math.floor(bit.band(bit.rshift(a, shift), 255) * (1 - amount) + bit.band(bit.rshift(b, shift), 255) * amount + 0.5) end
    return bit.bor(bit.lshift(channel(16), 16), bit.lshift(channel(8), 8), channel(0))
  end
  for kind, theme in pairs { Add = { 'DiffAdd', 'Added' }, Delete = { 'DiffDelete', 'Removed' } } do
    local line = vim.api.nvim_get_hl(0, { name = theme[1], link = false }).bg
    local accent = vim.api.nvim_get_hl(0, { name = theme[2], link = false }).fg
    if line and accent then vim.api.nvim_set_hl(0, 'NeogitDiff' .. kind .. 'Inline', { bg = mix(line, accent, 0x33 / 255) }) end
  end
end
diff_backgrounds()
vim.api.nvim_create_autocmd('ColorScheme', { callback = diff_backgrounds })

-- Switches and options that are on in neogit's popups are purple by default, which barely
-- stands out from the grey of those that are off. Make them the theme's blue (cyan), in
-- bold, which nothing else in the popups uses (headings are green, remotes yellow) and
-- which means active elsewhere too, as tmux's focused pane border. Neogit sets its
-- colours as defaults, so these win, and are reapplied with the theme
local function popup_colours()
  for _, kind in ipairs { 'Switch', 'Option', 'Config' } do
    vim.api.nvim_set_hl(0, 'NeogitPopup' .. kind .. 'Enabled', { fg = palette.blue, bold = true })
  end
end
popup_colours()
vim.api.nvim_create_autocmd('ColorScheme', { callback = popup_colours })
