-- VSCode-style repo-wide diffs and file history. See `:help codediff`
-- Press `q` in a CodeDiff tab to close it, `g?` for its keymaps
vim.pack.add { 'https://github.com/esmuellert/codediff.nvim' }

require('codediff').setup {
  highlights = {
    -- Changed words match Neogit's, set by git/highlights.lua. codediff resolves
    -- these when its plugin file loads and on ColorScheme, both after that has run
    char_insert = 'NeogitDiffAddInline',
    char_delete = 'NeogitDiffDeleteInline',
  },
  diff = {
    filler_text = '', -- blank alignment rows instead of ╱╱╱ hatching
    highlight_added_deleted_files = true, -- tint whole new or deleted files green or red
    -- Hide unchanged code, showing only the changes with 3 lines of context, like
    -- GitHub's diff view, so there's less to scroll through. `gc` shows the whole file
    compact = true,
    -- ]c/[c carry on into the next or previous file, so one key steps through every change
    cycle_hunks_across_files = true,
  },
  explorer = {
    line_stats = { enabled = true }, -- +added -removed line counts beside each file
    -- File list in a 15-line panel along the bottom rather than a 40-column sidebar, so
    -- the diff gets the full width. Matches the history view's default
    position = 'bottom',
  },
}

-- Side by side needs about 80 columns a side (the file list is along the bottom, so it
-- takes no width), which nvim doesn't get beside Claude in cook's tmux split. When
-- narrower, open diffs inline (one pane, like GitHub's unified view). Checked on resize,
-- so zooming the tmux pane (prefix z) before opening a diff gets side by side. `t` in a
-- diff toggles it
local function codediff_layout() require('codediff.config').options.diff.layout = vim.o.columns >= 160 and 'side-by-side' or 'inline' end
codediff_layout()
vim.api.nvim_create_autocmd('VimResized', { callback = codediff_layout })

-- Scroll side-by-side panes sideways together (zl/zL/zh/zH, or the cursor running off the
-- edge), since codediff turns wrapping off for long lines. Panes are scroll-bound, but nvim
-- only syncs sideways when 'scrollopt' has "hor", which codediff doesn't add (:diffthis
-- does). 'scrollopt' is global, and "hor" everywhere would also scroll gitsigns' blame
-- panel off its hashes, so it's on only while a codediff tab is the current tab
--
-- Review later: this should be codediff's job, and was. Its issue #359 (sideways scroll not
-- synced) was closed as fixed in Sept 2026 by a custom scroll engine (#471, #549), but
-- #557 (10 Sept) dropped that engine for native scrollbind without adding "hor", so it
-- broke again; v4.0.8 still has it broken while #359 still reads as fixed. Once codediff
-- adds "hor" itself (check: one pane's `20zl` moves both with this block removed), delete
-- this. Until then it's harmless alongside a fix, as both set the same value
local function codediff_scrollopt()
  if require('codediff').get_session() then
    vim.opt.scrollopt:append 'hor'
  else
    vim.opt.scrollopt:remove 'hor'
  end
end
vim.api.nvim_create_autocmd('User', { pattern = 'CodeDiffOpen', callback = codediff_scrollopt })
-- CodeDiffClose fires before the session is removed.
vim.api.nvim_create_autocmd('User', { pattern = 'CodeDiffClose', callback = vim.schedule_wrap(codediff_scrollopt) })
vim.api.nvim_create_autocmd('TabEnter', { callback = codediff_scrollopt })

-- Match CodeDiff's repository choice. Use only local refs, so this also works offline.
local function diff_branch()
  local cwd = vim.fs.root(0, '.git') or vim.fn.getcwd()
  local candidates = { 'refs/remotes/origin/main', 'refs/remotes/origin/master', 'refs/heads/main', 'refs/heads/master' }
  local cmd = { 'git', 'for-each-ref', '--format=%(refname)', 'refs/remotes/*/HEAD' }
  local result = vim.system(vim.list_extend(cmd, candidates), { cwd = cwd, text = true }):wait()
  if result.code ~= 0 then return vim.notify(vim.trim(result.stderr), vim.log.levels.WARN) end

  local refs, defaults = {}, {}
  for ref in result.stdout:gmatch '[^\n]+' do
    refs[ref] = true
    if ref:match '/HEAD$' then table.insert(defaults, ref) end
  end
  local base = 'refs/remotes/origin/HEAD'
  if not refs[base] then base = #defaults == 1 and defaults[1] or vim.iter(candidates):find(function(ref) return refs[ref] end) end
  if not base then return vim.notify('No default branch found. Choose one with :CodeDiff <branch>...', vim.log.levels.WARN) end
  vim.cmd.CodeDiff { args = { base .. '...' }, magic = { file = false } }
end

vim.keymap.set('n', '<leader>gd', '<cmd>CodeDiff<CR>', { desc = '[G]it [d]iff working tree' })
vim.keymap.set('n', '<leader>gm', diff_branch, { desc = '[G]it diff from [m]erge base with default branch' })
vim.keymap.set('n', '<leader>gh', '<cmd>CodeDiff history %<CR>', { desc = '[G]it [h]istory of current file' })
vim.keymap.set('n', '<leader>gH', '<cmd>CodeDiff history<CR>', { desc = '[G]it [H]istory of repo' })
vim.keymap.set('x', '<leader>gh', ':CodeDiff history<CR>', { desc = '[G]it [h]istory of selected lines' })

-- Open the commit that last changed the cursor line in codediff, diffed against its parent:
-- every file it touched, in the history view (like <leader>gh) narrowed to that one commit,
-- so its subject, author and date show above the files. Codediff never shows the message
-- body; <leader>hb does. The SHA comes from gitsigns' inline blame (current_line_blame in
-- git/gitsigns.lua), which keeps it in a buffer variable for the cursor line. Uncommitted lines
-- blame to an all-zero SHA, and a root commit has no parent to diff. The SHA is shortened
-- because codediff prints the range in the history panel's title
vim.keymap.set('n', '<leader>gb', function()
  local blame = vim.b.gitsigns_blame_line_dict
  if not blame then return vim.notify('No blame for this line yet', vim.log.levels.WARN) end
  local sha = blame.sha:sub(1, 12)
  if sha:match '^0+$' then return vim.notify('This line is not committed yet', vim.log.levels.WARN) end
  local dir = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ':h')
  if vim.system({ 'git', 'rev-parse', '--verify', '--quiet', sha .. '^' }, { cwd = dir }):wait().code ~= 0 then
    return vim.notify(sha:sub(1, 7) .. ' is a root commit, with no parent to diff against', vim.log.levels.WARN)
  end
  vim.cmd(('CodeDiff history %s^..%s'):format(sha, sha))
end, { desc = '[G]it [b]lame: diff commit for this line' })
