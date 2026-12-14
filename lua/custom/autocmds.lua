vim.api.nvim_create_autocmd('TextYankPost', {
  desc = 'Highlight when yanking (copying) text',
  group = vim.api.nvim_create_augroup('kickstart-highlight-yank', { clear = true }),
  callback = function() (vim.hl.hl_op or vim.hl.on_yank)() end,
})

-- `q` closes the command-line window (`q:`, `q/`, `q?`), which is usually opened by
-- accident: `q:` for `:q`, or `:` straight after `q` to record a macro. Recording a
-- macro there is no use, and `:q` is the only other way out, as <Esc> in Normal mode
-- doesn't close it. See `:help cmdwin`
vim.api.nvim_create_autocmd('CmdwinEnter', {
  desc = 'Close the command-line window with q',
  group = vim.api.nvim_create_augroup('cmdwin-close-q', { clear = true }),
  callback = function(args) vim.keymap.set('n', 'q', '<cmd>quit<CR>', { buf = args.buf, nowait = true, desc = 'Close the command-line window' }) end,
})
