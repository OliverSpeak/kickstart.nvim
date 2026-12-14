local function check()
  vim.health.start 'Neovim configuration'
  if vim.fn.has 'nvim-0.13' == 1 then
    vim.health.ok('Neovim ' .. tostring(vim.version()))
  else
    vim.health.warn 'This configuration is tested with Neovim 0.13'
  end

  for _, exe in ipairs { 'git', 'make', 'cc', 'curl', 'tar', 'unzip', 'tree-sitter', 'rg', 'fd', 'node', 'npm' } do
    local path = vim.fn.exepath(exe)
    if path == '' then
      vim.health.warn('Missing executable: ' .. exe)
    else
      vim.health.ok(path)
    end
  end
end

return { check = check }
