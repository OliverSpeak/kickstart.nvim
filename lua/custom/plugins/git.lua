-- VSCode-style repo-wide diffs and file history. See `:help codediff`
-- Press `q` in a CodeDiff tab to close it, `g?` for its keymaps
vim.pack.add { 'https://github.com/esmuellert/codediff.nvim' }

require('codediff').setup {
  highlights = {
    -- Changed words match Neogit's, set by diff_backgrounds() below. codediff resolves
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
local codediff_tabs = {} -- tabpage -> true while a codediff session is open in it
local function codediff_scrollopt()
  if codediff_tabs[vim.api.nvim_get_current_tabpage()] then
    vim.opt.scrollopt:append 'hor'
  else
    vim.opt.scrollopt:remove 'hor'
  end
end
vim.api.nvim_create_autocmd('User', {
  pattern = 'CodeDiffOpen',
  callback = function(args)
    codediff_tabs[args.data.tabpage] = true
    codediff_scrollopt()
  end,
})
vim.api.nvim_create_autocmd('User', {
  pattern = 'CodeDiffClose',
  callback = function(args)
    codediff_tabs[args.data.tabpage] = nil
    vim.schedule(codediff_scrollopt) -- once the tab has closed and another is current
  end,
})
vim.api.nvim_create_autocmd('TabEnter', { callback = codediff_scrollopt })

vim.keymap.set('n', '<leader>gd', '<cmd>CodeDiff<CR>', { desc = '[G]it [d]iff working tree' })
vim.keymap.set('n', '<leader>gm', '<cmd>CodeDiff origin/HEAD...<CR>', { desc = '[G]it diff branch against [m]ain' })
vim.keymap.set('n', '<leader>gh', '<cmd>CodeDiff history %<CR>', { desc = '[G]it [h]istory of current file' })
vim.keymap.set('n', '<leader>gH', '<cmd>CodeDiff history<CR>', { desc = '[G]it [H]istory of repo' })
vim.keymap.set('v', '<leader>gh', ":'<,'>CodeDiff history<CR>", { desc = '[G]it [h]istory of selected lines' })

-- Diff unsaved changes against the file on disk, for any file, tracked by git or not.
-- Based on `:help :DiffOrig`, but reads the file by path rather than through '#', whose
-- alternate file isn't always set (E499 on a second run). `]c`/`[c` jump between changes.
-- `q` in either panel, or <leader>gs again, closes the saved copy and leaves the edited
-- buffer open with its changes. `q` is only remapped in the edited buffer while the diff
-- is open, so macro recording works again once it closes

local diff_orig_scratch = {} -- edited buffer -> its saved-copy scratch buffer

local function diff_orig_close(buf)
  local scratch = diff_orig_scratch[buf] or (vim.b[buf].diff_orig_source and buf)
  if scratch and vim.api.nvim_buf_is_valid(scratch) then
    vim.api.nvim_buf_delete(scratch, { force = true }) -- BufWipeout below does the cleanup
    return true
  end
  return false
end

local function diff_orig()
  if diff_orig_close(vim.api.nvim_get_current_buf()) then return end

  local orig_buf = vim.api.nvim_get_current_buf()
  local path = vim.api.nvim_buf_get_name(0)
  if vim.bo.buftype ~= '' or vim.fn.filereadable(path) == 0 then
    vim.notify('DiffOrig: this buffer has no saved file to diff against', vim.log.levels.WARN)
    return
  end
  local filetype = vim.bo.filetype
  local orig_win = vim.api.nvim_get_current_win()

  vim.cmd 'leftabove vert new' -- saved version on the left, like codediff
  local scratch = vim.api.nvim_get_current_buf()
  vim.bo[scratch].buftype = 'nofile'
  vim.bo[scratch].bufhidden = 'wipe'
  vim.cmd('silent read ++edit ' .. vim.fn.fnameescape(path))
  vim.cmd 'silent 0delete _'
  vim.bo[scratch].filetype = filetype
  vim.bo[scratch].modifiable = false
  vim.b[scratch].diff_orig_source = orig_buf
  vim.cmd 'diffthis'

  diff_orig_scratch[orig_buf] = scratch
  local close = function() diff_orig_close(orig_buf) end
  for _, buf in ipairs { scratch, orig_buf } do
    vim.keymap.set('n', 'q', close, { buffer = buf, desc = 'Close diff against saved file' })
  end

  -- Closing the edited buffer's window takes the saved copy with it
  local win_closed = vim.api.nvim_create_autocmd('WinClosed', { pattern = tostring(orig_win), once = true, callback = function() vim.schedule(close) end })

  vim.api.nvim_create_autocmd('BufWipeout', {
    buffer = scratch,
    once = true,
    callback = function()
      diff_orig_scratch[orig_buf] = nil
      pcall(vim.api.nvim_del_autocmd, win_closed)
      if vim.api.nvim_buf_is_valid(orig_buf) then pcall(vim.keymap.del, 'n', 'q', { buffer = orig_buf }) end
      if vim.api.nvim_win_is_valid(orig_win) then vim.api.nvim_win_call(orig_win, function() vim.cmd 'diffoff' end) end
    end,
  })

  vim.api.nvim_set_current_win(orig_win)
  vim.cmd 'diffthis'
end
vim.api.nvim_create_user_command('DiffOrig', diff_orig, { desc = 'Diff the buffer against the file on disk' })
vim.keymap.set('n', '<leader>gs', '<cmd>DiffOrig<CR>', { desc = '[G]it diff against [s]aved file (toggle)' })

-- Magit-style git interface: stage, commit, push, branch, rebase. See `:help neogit`
-- Press `?` in the status buffer for its keymaps
vim.pack.add {
  'https://github.com/nvim-lua/plenary.nvim',
  'https://github.com/NeogitOrg/neogit',
}

-- Formats with no tree-sitter parser, highlighted in neogit's diffs with one that reads
-- them correctly. There's no generic parser to fall back on: one that doesn't fit colours
-- worse than none (bash reads keyd's `capslock = overload(hyper, esc)` as a function
-- call), so only formats checked against real files are here, and the rest stay plain
local lookalike_parsers = {
  ghostty = 'ini', -- `key = value` lines and # comments. Opened files use Ghostty's own vim syntax
  tmux = 'bash', -- commands with flags, quoted strings and # comments
}

-- The vue parser reads code only inside <template>, <script> and <style> tags, which a
-- hunk usually starts below, so a hunk from the middle of <script> gets almost nothing
-- coloured. Guess the section from the hunk's lines instead. With section tags, vue if
-- each section in the hunk opens and closes in it; but it reads nothing of a section with
-- only one of its tags in the hunk (<script setup> and imports, or imports and </script>),
-- so then use the parser for whichever section most of the hunk's lines are in. Without,
-- vue for template lines (tags, attributes, {{ }}), which it reads without <template>
-- around them; css if every line is a selector, declaration or }; otherwise script, as
-- typescript, which reads plain JS too. Checked against b2c's .vue hunks
local section_parsers = { template = 'vue', script = 'typescript', style = 'css' }
local function vue_section_parser(source)
  -- Section tags start at the first column (nested <template>s in a template are indented)
  local section, has_tags, one_sided, before_tags = nil, false, false, 0
  local section_lines = { template = 0, script = 0, style = 0 }
  local lines = {}
  for line in source:gmatch '[^\n]+' do
    local opens, closes = line:match '^<(%a+)[%s>]', line:match '^</(%a+)>'
    if section_parsers[opens] then
      has_tags, one_sided, section = true, one_sided or section ~= nil, opens
    elseif section_parsers[closes] then
      if not has_tags then -- the hunk starts inside this section
        section_lines[closes] = before_tags
        one_sided = true
      end
      has_tags, section = true, nil
    elseif vim.trim(line) ~= '' then
      if section then
        section_lines[section] = section_lines[section] + 1
      elseif not has_tags then
        before_tags = before_tags + 1
      end
    end
    local text = vim.trim(line)
    -- Skip blank lines and comments, which are the same in all three
    if text ~= '' and not text:match '^//' and not text:match '^/?%*' and not text:match '^<!%-%-' then table.insert(lines, text) end
  end
  if has_tags then
    if not one_sided and not section then return 'vue' end
    local most = 'template'
    for name, count in pairs(section_lines) do
      if count > section_lines[most] then most = name end
    end
    return section_parsers[most]
  end
  for _, text in ipairs(lines) do
    -- A tag, the end of one, an interpolation, or an attribute: label="...", :prop="...",
    -- @click="...", v-if="..."
    if text:match '^</?%a' or text:match '^/?>' or text:match '^{{' or text:match '^[:@#]?%a[%w%-:.]*="' then return 'vue' end
  end
  for _, text in ipairs(lines) do
    local selector = text:match '{$' and not text:match '[=(]' and not text:match '^%a+%s' and not text:match '^[%w_$]+%s*:%s*{$'
    local declaration = text:match '^%-?%-?%a[%w%-]*%s*:%s*[^,{]+;$'
    if not (selector or declaration or text == '}') then return 'typescript' end
  end
  return #lines > 0 and 'css' or 'typescript'
end

require('neogit').setup {
  diff_viewer = 'codediff', -- open diffs from neogit in codediff rather than diffview
  treesitter_diff_highlight = true, -- syntax highlight code in the status buffer and commit view's diffs
  treesitter = {
    determine_parser = function(lang, source)
      if lookalike_parsers[lang] then return lookalike_parsers[lang] end
      if lang == 'vue' then return vue_section_parser(source) end
      -- JSON hunks are mostly members of an object whose braces are outside the hunk,
      -- which json's highlights leave uncoloured. json_fragment is the json parser with
      -- queries/json_fragment/highlights.scm, which colours those too. Registered on first
      -- use, as nvim-treesitter may still be installing the json parser at startup
      if lang == 'json' then
        if vim.treesitter.language.add 'json_fragment' then return 'json_fragment' end
        local parser = vim.api.nvim_get_runtime_file('parser/json.so', false)[1]
        return parser and vim.treesitter.language.add('json_fragment', { path = parser, symbol_name = 'json' }) and 'json_fragment' or lang
      end
      -- git_config only reads settings under a [section] header, which hunks usually start
      -- below: it takes the value of `key = syntax "#37282c"` for a section name and a
      -- comment. ini reads `key = value` lines anywhere, so use it unless the hunk's first
      -- line that isn't blank or a comment is a header, keeping git_config's colours for
      -- whole sections ([remote "origin"], trailing comments, numbers)
      if lang == 'git_config' then
        for line in source:gmatch '[^\n]+' do
          local text = vim.trim(line)
          if text ~= '' and not text:match '^[#;]' then return text:match '^%[' and lang or 'ini' end
        end
        return lang
      end
      -- Hunks rarely include the file's opening <?php, and the php parser reads everything
      -- before it as HTML, so use php_only unless the hunk's first PHP tag opens PHP
      if lang == 'php' then
        local open, close = source:find('<?', 1, true), source:find('?>', 1, true)
        return (open and (not close or open < close)) and 'php' or 'php_only'
      end
      return lang
    end,
  },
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

-- ignored_settings stops these being saved, but a value saved before (or by an nvim
-- still running the old config) would still load, and could then never be turned off
-- from the popup, since changes to it aren't saved either. So drop any from this
-- project's saved state as it loads. Does nothing if a neogit update moves its state
local ok_state, neogit_state = pcall(require, 'neogit.lib.state')
if ok_state and type(neogit_state.state) == 'table' and type(neogit_state.write) == 'function' then
  local dropped = false
  for _, key in ipairs(require('neogit.config').values.ignored_settings) do
    if neogit_state.state[key] ~= nil then
      neogit_state.state[key] = nil
      dropped = true
    end
  end
  if dropped then neogit_state.write() end
end

-- Neogit refreshes on focus and on changes in .git's top folder, but not the index or the
-- working tree, so edits and staging from another pane only show once you focus it. Reuse
-- codediff's watcher, a native process that watches the whole repo and reports working
-- tree, index, HEAD and ref changes, to refresh the status buffer while it's open. Neogit
-- runs git with --no-optional-locks, so its own refreshes don't set the watcher off again.
-- Both are plugin internals, so this does nothing if an update moves either
local ok_watcher, codediff_watcher = pcall(require, 'codediff.core.watcher')
local ok_status, neogit_status = pcall(require, 'neogit.buffers.status')
if ok_watcher and ok_status and type(codediff_watcher.subscribe) == 'function' and type(neogit_status.instance) == 'function' then
  vim.api.nvim_create_autocmd('FileType', {
    pattern = 'NeogitStatus',
    group = vim.api.nvim_create_augroup('NeogitRepoWatcher', { clear = true }),
    callback = function(ev)
      local status = neogit_status.instance()
      if vim.b[ev.buf].repo_watched or not status or not status.root then return end
      vim.b[ev.buf].repo_watched = true
      local unsubscribe = codediff_watcher.subscribe(status.root, {
        on_refresh = function()
          if status.buffer and vim.api.nvim_buf_is_valid(ev.buf) then status:dispatch_refresh(nil, 'repo watcher') end
        end,
      })
      vim.api.nvim_create_autocmd('BufWipeout', { buffer = ev.buf, once = true, callback = function() unsubscribe() end })
    end,
  })
end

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

-- Syntax and word highlighting in neogit's diffs has no size limit and reruns on every
-- render, so big generated files (lockfiles, built assets) take seconds to expand: about
-- 70ms of highlighting per 1000 diff lines. Minified files are worse: the word diff on one
-- changed 400KB line takes 16s. Skip it for files with over 2000 lines of diff or any line
-- over 10000 characters, which keep plain red/green. Hand-written files stay under these
-- (the longest lines found are Blade emails and SVG components, under 6000), while
-- minified bundles mostly run to 20000+. Neogit has no option for this, so this wraps its
-- internal highlighter and does nothing if a neogit update moves it. Regions come one per
-- hunk, so they're totalled per file
local max_highlighted_diff_lines = 2000
local max_highlighted_line_length = 10000
local ok, diff_highlights = pcall(require, 'neogit.lib.diff_highlights')
if ok and type(diff_highlights.apply) == 'function' then
  local apply = diff_highlights.apply
  diff_highlights.apply = function(buf, regions)
    local lines_per_file, too_big = {}, {}
    for _, region in ipairs(regions) do
      local file = region.filepath
      lines_per_file[file] = (lines_per_file[file] or 0) + region.last_line - region.first_line
      if lines_per_file[file] > max_highlighted_diff_lines then too_big[file] = true end
      if not too_big[file] then
        for _, line in ipairs(buf:get_lines(region.first_line, region.last_line, false)) do
          if #line > max_highlighted_line_length then
            too_big[file] = true
            break
          end
        end
      end
    end
    return apply(buf, vim.tbl_filter(function(region) return not too_big[region.filepath] end, regions))
  end
end

-- Deleting a branch warns "contains unmerged commits!" without saying merged into what.
-- It checks against the `neogit.baseBranch` git config (else master/main), not the current
-- branch, so a branch merged into development still warns while compared with main. Name
-- the base branch in the warning. This is a copy of neogit's branch.delete with only the
-- message changed. Neogit has no option for it, so this does nothing if an update moves it
local ok_branch, neogit_branch = pcall(require, 'neogit.lib.git.branch')
if
  ok_branch
  and type(neogit_branch.delete) == 'function'
  and type(neogit_branch.is_unmerged) == 'function'
  and type(neogit_branch.base_branch) == 'function'
then
  neogit_branch.delete = function(name)
    local git = require 'neogit.lib.git'
    local input = require 'neogit.lib.input'
    local base = neogit_branch.base_branch()
    local result
    if neogit_branch.is_unmerged(name, base) then
      local message = ("'%s' has commits that aren't in '%s'! Are you sure you want to delete it?"):format(name, base or '?')
      if input.get_permission(message) then result = git.cli.branch.delete.force.name(name).call { await = true } end
    else
      result = git.cli.branch.delete.name(name).call { await = true }
    end
    return result and result:success() or false
  end
end

-- Neogit's telescope pickers (checkout, delete, merge...) list branches as plain text, so
-- origin/foo looks the same as a local branch. Colour the remote prefix (`origin/`) like
-- the status buffer does (NeogitRemote). The picker takes its options before neogit's own,
-- so a `finder` set here replaces the plain one. find_async wraps find when it's loaded, so
-- it's rewrapped too. Does nothing if a neogit update moves these
local ok_finder, neogit_finder = pcall(require, 'neogit.lib.finder')
local ok_async, neogit_async = pcall(require, 'neogit.lib.async')
if ok_finder and ok_async and type(neogit_finder.find) == 'function' and type(neogit_async.wrap) == 'function' then
  local find = neogit_finder.find
  neogit_finder.find = function(self, on_select)
    if self.opts.finder == nil and require('neogit.config').check_integration 'telescope' then
      local ok_remotes, remotes = pcall(function() return require('neogit.lib.git').remote.list() end)
      local is_remote = {}
      for _, remote in ipairs(ok_remotes and remotes or { 'origin' }) do
        is_remote[remote] = true
      end
      local string_entry = require('telescope.make_entry').gen_from_string {}
      self.opts.finder = require('telescope.finders').new_table {
        results = self.entries,
        entry_maker = function(line)
          local entry = string_entry(line)
          local remote = type(line) == 'string' and line:match '^([^/]+)/.'
          if remote and is_remote[remote] then entry.display = function() return line, { { { 0, #remote + 1 }, 'NeogitRemote' } } end end
          return entry
        end,
      }
    end
    return find(self, on_select)
  end
  neogit_finder.find_async = neogit_async.wrap(neogit_finder.find, 2)
end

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
  -- char_insert/char_delete above)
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
    vim.api.nvim_set_hl(0, 'NeogitPopup' .. kind .. 'Enabled', { fg = vim.g.sonokai_colors_override.blue[1], bold = true })
  end
end
popup_colours()
vim.api.nvim_create_autocmd('ColorScheme', { callback = popup_colours })

vim.keymap.set('n', '<leader>gg', '<cmd>Neogit<CR>', { desc = '[G]it status (Neo[g]it)' })
vim.keymap.set('n', '<leader>gc', '<cmd>Neogit commit<CR>', { desc = '[G]it [c]ommit' })

-- Open the commit that last changed the cursor line in codediff, diffed against its parent:
-- every file it touched, in the history view (like <leader>gh) narrowed to that one commit,
-- so its subject, author and date show above the files. Codediff never shows the message
-- body; <leader>hb does. The SHA comes from gitsigns' inline blame (current_line_blame in
-- init.lua), which keeps it in a buffer variable for the cursor line. Uncommitted lines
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

require('which-key').add {
  { '<leader>g', group = '[G]it', mode = { 'n', 'v' } },
}
