vim.loader.enable()

require 'custom.options'
require 'custom.keymaps'
require 'custom.autocmds'
-- Register build hooks before the first vim.pack.add().
require 'custom.packages'
require 'custom.plugins'
