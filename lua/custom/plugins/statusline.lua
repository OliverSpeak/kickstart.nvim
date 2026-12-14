-- Statusline with powerline-style pointed edges (needs a Nerd Font)
-- Replaces kickstart's mini.statusline. See `:help lualine.txt`

-- Both lualine's 'auto' theme and modicator read colors from the colorscheme,
-- and custom plugin files load in no fixed order, so load it first
require 'custom.plugins.colorscheme'

vim.pack.add { 'https://github.com/nvim-lualine/lualine.nvim' }

-- Keys typed so far of a command still waiting for more ('showcmd'), like `q` before its
-- register or a count, shown by %S in lualine_x below: with no command line row, they'd
-- have nowhere else to show. which-key's popup shows the rest (<leader>, operators, g)
vim.o.showcmdloc = 'statusline'

require('lualine').setup {
  options = {
    theme = 'auto', -- picks up the colorscheme's lualine theme when it has one
    section_separators = { left = '\u{e0b0}', right = '\u{e0b2}' }, -- solid arrows
    component_separators = { left = '\u{e0b1}', right = '\u{e0b3}' }, -- thin arrows
  },
  sections = {
    lualine_x = {
      '%S', -- pending keys ('showcmd'), set to show here above
      -- With no command line row, 'recording @q' has nowhere else to show
      {
        function() return 'recording @' .. vim.fn.reg_recording() end,
        cond = function() return vim.fn.reg_recording() ~= '' end,
        -- The theme's red, from the palette set in colorscheme.lua
        color = { fg = vim.g.sonokai_colors_override.red[1], gui = 'bold' },
      },
      -- In CSV files, the column the cursor is in and its header (lua/custom/plugins/csv.lua)
      require('custom.plugins.csv').column,
      'encoding',
      'fileformat',
      'filetype',
    },
  },
}

-- Redraw as soon as recording starts or stops, rather than on the next refresh tick.
-- reg_recording() is still set during RecordingLeave, so wait until after it
vim.api.nvim_create_autocmd({ 'RecordingEnter', 'RecordingLeave' }, {
  callback = function() vim.schedule(require('lualine').refresh) end,
})

-- Merge the command line into the statusline: the command line only takes over
-- the bottom row while typing a command. ui2 (experimental, built in) shows
-- messages in a corner window and long output in a pager instead of hit-enter
-- prompts. See `:help ui2` and `:help 'cmdheight'`
-- ui2 is a private module that a Neovim update may move, so only hide the command line
-- when it loads; without it, messages would have nowhere to show
local ok, ui2 = pcall(require, 'vim._core.ui2')
if ok then
  vim.o.cmdheight = 0

  -- Up for 8 seconds rather than 4, to leave time to look over
  if vim.fn.has 'nvim-0.13' == 1 then
    vim.opt.messagesopt:append 'timeout:8000'
    ui2.enable { msg = { targets = 'msg' } }
  else
    ui2.enable { msg = { targets = 'msg', msg = { timeout = 8000 } } }
  end

  -- Flash each notification ("Pulled from origin/master") grey once as it appears, as
  -- movement is easy to notice when looking elsewhere. Routine messages ("written") don't go
  -- through vim.notify, so don't flash. ui2 shows a message before notify returns, and marks
  -- its lines under its ID, so a new latest ID is this notification. Highlight its lines
  -- with a mark of our own, to the start of the line after so that hl_eol fills the box's
  -- width. These are ui2's internals, so there's just no flash if an update moves them, or
  -- if the message went elsewhere (long ones open in full)
  local flash_ns = vim.api.nvim_create_namespace 'notification_flash'
  local notify = vim.notify
  -- 0.13 keeps the last message ID per target window (msg.msg); 0.12 kept one for all
  local function last_id() return vim.tbl_get(ui2, 'msg', 'msg', 'prev_id') or vim.tbl_get(ui2, 'msg', 'prev_id') end
  vim.notify = function(msg, level, opts)
    local previous_id = last_id()
    notify(msg, level, opts)
    local id = last_id()
    if id == nil or id == previous_id then return end
    local mark = vim.tbl_get(ui2, 'msg', 'msg', 'ids', id, 'extid')
    local buf = vim.tbl_get(ui2, 'bufs', 'msg')
    if not (mark and buf and ui2.ns) then return end

    local lines = vim.api.nvim_buf_get_extmark_by_id(buf, ui2.ns, mark, { details = true })
    if not lines[1] then return end
    local flash = vim.api.nvim_buf_set_extmark(buf, flash_ns, lines[1], 0, {
      end_row = lines[3].end_row + 1,
      end_col = 0,
      hl_group = 'MessageFlash',
      hl_eol = true,
      priority = 1000, -- over the text's own colours
      undo_restore = false,
    })
    vim.defer_fn(function()
      if vim.api.nvim_buf_is_valid(buf) then vim.api.nvim_buf_del_extmark(buf, flash_ns, flash) end
    end, 300)
  end

  local function message_colours()
    -- Monokai Pro's light grey, which sonokai doesn't have. Its darker greys barely stand
    -- out from the box, or make the text hard to read
    local grey = '#bab6c0'
    local background = vim.api.nvim_get_hl(0, { name = 'NormalFloat', link = false }).bg
    vim.api.nvim_set_hl(0, 'MessageFlash', { fg = background, bg = grey, bold = true, nocombine = true })
  end
  message_colours()
  vim.api.nvim_create_autocmd('ColorScheme', { callback = message_colours })
end

-- Color the cursor line number by mode, matching lualine's mode colors
-- Needs 'number' and 'cursorline', both set in init.lua. See `:help modicator`
vim.pack.add { 'https://github.com/mawkler/modicator.nvim' }
require('modicator').setup {}
