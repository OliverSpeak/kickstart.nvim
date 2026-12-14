-- Line length guide that only appears while a line in the file goes past it. Widths match
-- what each formatter enforces; a project's .editorconfig max_line_length wins over these.
-- Only real files get it (empty 'buftype'): plugin UIs like Neogit, codediff, oil and the
-- start screen all set a buftype, so none of them need listing. See `:help 'colorcolumn'`
local default_width = 80 -- prettier's default printWidth, for JS / TS / Vue / Svelte / CSS
local widths = {
  php = 120, -- PSR-12, which pint follows
  blade = 120, -- blade-formatter's default wrap
  lua = 160, -- column_width in .stylua.toml
  gitcommit = 72, -- git's convention for commit message bodies
}
local skip_filetypes = { text = true, markdown = true, csv = true, tsv = true } -- prose and data, where long lines are normal
-- Logs too, by name as nvim gives them no filetype: nobody wraps their lines, and they can
-- be large enough that checking every line on each change (or reload as one grows) is slow
local function skipped(buf) return skip_filetypes[vim.bo[buf].filetype] or vim.api.nvim_buf_get_name(buf):match '%.log$' end

local function width(buf)
  if vim.bo[buf].buftype ~= '' or skipped(buf) then return end
  local config = vim.b[buf].editorconfig
  local limit = config and config.max_line_length
  if limit == 'off' then return end
  return tonumber(limit) or widths[vim.bo[buf].filetype] or default_width
end

local function display(buf, column)
  for _, win in ipairs(vim.fn.win_findbuf(buf)) do
    if vim.wo[win].colorcolumn ~= column then vim.wo[win].colorcolumn = column end
  end
end

-- Reuse the result across splits. Replacing the entry also cancels any older scan.
local checks = {}
local function update(args)
  local buf = args.buf
  local limit = width(buf)
  if not limit then
    checks[buf] = nil
    display(buf, '')
    return
  end

  local tick = vim.api.nvim_buf_get_changedtick(buf)
  local previous = checks[buf]
  if previous and previous.tick == tick and previous.limit == limit then
    display(buf, previous.column)
    return
  end

  local check = { tick = tick, limit = limit, column = previous and previous.column or '' }
  checks[buf] = check
  local first = 0
  local count = vim.api.nvim_buf_line_count(buf)
  local function scan()
    if checks[buf] ~= check or not vim.api.nvim_buf_is_loaded(buf) or vim.api.nvim_buf_get_changedtick(buf) ~= tick then return end
    local last = math.min(first + 1000, count)
    -- Use this buffer's tab settings even if the user has switched windows.
    local overflow = vim.api.nvim_buf_call(buf, function()
      for _, line in ipairs(vim.api.nvim_buf_get_lines(buf, first, last, false)) do
        if vim.fn.strdisplaywidth(line) > limit then return true end
      end
      return false
    end)
    if not overflow and last < count then
      first = last
      vim.defer_fn(scan, 1)
      return
    end
    check.column = overflow and tostring(limit) or ''
    display(buf, check.column)
  end

  if args.event == 'TextChanged' or args.event == 'TextChangedI' then
    vim.defer_fn(scan, 300)
  else
    scan()
  end
end

local group = vim.api.nvim_create_augroup('LineLengthGuide', {})
vim.api.nvim_create_autocmd({ 'BufWinEnter', 'WinEnter', 'FileType', 'TextChanged', 'TextChangedI' }, { group = group, callback = update })
vim.api.nvim_create_autocmd('BufUnload', {
  group = group,
  callback = function(args) checks[args.buf] = nil end,
})
