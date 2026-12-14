-- Better Around/Inside textobjects
--
-- Examples:
--  - va)  - [V]isually select [A]round [)]paren
--  - yiNq - [Y]ank [I]nside [N]ext [Q]uote
--  - ci'  - [C]hange [I]nside [']quote
--  - daa  - [D]elete [A]round [A]rgument
--  - daf  - [D]elete [A]round [F]unction (its definition)
--  - vic  - [V]isually select [I]nside [C]lass
--  - ciu  - [C]hange [I]nside function call ([U]sage), mini.ai's default for f
--
-- Functions and classes are found with treesitter, using the queries in
-- nvim-treesitter-textobjects. Only its queries are needed, so there's no setup().
-- In HTML, its queries count any element as a function
vim.pack.add { { src = 'https://github.com/nvim-treesitter/nvim-treesitter-textobjects', version = 'main' } }
local ai = require 'mini.ai'
-- Where there's no parser or queries (plain text, Blade), mini.ai fills the screen with an
-- error. Say nothing was found instead, as for any other text object
local function treesitter_object(captures)
  local find = ai.gen_spec.treesitter(captures)
  return function(...)
    local ok, regions = pcall(find, ...)
    return ok and regions or {}
  end
end
ai.setup {
  -- Keep aa available for arguments and leave Neovim's incremental selection intact.
  mappings = {
    around_next = 'aN',
    inside_next = 'iN',
  },
  n_lines = 500,
  custom_textobjects = {
    f = treesitter_object { a = '@function.outer', i = '@function.inner' },
    c = treesitter_object { a = '@class.outer', i = '@class.inner' },
    u = ai.gen_spec.function_call(),
  },
}

-- Add/delete/replace surroundings (brackets, quotes, etc.), on gs rather than
-- the default s, which flash uses (lua/custom/plugins/motion.lua)
--
-- - gsaiw) - [S]urround [A]dd [I]nner [W]ord [)]Paren
-- - gsd'   - [S]urround [D]elete [']quotes
-- - gsr)'  - [S]urround [R]eplace [)] [']
require('mini.surround').setup {
  mappings = {
    add = 'gsa',
    delete = 'gsd',
    find = 'gsf',
    find_left = 'gsF',
    highlight = 'gsh',
    replace = 'gsr',
    update_n_lines = 'gsn',
  },
}
