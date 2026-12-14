-- Statusline with powerline-style pointed edges (needs a Nerd Font)
-- See `:help lualine.txt`

local palette = require 'custom.palette'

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
        color = { fg = palette.red, gui = 'bold' },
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

  -- ui2 colours what's typed after : with the vim treesitter parser, which calls any
  -- lowercase command a keyword and any capitalised one a user command, whether or
  -- not it exists. Keywords are red, which reads as an invalid command, so make them
  -- blue on the command line only; .vim files keep red keywords. ui2 sets the
  -- window's 'winhighlight' and then FileType, so this adds to it. The keyword
  -- groups come from the parser's highlight query, so new ones are covered too
  vim.api.nvim_create_autocmd('FileType', {
    pattern = 'cmd',
    callback = function()
      local ok_query, query = pcall(vim.treesitter.query.get, 'vim', 'highlights')
      for _, capture in ipairs(ok_query and query and query.captures or {}) do
        if capture == 'keyword' or vim.startswith(capture, 'keyword.') then
          vim.opt_local.winhighlight:append(('@%s.vim:Blue'):format(capture))
        end
      end
    end,
  })

  -- Up for 8 seconds rather than 4, to leave time to look over
  if vim.fn.has 'nvim-0.13' == 1 then
    vim.opt.messagesopt:append 'timeout:8000'
    ui2.enable { msg = { targets = 'msg' } }
  else
    ui2.enable { msg = { targets = 'msg', msg = { timeout = 8000 } } }
  end
end

-- Color the cursor line number by mode, matching lualine's mode colors
-- Needs 'number' and 'cursorline', both set in custom/options.lua. See `:help modicator`
vim.pack.add { 'https://github.com/mawkler/modicator.nvim' }
require('modicator').setup {}
