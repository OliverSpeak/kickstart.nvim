vim.pack.add { 'https://github.com/stevearc/conform.nvim' }
require('conform').setup {
  default_format_opts = { lsp_format = 'fallback' },
  -- Pint and Prettier prefer project-local binaries. Mason provides a fallback
  -- for Prettier. Blade templates have their own filetype and bypass Pint.
  formatters_by_ft = {
    lua = { 'stylua' },
    php = { 'pint' },
    blade = { 'blade-formatter' },
    vue = { 'prettier' },
    svelte = { 'prettier' },
    javascript = { 'prettier' },
    typescript = { 'prettier' },
    javascriptreact = { 'prettier' },
    typescriptreact = { 'prettier' },
    css = { 'prettier' },
    json = { 'prettier' },
  },
}

vim.keymap.set({ 'n', 'v' }, '<leader>f', function() require('conform').format { async = true } end, { desc = '[F]ormat buffer' })
