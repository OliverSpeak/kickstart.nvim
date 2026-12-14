-- Run after init.lua and plugin scripts. Neovim can otherwise exit successfully
-- even when a Lua error interrupted startup. The command line falls back to :cquit.
assert(#vim.api.nvim_list_uis() == 0, 'Run the startup check with --headless')
assert(vim.uv.fs_realpath(vim.env.MYVIMRC or '') == vim.uv.fs_realpath 'init.lua', 'Run from the active Neovim configuration directory')
assert(vim.v.errmsg == '', vim.v.errmsg)
assert(vim.g.mapleader == ' ', 'Expected Space as leader')
assert(vim.g.colors_name == 'sonokai', 'Sonokai failed to load')
assert(vim.fn.exists ':DiffOrig' == 2, 'Missing :DiffOrig')
assert(vim.fn.exists ':CodeDiff' == 2, 'Missing :CodeDiff')
assert(vim.lsp.is_enabled 'lua_ls', 'LuaLS is disabled')
assert(vim.lsp.is_enabled 'tailwindcss', 'Web language servers are disabled')
assert(require('conform').formatters_by_ft.lua[1] == 'stylua', 'Missing Lua formatter')

for _, key in ipairs { ' sf', ' gg', ' Ss', ' f', '-' } do
  assert(vim.fn.maparg(key, 'n') ~= '', 'Missing mapping: ' .. key)
end

print 'Startup checks passed'
vim.cmd 'qa'
