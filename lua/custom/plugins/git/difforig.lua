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
  local previous_q = vim.fn.maparg('q', 'n', false, true)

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
      if vim.api.nvim_buf_is_loaded(orig_buf) then
        vim.api.nvim_buf_call(orig_buf, function()
          -- Leave any mapping installed while the diff was open alone.
          if vim.fn.maparg('q', 'n', false, true).callback ~= close then return end
          vim.keymap.del('n', 'q', { buffer = orig_buf })
          if previous_q.buffer == 1 then vim.fn.mapset('n', false, previous_q) end
        end)
      end
      if vim.api.nvim_win_is_valid(orig_win) then vim.api.nvim_win_call(orig_win, function() vim.cmd 'diffoff' end) end
    end,
  })

  vim.api.nvim_set_current_win(orig_win)
  vim.cmd 'diffthis'
end
vim.api.nvim_create_user_command('DiffOrig', diff_orig, { desc = 'Diff the buffer against the file on disk' })
vim.keymap.set('n', '<leader>gs', '<cmd>DiffOrig<CR>', { desc = '[G]it diff against [s]aved file (toggle)' })
