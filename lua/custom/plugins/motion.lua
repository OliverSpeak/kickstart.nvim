-- Getting around a file without counting lines

-- flash: type a character or two of where you want to go and every match on screen,
-- in every split, gets a label; press the label to jump there. Labels are never the
-- next letter you'd type, so typing more narrows the matches instead. It also
-- improves f/F/t/T: they work across lines, highlight every target, and pressing f
-- again goes to the next one. All of these work after an operator too, e.g.
-- `d s re <label>` deletes up to that `re`. mini.surround is on gs so that s is free
-- (see textobjects.lua). See `:help flash.nvim.txt`
vim.pack.add { 'https://github.com/folke/flash.nvim' }
local flash = require 'flash'
flash.setup {}

-- Only the labels get a coloured block, so the eye goes straight to them. By default
-- the matched text sits on a bright green block (Search) right beside the yellow
-- label, and the two compete. Matches are bold white text instead, which still
-- stands out because flash greys the rest of the screen. Set again on ColorScheme,
-- since loading a colorscheme clears these
local palette = require 'custom.palette'
local function flash_highlights()
  vim.api.nvim_set_hl(0, 'FlashMatch', { fg = palette.fg, bold = true })
  vim.api.nvim_set_hl(0, 'FlashCurrent', { link = 'FlashMatch' })
  vim.api.nvim_set_hl(0, 'FlashLabel', { fg = palette.label_fg, bg = palette.yellow, bold = true })
end
flash_highlights()
vim.api.nvim_create_autocmd('ColorScheme', { callback = flash_highlights })

vim.keymap.set({ 'n', 'x', 'o' }, 's', flash.jump, { desc = 'Flash jump' })
-- Labels the treesitter nodes around the cursor (expression, argument, block,
-- function, ...) at both ends, e.g. `v S <label>` selects a whole function
vim.keymap.set({ 'n', 'x', 'o' }, 'S', flash.treesitter, { desc = 'Flash select code block' })

-- Counted j/k (e.g. 12j) go in the jumplist, so ctrl+o comes back from them, which
-- Vim only does for bigger motions. Without a count they move by screen line, so
-- they don't skip over the rest of a wrapped line
local function counted(key)
  return function() return vim.v.count > 1 and "m'" .. vim.v.count .. key or 'g' .. key end
end
vim.keymap.set({ 'n', 'x' }, 'j', counted 'j', { expr = true, desc = 'Down (counted jumps go in the jumplist)' })
vim.keymap.set({ 'n', 'x' }, 'k', counted 'k', { expr = true, desc = 'Up (counted jumps go in the jumplist)' })

-- Reopen files where you left off, which Neovim remembers but doesn't go back to. Not git's
-- own files, like commit messages, which start afresh each time. They're spotted by path, as
-- the filetype may not be set yet. Only on a buffer's first read, as `:e` and reloading a
-- file changed elsewhere read it again and should leave the cursor alone. Anything that
-- opens a file at a line (grep, go to definition, sessions) moves the cursor after this.
-- See `:help restore-cursor`
vim.api.nvim_create_autocmd('BufReadPost', {
  group = vim.api.nvim_create_augroup('RestoreCursor', {}),
  callback = function(args)
    if vim.b[args.buf].cursor_restored then return end
    vim.b[args.buf].cursor_restored = true
    if vim.wo.diff or vim.api.nvim_buf_get_name(args.buf):find('/.git/', 1, true) then return end
    local mark = vim.api.nvim_buf_get_mark(args.buf, '"')
    if mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count(args.buf) then pcall(vim.api.nvim_win_set_cursor, 0, mark) end
  end,
})
