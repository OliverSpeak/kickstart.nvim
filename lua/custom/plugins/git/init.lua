-- CodeDiff handles both standalone diffs and Neogit's diff viewer.
require 'custom.plugins.git.codediff'
require 'custom.plugins.git.gitsigns'
require 'custom.plugins.git.difforig'
require 'custom.plugins.git.neogit'
require 'custom.plugins.git.patches'
require 'custom.plugins.git.highlights'

require('which-key').add {
  { '<leader>g', group = '[G]it', mode = { 'n', 'v' } },
}
