-- Make splits even again when nvim's size changes, such as when zooming its tmux pane
-- (prefix z). Otherwise one split takes all the extra space. Like `<C-w>=`, this resets
-- splits resized by hand, but not windows that fix their size, like the quickfix list.
-- Other tabs are done when next entered: nvim only resizes their windows then, and
-- switching to each one now would make plugins like codediff refresh
--
-- Not codediff's tabs, as it resizes its own panels, and its history panel doesn't fix its
-- size, so it would grow to match the diff. See `:help codediff` for these events
local codediff_tabs = {} -- tabpage -> true while a codediff session is open in it
local uneven_tabs = {} -- tabpage -> true until its splits are made even

local group = vim.api.nvim_create_augroup('EvenSplits', {})

vim.api.nvim_create_autocmd('User', {
  group = group,
  pattern = { 'CodeDiffOpen', 'CodeDiffClose' },
  callback = function(args) codediff_tabs[args.data.tabpage] = args.match == 'CodeDiffOpen' or nil end,
})

local function even_splits()
  local tab = vim.api.nvim_get_current_tabpage()
  -- Windows can't be resized from the command-line window (q:)
  if not uneven_tabs[tab] or codediff_tabs[tab] or vim.fn.getcmdwintype() ~= '' then return end
  uneven_tabs[tab] = nil
  vim.cmd 'wincmd ='
end

vim.api.nvim_create_autocmd('VimResized', {
  group = group,
  callback = function()
    for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
      uneven_tabs[tab] = true
    end
    even_splits()
  end,
})
vim.api.nvim_create_autocmd('TabEnter', { group = group, callback = even_splits })
