-- Typing an opening bracket or quote inserts its closing pair; typing the closing one
-- steps over it, and <BS> between an empty pair deletes both. See `:help mini.pairs`
-- There's no closing pair right before a word or PHP variable, as that's usually wrapping
-- what's already there: `(` before `value` gives `(value`, not `()value`. Each pattern
-- matches the characters either side of the cursor. The left half is mini.pairs' default
-- (not after a backslash, or for ' a letter); the right half is ours. Quotes still count
-- as fine to pair before, so `{` in Vue's `:class=""` gives `{}`
local pair_before = '[^%w_$]'
require('mini.pairs').setup {
  mappings = {
    ['('] = { neigh_pattern = '^[^\\]' .. pair_before },
    ['['] = { neigh_pattern = '^[^\\]' .. pair_before },
    ['{'] = { neigh_pattern = '^[^\\]' .. pair_before },
    ['"'] = { neigh_pattern = '^[^\\]' .. pair_before },
    ["'"] = { neigh_pattern = '^[^%a\\]' .. pair_before },
    ['`'] = { neigh_pattern = '^[^\\]' .. pair_before },
  },
}

-- Typing the `>` of an opening HTML tag adds its closing tag, and renaming either tag
-- of a pair renames the other. Works in HTML, Vue, Svelte, JSX/TSX and Blade, in any
-- buffer with a treesitter parser. See `:help nvim-ts-autotag`
vim.pack.add { 'https://github.com/windwp/nvim-ts-autotag' }
require('nvim-ts-autotag').setup {}
