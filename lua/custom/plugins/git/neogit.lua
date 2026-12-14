-- Magit-style git interface: stage, commit, push, branch, rebase. See `:help neogit`
-- Press `?` in the status buffer for its keymaps
vim.pack.add { 'https://github.com/NeogitOrg/neogit' }

require('neogit').setup {
  diff_viewer = 'codediff', -- open diffs from neogit in codediff rather than diffview
  treesitter_diff_highlight = true, -- syntax highlight code in the status buffer and commit view's diffs
  treesitter = { determine_parser = require 'custom.plugins.git.parsers' },
  disable_hint = true, -- no "Hint: <tab> toggle | s stage…" line at the top; `?` lists the keys
  -- Nerd Font chevrons, closed then open, rather than > and v, and on hunks too (none by
  -- default)
  signs = {
    hunk = { '\u{f460}', '\u{f47c}' },
    item = { '\u{f460}', '\u{f47c}' },
    section = { '\u{f460}', '\u{f47c}' },
  },
  -- Neogit remembers popup switches per project, which suits display preferences (graph,
  -- autostash) but not switches that are easy to forget are on and quietly
  -- change what happens. Those last only for the popup they're set in. Neogit already
  -- never remembers force push/pull, pull --rebase or empty commits
  ignored_settings = {
    -- Log filters, which hide commits. "Follow renames" (-f) only works with a log of one
    -- file: left on, every other log is empty, as git refuses (--follow requires exactly
    -- one pathspec)
    'NeogitLogPopup--follow',
    'NeogitLogPopup--author',
    'NeogitLogPopup--grep',
    'NeogitLogPopup--invert-grep',
    'NeogitLogPopup--G',
    'NeogitLogPopup--S',
    'NeogitLogPopup--L',
    'NeogitLogPopup--since',
    'NeogitLogPopup--until',
    'NeogitLogPopup--', -- limit to files
    'NeogitLogPopup--no-merges', -- the log doesn't say merges are hidden, so searches miss them
    -- Commit switches that change every later commit: another author, skipped hooks,
    -- committing everything modified rather than what's staged
    'NeogitCommitPopup--author',
    'NeogitCommitPopup--no-verify',
    'NeogitCommitPopup--all',
    'NeogitCommitPopup--reuse-message',
    'NeogitCommitPopup--reset-author',
    -- A dry run push does nothing; no-verify skips hooks
    'NeogitPushPopup--dry-run',
    'NeogitPushPopup--no-verify',
    'NeogitRebasePopup--no-verify',
  },
}

-- Neogit turns wrapping off in all its buffers, so long commit messages (dotfiles' are one
-- long sentence) and diff lines run off the side. Wrap them in the commit view, which
-- opens in its own split. Not in the log, where wrapped subjects would break up the graph,
-- or the status buffer. Neogit sets the filetype after turning wrap off, so this wins.
-- Lines break between words, and continued rows line up under the text after a diff
-- line's +/- and indentation (or a message's `- ` bullet): breakindent alone measures
-- indentation from the start of the line, so would ignore it on + and - lines
vim.api.nvim_create_autocmd('FileType', {
  pattern = 'NeogitCommitView',
  callback = function()
    vim.opt_local.wrap = true
    vim.opt_local.linebreak = true
    vim.opt_local.breakindent = true
    vim.opt_local.formatlistpat = [[^[-+ ]\s*]]
    vim.opt_local.breakindentopt = 'list:-1'
  end,
})

vim.keymap.set('n', '<leader>gg', '<cmd>Neogit<CR>', { desc = '[G]it status (Neo[g]it)' })
vim.keymap.set('n', '<leader>gc', '<cmd>Neogit commit<CR>', { desc = '[G]it [c]ommit' })
