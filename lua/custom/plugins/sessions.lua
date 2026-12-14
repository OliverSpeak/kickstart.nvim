local sessions = require 'mini.sessions'

-- Sessions live in stdpath('data')/session and are listed on the start screen.
-- The active session is saved again automatically when quitting.
sessions.setup { autowrite = true }

require('which-key').add { { '<leader>S', group = '[S]ession' } }

-- Keep the directory name readable, but distinguish projects with the same basename.
local function session_name()
  local cwd = vim.fn.getcwd()
  return vim.fn.fnamemodify(cwd, ':t') .. '-' .. vim.fn.sha256(cwd):sub(1, 8)
end

vim.keymap.set('n', '<leader>Ss', function() sessions.write(session_name()) end, { desc = '[S]ession [s]ave for this project' })
vim.keymap.set('n', '<leader>Sl', function() sessions.select 'read' end, { desc = '[S]ession [l]oad' })
vim.keymap.set('n', '<leader>Sd', function() sessions.select 'delete' end, { desc = '[S]ession [d]elete' })
