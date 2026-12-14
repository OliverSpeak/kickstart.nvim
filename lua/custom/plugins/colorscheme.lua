local palette = require 'custom.palette'
vim.pack.add { 'https://github.com/sainnhe/sonokai' }

-- Options must be set before the colorscheme loads. See `:help sonokai`
vim.g.sonokai_style = 'shusia' -- or 'atlantis', 'andromeda', 'shusia', 'maia', 'espresso'
vim.g.sonokai_transparent_background = 1 -- let the terminal background show through; 2 also clears UI bars
-- Keep Sonokai's terminal colour indices alongside the shared GUI colours.
vim.g.sonokai_colors_override = {
  fg = { palette.fg, '250' },
  red = { palette.red, '203' },
  orange = { palette.orange, '215' },
  yellow = { palette.yellow, '179' },
  green = { palette.green, '107' },
  blue = { palette.blue, '110' },
  purple = { palette.purple, '176' },
  bg_green = { palette.bg_green, '22' }, -- DiffAdd
  bg_red = { palette.bg_red, '52' }, -- DiffDelete
}
vim.cmd.colorscheme 'sonokai'
