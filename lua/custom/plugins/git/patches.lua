-- These integrations use plugin internals. Recheck them when updating Neogit
-- (cfc69008) or CodeDiff (5e9cbc13). Load after both plugins have run setup.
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
        on_error = vim.schedule_wrap(function(err)
          if not vim.api.nvim_buf_is_valid(ev.buf) then return end
          vim.notify_once(('Neogit live refresh failed for %s: %s'):format(status.root, err), vim.log.levels.WARN)
        end),
      })
      vim.api.nvim_create_autocmd('BufWipeout', { buffer = ev.buf, once = true, callback = function() unsubscribe() end })
    end,
  })
end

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
